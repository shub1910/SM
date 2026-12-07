@IsTest
private class CommissionDetailCRESyncBatchTest {

    private static final String COMMISSION_RESPONSE =
        '{"id":"17fe317e-163d-4670-840c-f3189d71d038","externalRequestId":"EXT-REQ-2026-0029","status":"RECEIVED"}';

    private static String lastRequestBody;
    private static Integer calloutCount = 0;
    private static Integer commissionResponseStatusCode = 201;

    private class CommissionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');

            if (req.getEndpoint().contains('/auth/token')) {
                res.setStatusCode(200);
                res.setBody('{"access_token":"test_access_token","token_type":"Bearer"}');
            } else {
                calloutCount++;
                lastRequestBody = req.getBody();
                res.setStatusCode(commissionResponseStatusCode);
                res.setBody(COMMISSION_RESPONSE);
            }
            return res;
        }
    }

    private static void setMock(Integer statusCode) {
        lastRequestBody = null;
        calloutCount = 0;
        commissionResponseStatusCode = statusCode;
        Test.setMock(HttpCalloutMock.class, new CommissionMock());
    }

    /** Commission Detail with everything the outbound validation needs, so it reaches the callout. */
    private static Commission_Detail__c createValidCommissionDetail() {

        Project__c project = new Project__c(Name = 'Batch Project');
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Status__c = 'Booked',
            Deal_Type__c = 'Direct Sale',
            Original_Booking_Date__c = Date.today(),
            Deal_Submission_Date__c = Date.today(),
            Project__c = project.Id,
            Has_ROI_Payment_Plan__c = false
        );
        insert booking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Unit_Price_Number__c = 800000,
            Selling_Price_Number__c = 800000,
            VAT_Amount__c = 0,
            Status__c = 'Sold',
            Sales_Booking__c = booking.Id
        );
        insert customerUnit;

        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Batch Payment Plan');
        insert paymentPlan;

        insert new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = booking.Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true,
            Is_Furniture_Package__c = false
        );

        Commission_Detail__c commissionDetail = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Commission_Release_Percent__c = 50,
            Commission_Sales_Value__c = 800000
        );
        insert commissionDetail;
        return commissionDetail;
    }

    private static Commission_Detail__c reload(Id commissionDetailId) {
        return [
            SELECT Id, Sync_To_CRE__c, Rule_Engine_Batch_Id__c, Request_Error_Message__c
            FROM Commission_Detail__c
            WHERE Id = :commissionDetailId
        ];
    }

    private static void runBatch() {
        Test.startTest();
        Database.executeBatch(new CommissionDetailCRESyncBatch(), 200);
        Test.stopTest();
    }

    @IsTest
    static void batch_sendsCreateAndMarksRecordSynced() {
        Commission_Detail__c cd = createValidCommissionDetail();
        setMock(201);

        runBatch();

        System.assertEquals(1, calloutCount, 'One commission callout should be made.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        System.assertEquals('CREATE', requestMap.get('action'));
        System.assertEquals(1, ((List<Object>) requestMap.get('payload')).size());

        Commission_Detail__c after = reload(cd.Id);
        System.assertEquals('EXT-REQ-2026-0029', after.Rule_Engine_Batch_Id__c);
        System.assertEquals(true, after.Sync_To_CRE__c, 'Record picked by the batch must be marked as synced.');
    }

    @IsTest
    static void batch_bulkRecords_sentInOneCalloutAndAllMarkedSynced() {
        Commission_Detail__c cd1 = createValidCommissionDetail();
        Commission_Detail__c cd2 = createValidCommissionDetail();
        setMock(201);

        runBatch();

        System.assertEquals(1, calloutCount, 'Records with the same action go out in one callout.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        System.assertEquals(2, ((List<Object>) requestMap.get('payload')).size());

        System.assertEquals(true, reload(cd1.Id).Sync_To_CRE__c);
        System.assertEquals(true, reload(cd2.Id).Sync_To_CRE__c);
        System.assertEquals('EXT-REQ-2026-0029', reload(cd1.Id).Rule_Engine_Batch_Id__c);
        System.assertEquals('EXT-REQ-2026-0029', reload(cd2.Id).Rule_Engine_Batch_Id__c);
    }

    @IsTest
    static void batch_calloutFails_recordIsStillMarkedSynced() {
        Commission_Detail__c cd = createValidCommissionDetail();
        setMock(500);

        runBatch();

        Commission_Detail__c after = reload(cd.Id);
        System.assertEquals(null, after.Rule_Engine_Batch_Id__c, 'No batch id when the callout fails.');
        System.assertEquals(true, after.Sync_To_CRE__c, 'Record must be marked synced even when the callout fails.');
    }

    @IsTest
    static void batch_validationFails_recordIsStillMarkedSynced() {
        // No Customer Unit / Sales Booking => validation error, nothing is sent
        Commission_Detail__c cd = new Commission_Detail__c(Type__c = 'Direct Sales');
        insert cd;
        setMock(201);

        runBatch();

        System.assertEquals(0, calloutCount, 'Nothing valid to send, so no callout.');
        Commission_Detail__c after = reload(cd.Id);
        System.assertEquals('Customer Unit is required.', after.Request_Error_Message__c);
        System.assertEquals(true, after.Sync_To_CRE__c, 'Record must be marked synced even when validation fails.');
    }

    @IsTest
    static void batch_ignoresAlreadySyncedRecords() {
        // Already synced
        Commission_Detail__c alreadySynced = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Sync_To_CRE__c = true,
            Rule_Engine_Batch_Id__c = 'EXISTING-1'
        );
        // Already has a rule engine batch id
        Commission_Detail__c hasBatchId = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Sync_To_CRE__c = false,
            Rule_Engine_Batch_Id__c = 'EXISTING-2'
        );
        insert new List<Commission_Detail__c>{ alreadySynced, hasBatchId };
        setMock(201);

        runBatch();

        // Already synced: not picked up, not touched
        Commission_Detail__c syncedAfter = reload(alreadySynced.Id);
        System.assertEquals('EXISTING-1', syncedAfter.Rule_Engine_Batch_Id__c);
        System.assertEquals(null, syncedAfter.Request_Error_Message__c, 'Already synced record must not be processed.');

        // Not synced: picked up even though it has a batch id (the query only checks Sync_To_CRE__c)
        Commission_Detail__c batchIdAfter = reload(hasBatchId.Id);
        System.assertEquals('Customer Unit is required.', batchIdAfter.Request_Error_Message__c, 'The record was processed.');
        System.assertEquals(true, batchIdAfter.Sync_To_CRE__c);
    }

    @IsTest
    static void batch_withIds_processesOnlyThoseRecords() {
        Commission_Detail__c selected = createValidCommissionDetail();
        Commission_Detail__c other    = createValidCommissionDetail();
        setMock(201);

        Test.startTest();
        Database.executeBatch(new CommissionDetailCRESyncBatch(new Set<Id>{ selected.Id }), 200);
        Test.stopTest();

        System.assertEquals(1, calloutCount);
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        System.assertEquals(1, ((List<Object>) requestMap.get('payload')).size(), 'Only the selected record should be sent.');

        Commission_Detail__c selectedAfter = reload(selected.Id);
        System.assertEquals(true, selectedAfter.Sync_To_CRE__c);
        System.assertEquals('EXT-REQ-2026-0029', selectedAfter.Rule_Engine_Batch_Id__c);

        Commission_Detail__c otherAfter = reload(other.Id);
        System.assertEquals(false, otherAfter.Sync_To_CRE__c, 'Records that were not passed must not be touched.');
        System.assertEquals(null, otherAfter.Rule_Engine_Batch_Id__c);
    }

    @IsTest
    static void batch_withIds_alsoProcessesAlreadySyncedRecord() {
        Commission_Detail__c cd = createValidCommissionDetail();
        cd.Sync_To_CRE__c = true;
        update cd;
        setMock(201);

        Test.startTest();
        Database.executeBatch(new CommissionDetailCRESyncBatch(new Set<Id>{ cd.Id }), 200);
        Test.stopTest();

        System.assertEquals(1, calloutCount, 'An explicitly passed record is processed even if already marked synced.');
        System.assertEquals('EXT-REQ-2026-0029', reload(cd.Id).Rule_Engine_Batch_Id__c);
    }
}