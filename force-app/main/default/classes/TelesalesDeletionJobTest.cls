@isTest
private class TelesalesDeletionJobTest {

    private class GenericHttpMock implements HttpCalloutMock {
        private Integer statusCode;
        private String responseBody;

        GenericHttpMock(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }

        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(responseBody);
            return res;
        }
    }

    @isTest
    static void testExecute_SuccessResponse() {
        
        Lead ld = new Lead(
            LastName = 'DeleteTestLead',
            Company = 'Test Company',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8234567000',
            Call_Back_Date_Time__c = DateTime.now().addDays(1),
            OwnerId = UserInfo.getUserId(),
            Email = 'testdelete@gmail.com'
        );
        insert ld;

        Map<Id, Map<String, String>> requestDataMap = new Map<Id, Map<String, String>>();
        requestDataMap.put(ld.Id, new Map<String, String>{ 'contactListId' => 'CL-12345' });

        Test.setMock(HttpCalloutMock.class, new GenericHttpMock(200, '{"result":"deleted"}'));

        // Force sandbox path so the named credential 'Boomi_SB' is used
        TelesalesDeletionJob.runningInASandbox = true;

        Test.startTest();
        System.enqueueJob(new TelesalesDeletionJob(requestDataMap));
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Expected an integration log to be created on success');
    }

    @isTest
    static void testExecute_FailureStatusCode() {
        
        Lead ld = new Lead(
            LastName = 'DeletionTestLeadFail',
            Company = 'Test Company',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8234007000',
            Call_Back_Date_Time__c = DateTime.now().addDays(1),
            OwnerId = UserInfo.getUserId(),
            Email = 'testdeletefail@gmail.com'
        );
        insert ld;

        Map<Id, Map<String, String>> requestDataMap = new Map<Id, Map<String, String>>();
        requestDataMap.put(ld.Id, new Map<String, String>{ 'contactListId' => 'CL-99999' });

        Test.setMock(HttpCalloutMock.class, new GenericHttpMock(500, '{"error":"failed"}'));

        TelesalesDeletionJob.runningInASandbox = true;

        Test.startTest();
        System.enqueueJob(new TelesalesDeletionJob(requestDataMap));
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Expected a failure log to be created on non-200 response');
    }

    @isTest
    static void testExecute_MultipleRecords() {
        List<Lead> leads = new List<Lead>{
            new Lead(LastName = 'DeletionMulti1', Company = 'Test Company', Mobile_Country_Code__c = 'India: 91', MobilePhone = '8200007000',Email = 'DeletionMulti1@gmail.com'),
            new Lead(LastName = 'DeletionMulti2', Company = 'Test Company', Mobile_Country_Code__c = 'India: 91', MobilePhone = '8233007000',Email = 'DeletionMulti2@gmail.com')
        };
        insert leads;

        Map<Id, Map<String, String>> requestDataMap = new Map<Id, Map<String, String>>();
        for (Lead ld : leads) {
            requestDataMap.put(ld.Id, new Map<String, String>{ 'contactListId' => 'CL-' + ld.Id });
        }

        Test.setMock(HttpCalloutMock.class, new GenericHttpMock(200, '{"result":"deleted"}'));

        TelesalesDeletionJob.runningInASandbox = true;

        Test.startTest();
        System.enqueueJob(new TelesalesDeletionJob(requestDataMap));
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
    }

    @isTest
    static void testRunningInASandboxDefaultsFromOrgUrl() {
        Boolean value = TelesalesDeletionJob.runningInASandbox;
        System.assertNotEquals(null, value, 'runningInASandbox should resolve to true or false, not null');
    }
}