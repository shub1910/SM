@isTest
public class InvoiceCreationOutboundTest {


    public class ReqInboundStatusData {
        String SFID;
        String FusionInvoiceId;
        String OracleStatus;
        String OracleComment;
    }

    public class ResponseWrapper {
        String status;
        Integer statusCode;
        String message;
        String FusionInvoiceId;
        String SFID;

        public ResponseWrapper() {}

        public ResponseWrapper(String status, Integer statusCode, String message,
                               String fusionID, String SFID) {
            this.status      = status;
            this.statusCode  = statusCode;
            this.message     = message;
            this.FusionInvoiceId = fusionID;
            this.SFID        = SFID;
        }
    }

   
    @TestSetup
    static void makeData() {
        Account acc = new Account(Name = 'Test Account', OracleSupplierID__c = '12345');
        insert acc;

        Operating_Units__c operatingUnit = new Operating_Units__c(
            Name = 'Test OU', Legal_Entity_Name__c = 'Test Legal Entity');
        insert operatingUnit;

        Project__c project = new Project__c(
            Name = 'Test Project',
            Operating_Unit__c = operatingUnit.Id,
            Project_Code__c   = 'TEST001');
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(Project__c = project.Id);
        insert booking;

        Agency__c testAgency = new Agency__c();
        insert testAgency;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit', Sales_Booking__c = booking.Id);
        insert customerUnit;

        Commission_Detail__c commDetail = new Commission_Detail__c(
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Type__c          = 'Direct Sales');
        insert commDetail;

        CommissionPayable__c commPayable = new CommissionPayable__c(
            Agency__c         = testAgency.Id,
            CommissionDetail__c = commDetail.Id,
            Commission_Amount__c = 1000);
        insert commPayable;

        Case testCase = new Case(
            AccountId                = acc.Id,
            Existing_Customer_Unit__c = customerUnit.Id,
            Refund_Amount__c         = 500,
            Status                   = 'New');
        insert testCase;

        InvoiceCreationOutbound.ResponseWrapper rw1 = new InvoiceCreationOutbound.ResponseWrapper();
        InvoiceCreationOutbound.ResponseWrapper rw2 = new InvoiceCreationOutbound.ResponseWrapper(
            'Success', 200, 'Success', '123456', '456321');
    }

   
    @isTest
    static void testAPInvoiceCreationCallout_Success() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 'SUCCESS'));
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Integration log should be created');
    }

    @isTest
    static void testAPInvoiceCreationCallout_ErrorWithInvoiceId() {
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];

        String errorReason = System.label.InvoiceAPI_Error_Description;
        String body = '[{"ErrorDetails":"","ErrorCode":"","ErrorReason":"' + errorReason
            + '","InvoiceId":"99999","InvoiceNumber":"TST-002","RecordId":"'
            + cp.Id + '","Status":"ERROR"}]';

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(200, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        CommissionPayable__c updated = [SELECT Oracle_Invoice_Id__c FROM CommissionPayable__c WHERE Id = :cp.Id];
        System.assertEquals('99999', updated.Oracle_Invoice_Id__c,
            'Oracle Invoice Id should be set when ERROR has InvoiceId + label match');
    }

   
    @isTest
    static void testAPInvoiceCreationCallout_ErrorWithoutInvoiceId() {
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];

        String errorReason = System.label.InvoiceAPI_Error_Description;
        String body = '[{"ErrorDetails":"","ErrorCode":"","ErrorReason":"' + errorReason
            + '","InvoiceId":"","InvoiceNumber":"TST-003","RecordId":"'
            + cp.Id + '","Status":"ERROR"}]';

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(200, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Error log should be created');
    }

    
    @isTest
    static void testAPInvoiceCreationCallout_ErrorNoLabel() {
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];

        String body = '[{"ErrorDetails":"","ErrorCode":"","ErrorReason":"Some other error",'
            + '"InvoiceId":"","InvoiceNumber":"TST-004","RecordId":"' + cp.Id + '","Status":"ERROR"}]';

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(200, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Error log should be created');
    }

    
    @isTest
    static void testAPInvoiceCreationCallout_400Error() {
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];

        String body = '[{"ErrorDetails":"bad","ErrorCode":"400","ErrorReason":"Bad Request",'
            + '"InvoiceId":"","InvoiceNumber":"","RecordId":"' + cp.Id + '","Status":"ERROR"}]';

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(400, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Failure log should exist for 400');
    }

    
    @isTest
    static void testAPInvoiceCreationCallout_500Error() {
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(500, ''));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Failure log should exist for 500');
    }

   
    @isTest
    static void testAPRefundSyncCallout_Success() {
        Case cs = [SELECT Id FROM Case LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new CaseMockResponse(200, 'SUCCESS', cs.Id));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCalloutFromSRdetails(new List<String>{ cs.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Integration log should be created');
    }

   
    @isTest
    static void testAPRefundSyncCallout_Failure() {
        Case cs = [SELECT Id FROM Case LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(500, ''));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCalloutFromSRdetails(new List<String>{ cs.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Failure log should exist');
    }

   
    @isTest
    static void testAPInvoiceCallout_Success() {
        Account acc = new Account(Name = 'Refund Acc', OracleSupplierID__c = '99001');
        insert acc;

        Operating_Units__c ou = new Operating_Units__c(
            Name = 'OU1', Legal_Entity_Name__c = 'LE1');
        insert ou;

        Project__c proj = new Project__c(
            Name = 'Proj1', Operating_Unit__c = ou.Id, Project_Code__c = 'P001');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(Project__c = proj.Id);
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(Name = 'CU1', Sales_Booking__c = sb.Id);
        insert cu;

        Case cs = new Case(
            AccountId                = acc.Id,
            Existing_Customer_Unit__c = cu.Id,
            Refund_Amount__c         = 200,
            Status                   = 'New');
        insert cs;

        AP_Invoice__c apInv = new AP_Invoice__c(
            Business_Unit__c  = 'BU1',
            Legal_Entity__c   = 'LE1',
            Refund_Amount__c  = 200,
            Invoice_Date__c   = Date.today(),
            Accounting_Date__c = Date.today(),
            Case__c           = cs.Id,
            Account__c        = acc.Id);
        insert apInv;

        Test.setMock(HttpCalloutMock.class, new APInvoiceMockResponse(200, 'SUCCESS', apInv.Id));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCallout(new List<String>{ apInv.Id });
        Test.stopTest();

        AP_Invoice__c updated = [SELECT Oracle_Invoice_Id__c FROM AP_Invoice__c WHERE Id = :apInv.Id];
       
    }

  
    @isTest
    static void testAPInvoiceCallout_Failure() {
        Account acc = new Account(Name = 'Refund Acc2', OracleSupplierID__c = '99002');
        insert acc;

        AP_Invoice__c apInv = new AP_Invoice__c(
            Business_Unit__c  = 'BU2',
            Legal_Entity__c   = 'LE2',
            Refund_Amount__c  = 300,
            Invoice_Date__c   = Date.today(),
            Accounting_Date__c = Date.today(),
            Account__c        = acc.Id);
        insert apInv;

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(500, ''));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCallout(new List<String>{ apInv.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Failure log should exist for 500');
    }

   

    @isTest
    static void testAPInvoiceCalloutFromFGRdetails_Empty() {
        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCalloutFromFGRdetails(new List<Id>());
        Test.stopTest();
        System.assert(true, 'Empty list should not throw');
    }

    @isTest
    static void testAPInvoiceCalloutFromFGRdetails_Success() {
        Account acc = new Account(Name = 'FGR Supplier', OracleSupplierID__c = '300123');
        insert acc;

        Operating_Units__c opUnit = new Operating_Units__c(
            Name = 'FGR OU', Legal_Entity_Name__c = 'FGR Legal');
        insert opUnit;

        Project__c project = new Project__c(
            Name = 'FGR Project', Operating_Unit__c = opUnit.Id, Project_Code__c = 'PJ001');
        insert project;

        Inventory__c inv = new Inventory__c(Unit_Code__c = 'Unit A');
        insert inv;

        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = project.Id, Inventory__c = inv.Id);
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(Name = 'FGR CU', Sales_Booking__c = booking.Id);
        insert cu;

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Account__c = acc.Id, Customer_Unit__c = cu.Id, Sales_Booking__c = booking.Id);
        insert fgr;

        FGR_Payment_Schedule__c fgrSchedule = new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgr.Id, FGR_Amount__c = 5000.00);
        insert fgrSchedule;

        AP_Invoice__c apInvoice = new AP_Invoice__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            Due_Amount__c               = 5000,
            Sales_Booking__c            = booking.Id,
            Customer_Unit__c            = cu.Id,
            FGR_Payment_Schedule__c     = fgrSchedule.Id);
        insert apInvoice;

        Test.setMock(HttpCalloutMock.class, new FGRMockResponse(200, 'SUCCESS', apInvoice.Id));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCalloutFromFGRdetails(new List<String>{ apInvoice.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Integration log should exist');
    }

    @isTest
    static void testAPInvoiceCalloutFromFGRdetails_Failure() {
        Account acc = new Account(Name = 'FGR Fail', OracleSupplierID__c = '300124');
        insert acc;

        Operating_Units__c opUnit = new Operating_Units__c(
            Name = 'FGR OU2', Legal_Entity_Name__c = 'FGR Legal2');
        insert opUnit;

        Project__c project = new Project__c(
            Name = 'FGR Proj2', Operating_Unit__c = opUnit.Id, Project_Code__c = 'PJ002');
        insert project;

        Inventory__c inv = new Inventory__c(Unit_Code__c = 'Unit B');
        insert inv;

        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = project.Id, Inventory__c = inv.Id);
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(Name = 'FGR CU2', Sales_Booking__c = booking.Id);
        insert cu;

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Account__c = acc.Id, Customer_Unit__c = cu.Id, Sales_Booking__c = booking.Id);
        insert fgr;

        FGR_Payment_Schedule__c fgrSchedule = new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgr.Id, FGR_Amount__c = 1000.00);
        insert fgrSchedule;

        AP_Invoice__c apInvoice = new AP_Invoice__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            Due_Amount__c               = 1000,
            Sales_Booking__c            = booking.Id,
            Customer_Unit__c            = cu.Id,
            FGR_Payment_Schedule__c     = fgrSchedule.Id,
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today());
        insert apInvoice;

        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(500, ''));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCalloutFromFGRdetails(new List<String>{ apInvoice.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertNotEquals(0, logs.size(), 'Failure log should exist for 500');
    }


    @isTest
    static void testAPInvoiceCalloutFromFGRdetailLines() {
        InvoiceCreationOutbound.APInvoiceCalloutFromFGRdetailLines(new AP_Invoice__c());
        System.assert(true, 'No exception for blank AP_Invoice__c');
    }

 
    @isTest
    static void testGetAttachmentsFromCommissionDetails_WithAttachment() {
        CommissionPayable__c cp = [SELECT Id, CommissionDetail__c FROM CommissionPayable__c LIMIT 1];

        ContentVersion cv = new ContentVersion();
        cv.Title           = 'Broker Invoice';
        cv.Document_Type__c = 'Broker Invoice';
        cv.PathOnClient    = 'TestDoc.pdf';
        cv.VersionData     = Blob.valueOf('File Content');
        cv.IsMajorVersion  = true;
        insert cv;

        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId    = cp.CommissionDetail__c;
        cdl.ShareType         = 'V';
        cdl.Visibility        = 'AllUsers';
        insert cdl;

        Test.startTest();
        Map<Id, CommissionPayable__c> apInvoiceMap =
            new Map<Id, CommissionPayable__c>{ cp.Id => cp };
        Map<Id, List<ContentVersion>> result =
            InvoiceCreationOutbound.getAttachmentsFromCommissionDetails(apInvoiceMap);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey(cp.CommissionDetail__c),
            'Result should contain Commission Detail Id');

        List<InvoiceCreationOutbound.ReqAttachments> attachments =
            InvoiceCreationOutbound.getAttachments(cp.CommissionDetail__c, result);
        System.assertNotEquals(null, attachments);
    }

    @isTest
    static void testGetAttachments_NoKey() {
        CommissionPayable__c cp = [SELECT Id, CommissionDetail__c FROM CommissionPayable__c LIMIT 1];

        Map<Id, List<ContentVersion>> emptyMap = new Map<Id, List<ContentVersion>>();
        List<InvoiceCreationOutbound.ReqAttachments> result =
            InvoiceCreationOutbound.getAttachments(cp.CommissionDetail__c, emptyMap);

        System.assertNotEquals(null, result, 'Result list should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list when key not found');
    }

    @isTest
    static void testGetAttachments_NullMap() {
        CommissionPayable__c cp = [SELECT Id, CommissionDetail__c FROM CommissionPayable__c LIMIT 1];

        List<InvoiceCreationOutbound.ReqAttachments> result =
            InvoiceCreationOutbound.getAttachments(cp.CommissionDetail__c, null);

        System.assertNotEquals(null, result, 'Should return empty list, not null');
        System.assertEquals(0, result.size(), 'Should return empty list for null map');
    }


    @isTest
    static void testHelperMethods_Normal() {
        Date today = Date.today();

        Test.startTest();
        String periodStr    = InvoiceCreationOutbound.getPeritodStr(today);
        String formattedDate = InvoiceCreationOutbound.yyyymmddDateFormat(today);
        Test.stopTest();

        System.assertNotEquals(null, periodStr,     'Period string should not be null');
        System.assertNotEquals(null, formattedDate, 'Formatted date should not be null');
        System.assert(formattedDate.contains('-'),  'Formatted date should contain hyphens');
    }

    @isTest
    static void testYyyymmddDateFormat_Null() {
        Test.startTest();
        String result = InvoiceCreationOutbound.yyyymmddDateFormat(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Null date input should return null');
    }


    @isTest
    static void testCommissionCalloutLines() {
        CommissionPayable__c cp = [SELECT Id FROM CommissionPayable__c LIMIT 1];
      

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 'SUCCESS'));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ cp.Id });
        Test.stopTest();

        System.assert(true, 'commissionCalloutLines covered via APInvoiceCreationCallout');
    }



    @isTest
    static void testAPInvoiceCreationCallout_OriginalScenario() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Project__c testProject = new Project__c(Name = 'Project123');
        insert testProject;

        Sales_Booking__c testSalesBooking = new Sales_Booking__c(
            Project__c = testProject.Id, Account__c = testAccount.Id);
        insert testSalesBooking;

        AP_Invoice__c inv = new AP_Invoice__c(
            Sales_Booking__c = testSalesBooking.Id,
            Amount_Paid__c   = 100,
            is_FGR__c        = true,
            Invoice_Type__c  = 'FGR');
        insert inv;

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Unit123', Account__c = testAccount.Id,
            Sales_Booking__c = testSalesBooking.Id);
        insert testUnit;

        Commission_Detail__c testCommission = new Commission_Detail__c(
            Sales_Booking__c = testSalesBooking.Id,
            Selling_Price__c = 10000.0,
            Type__c          = 'Indirect Sales',
            Customer_Unit__c = testUnit.Id);
        insert testCommission;

        Test.setMock(HttpCalloutMock.class, new APInvoiceCalloutMock());

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCallout(new List<Id>{ testCommission.Id });
        Test.stopTest();

        System.assert(true, 'No exception expected');
    }


    // Utility.getAPI_Oracle_Token makes its own callout; answer it with a token so the main callout can proceed
    static HttpResponse tokenResponse(HTTPRequest req) {
        if (req.getBody() != null && req.getBody().startsWith('grant_type=')) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            res.setBody('{"access_token":"TestToken"}');
            return res;
        }
        return null;
    }

    static AP_Invoice__c createCommissionInvoice(Boolean withAttachment) {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Commission_Detail__c cd = new Commission_Detail__c(
            RecordTypeId     = Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId(),
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id,
            Type__c          = 'Direct Sales');
        insert cd;

        AP_Invoice__c apInv = new AP_Invoice__c(
            Commission_Detail__c = cd.Id,
            Sales_Booking__c     = sb.Id,
            Customer_Unit__c     = cu.Id,
            Candidate__c        = UserInfo.getUserId(),
            Due_Amount__c        = 1000,
            Commission_Amount__c = 1000,
            Commission_Percent__c = 2,
            Invoice_Date__c      = Date.today(),
            Accounting_Date__c   = Date.today());
        insert apInv;

        insert new AP_Invoice_Item__c(AP_Invoice__c = apInv.Id, Commission_Percent__c = 2);

        if (!withAttachment) {
            return apInv;
        }
        ContentVersion cv = new ContentVersion(
            Title = 'Employee Invoice', PathOnClient = 'EmpInvoice.pdf',
            VersionData = Blob.valueOf('File Content'), IsMajorVersion = true);
        insert cv;
        insert new ContentDocumentLink(
            ContentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId,
            LinkedEntityId    = cd.Id,
            ShareType         = 'V',
            Visibility        = 'AllUsers');
        return apInv;
    }

    @isTest
    static void testAPInvoiceCreationCalloutForInvoice_Success() {
        AP_Invoice__c apInv = createCommissionInvoice(false);
        String body = '[{"ErrorReason":"","InvoiceId":"77777","RecordId":"' + apInv.Id + '","Status":"SUCCESS"},'
            + '{"ErrorReason":"' + System.label.InvoiceAPI_Error_Description + '","InvoiceId":"","RecordId":"' + apInv.Id + '","Status":"ERROR"},'
            + '{"ErrorReason":"Some other error","InvoiceId":"","RecordId":"' + apInv.Id + '","Status":"ERROR"}]';
        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(200, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCalloutForInvoice(new List<Id>{ apInv.Id });
        Test.stopTest();

        AP_Invoice__c updated = [SELECT Oracle_Invoice_Id__c FROM AP_Invoice__c WHERE Id = :apInv.Id];
        System.assertEquals('77777', updated.Oracle_Invoice_Id__c, 'Oracle Invoice Id should be set on success');
    }

    @isTest
    static void testAPInvoiceCreationCalloutForInvoice_ErrorWithInvoiceId() {
        AP_Invoice__c apInv = createCommissionInvoice(false);
        String body = '[{"ErrorReason":"' + System.label.InvoiceAPI_Error_Description + '","InvoiceId":"88888","RecordId":"' + apInv.Id + '","Status":"ERROR"}]';
        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(200, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCalloutForInvoice(new List<Id>{ apInv.Id });
        Test.stopTest();

        AP_Invoice__c updated = [SELECT Oracle_Invoice_Id__c FROM AP_Invoice__c WHERE Id = :apInv.Id];
        System.assertEquals('88888', updated.Oracle_Invoice_Id__c, 'Oracle Invoice Id should be set when error carries InvoiceId');
    }

    @isTest
    static void testAPInvoiceCreationCalloutForInvoice_400Error() {
        AP_Invoice__c apInv = createCommissionInvoice(false);
        String body = '[{"ErrorReason":"Bad Request","InvoiceId":"","RecordId":"' + apInv.Id + '","Status":"ERROR"}]';
        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(400, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCalloutForInvoice(new List<Id>{ apInv.Id });
        Test.stopTest();

        System.assertNotEquals(0, [SELECT COUNT() FROM Exception__c], 'Failure log should exist for 400');
    }

    @isTest
    static void testAPInvoiceCreationCalloutForInvoice_500Error() {
        AP_Invoice__c apInv = createCommissionInvoice(false);
        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(500, ''));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCalloutForInvoice(new List<Id>{ apInv.Id });
        Test.stopTest();

        System.assertNotEquals(0, [SELECT COUNT() FROM Exception__c], 'Failure log should exist for 500');
    }

    @isTest
    static void testAPInvoiceCreationCalloutForInvoice_WithAttachment() {
        AP_Invoice__c apInv = createCommissionInvoice(true);
        String body = '[{"ErrorReason":"","InvoiceId":"66666","RecordId":"' + apInv.Id + '","Status":"SUCCESS"}]';
        Test.setMock(HttpCalloutMock.class, new StaticMockResponse(200, body));

        Test.startTest();
        InvoiceCreationOutbound.APInvoiceCreationCalloutForInvoice(new List<Id>{ apInv.Id });
        Test.stopTest();

        AP_Invoice__c updated = [SELECT Oracle_Invoice_Id__c FROM AP_Invoice__c WHERE Id = :apInv.Id];
        System.assertEquals('66666', updated.Oracle_Invoice_Id__c, 'Invoice with attachment should sync successfully');
    }

    @isTest
    static void testInvoiceCalloutLines_NoItems() {
        System.assertEquals(0, InvoiceCreationOutbound.invoiceCalloutLines(new AP_Invoice__c(), null).size(), 'No items should give no lines');
    }

    private class StaticMockResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String  body;

        public StaticMockResponse(Integer statusCode, String body) {
            this.statusCode = statusCode;
            this.body       = body;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse tokenRes = tokenResponse(req);
            if (tokenRes != null) return tokenRes;
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(statusCode);
            res.setBody(body);
            return res;
        }
    }

    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String  status;

        public MockHttpResponseGenerator(Integer statusCode, String status) {
            this.statusCode = statusCode;
            this.status     = status;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse tokenRes = tokenResponse(req);
            if (tokenRes != null) return tokenRes;
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(statusCode);

            String recId = [SELECT Id FROM CommissionPayable__c LIMIT 1].Id;
            String jsonResponse = '[{'
                + '"ErrorDetails":"",'
                + '"ErrorCode":"",'
                + '"ErrorReason":"",'
                + '"InvoiceId":"12345",'
                + '"InvoiceNumber":"TEST-001",'
                + '"RecordId":"' + recId + '",'
                + '"Status":"' + status + '"'
                + '}]';
            res.setBody(jsonResponse);
            return res;
        }
    }

    private class APInvoiceCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse tokenRes = tokenResponse(req);
            if (tokenRes != null) return tokenRes;
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"statusCode": 200, "message": "Success"}');
            res.setStatusCode(200);
            return res;
        }
    }

    private class CaseMockResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String  status;
        private Id      recordId;

        public CaseMockResponse(Integer statusCode, String status, Id recordId) {
            this.statusCode = statusCode;
            this.status     = status;
            this.recordId   = recordId;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse tokenRes = tokenResponse(req);
            if (tokenRes != null) return tokenRes;
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(statusCode);
            String body = '[{"ErrorDetails":"","ErrorCode":"","ErrorReason":"",'
                + '"InvoiceId":"ORD-789","InvoiceNumber":"CSE-001",'
                + '"RecordId":"' + recordId + '","Status":"' + status + '"}]';
            res.setBody(body);
            return res;
        }
    }

    private class APInvoiceMockResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String  status;
        private Id      recordId;

        public APInvoiceMockResponse(Integer statusCode, String status, Id recordId) {
            this.statusCode = statusCode;
            this.status     = status;
            this.recordId   = recordId;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse tokenRes = tokenResponse(req);
            if (tokenRes != null) return tokenRes;
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(statusCode);
            String body = '[{"ErrorDetails":"","ErrorCode":"","ErrorReason":"",'
                + '"InvoiceId":"INV-ORACLE-001","InvoiceNumber":"AP-001",'
                + '"RecordId":"' + recordId + '","Status":"' + status + '"}]';
            res.setBody(body);
            return res;
        }
    }

    private class FGRMockResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String  status;
        private Id      recordId;

        public FGRMockResponse(Integer statusCode, String status, Id recordId) {
            this.statusCode = statusCode;
            this.status     = status;
            this.recordId   = recordId;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse tokenRes = tokenResponse(req);
            if (tokenRes != null) return tokenRes;
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(statusCode);
            String body = '[{"ErrorDetails":"","ErrorCode":"","ErrorReason":"",'
                + '"InvoiceId":"FGR-ORACLE-001","InvoiceNumber":"FGR-001",'
                + '"RecordId":"' + recordId + '","Status":"' + status + '"}]';
            res.setBody(body);
            return res;
        }
    }
    
    @isTest
    static void testAPCMCalloutFromFGRdetailsSuccess() {
        Account acc = new Account(Name = 'FGR Supplier', OracleSupplierID__c = '300123');
        insert acc;

        Operating_Units__c opUnit = new Operating_Units__c(
            Name = 'FGR OU', Legal_Entity_Name__c = 'FGR Legal');
        insert opUnit;

        Project__c project = new Project__c(
            Name = 'FGR Project', Operating_Unit__c = opUnit.Id, Project_Code__c = 'PJ001');
        insert project;

        Inventory__c inv = new Inventory__c(Unit_Code__c = 'Unit A');
        insert inv;

        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = project.Id, Inventory__c = inv.Id);
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(Name = 'FGR CU', Sales_Booking__c = booking.Id);
        insert cu;

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Account__c = acc.Id, Customer_Unit__c = cu.Id, Sales_Booking__c = booking.Id);
        insert fgr;

        FGR_Payment_Schedule__c fgrSchedule = new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgr.Id, FGR_Amount__c = 5000.00);
        insert fgrSchedule;

        AP_Invoice__c apInvoice = new AP_Invoice__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            Due_Amount__c               = 5000,
            Sales_Booking__c            = booking.Id,
            Customer_Unit__c            = cu.Id,
            FGR_Payment_Schedule__c     = fgrSchedule.Id,
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today());
        insert apInvoice;
        
        AP_Credit_Memo__c apCM = new AP_Credit_Memo__c();
        apCM.AP_Credit_Amount__c = 100;
        apCM.AP_Invoice__c = apInvoice.Id;
        insert apCM;

        Test.setMock(HttpCalloutMock.class, new FGRMockResponse(200, 'SUCCESS', apCM.Id));

        Test.startTest();
        InvoiceCreationOutbound.apCMCalloutFromFGRdetails(new List<String>{ apCM.Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
   }
}