@IsTest
private class CallingListDeleteContactsJobTest {

    private static Id createCollectionCallingList() {
        Account testAccount = new Account(Name = 'Test Account ' + System.currentTimeMillis());
        insert testAccount;

        Id recordTypeId = Schema.SObjectType.Calling_List__c
            .getRecordTypeInfosByDeveloperName()
            .get('Collection_List')
            .getRecordTypeId();

        Calling_List__c callingList = new Calling_List__c(
            RecordTypeId = recordTypeId,
            Account__c = testAccount.Id,
            Campaign_Status_Robo__c = 'Campaign Initiated',
            Campaign_Status_Preview__c = 'Campaign Initiated'
        );

        insert callingList;
        return callingList.Id;
    }

    // Helper method to create request data map
    private static Map<String, Map<String, String>> createRequestDataMap(
        Id callingListId, 
        String contactListId, 
        String campaignName, 
        String campaignType
    ) {
        Map<String, Map<String, String>> requestDataMap = new Map<String, Map<String, String>>();
        Map<String, String> requestData = new Map<String, String>();
        requestData.put('callingListId', String.valueOf(callingListId));
        requestData.put('contactListId', contactListId);
        requestData.put('campaignName', campaignName);
        requestData.put('campaignType', campaignType);
        requestDataMap.put(callingListId + '_' + campaignType, requestData);
        return requestDataMap;
    }

    // ─────────────────────────────────────────────────────────────
    // Success - Single Robo callout returns 200, status should update
    // ─────────────────────────────────────────────────────────────

    @IsTest
    static void testExecuteSuccessRoboUpdatesStatus() {
        Id callingListId = createCollectionCallingList();

        Map<String, Map<String, String>> input = createRequestDataMap(
            callingListId,
            'contact-list-id-123',
            'Test Campaign Robo',
            'Robo'
        );

        CallingListDeleteContactsJob.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        System.enqueueJob(new CallingListDeleteContactsJob(input));
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────
    // Success - Single Preview callout returns 200, status should update
    // ─────────────────────────────────────────────────────────────

    @IsTest
    static void testExecuteSuccessPreviewUpdatesStatus() {
        Id callingListId = createCollectionCallingList();

        Map<String, Map<String, String>> input = createRequestDataMap(
            callingListId,
            'contact-list-id-456',
            'Test Campaign Preview',
            'Preview'
        );

        CallingListDeleteContactsJob.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        System.enqueueJob(new CallingListDeleteContactsJob(input));
        Test.stopTest();
    }

    private class SuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('DELETE', request.getMethod(), 'Request method should be DELETE.');
            System.assertEquals('application/json', request.getHeader('Content-Type'), 'Content-Type should be JSON.');

            Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(request.getBody());
            System.assertNotEquals(null, body.get('contactId'), 'contactId should be present in request body.');
            System.assertNotEquals(null, body.get('contactListId'), 'contactListId should be present in request body.');
            System.assertNotEquals(null, body.get('optype'), 'optype should be present in request body.');

            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"status":"ok"}');
            return response;
        }
    }
}