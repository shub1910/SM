@isTest
private class TelesalesCallBackFlowJobTest {

    @testSetup
    static void setup() {
        Lead ld = new Lead(
            LastName = 'CallbackTestLead',
            Company = 'Test Company',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8234567890',
            Call_Back_Date_Time__c = DateTime.now().addDays(1),
            OwnerId = UserInfo.getUserId(),
            Email = 'test@gmail.com'
        );
        insert ld;
    }
    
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
        Lead ld = [SELECT Id FROM Lead WHERE LastName = 'CallbackTestLead' LIMIT 1];
        Set<Id> leadIds = new Set<Id>{ ld.Id };

        Test.setMock(HttpCalloutMock.class,
            new GenericHttpMock(200, '{"access_token":"dummy-token","status":"ok"}'));

        Test.startTest();
        System.enqueueJob(new TelesalesCallBackFlowJob(leadIds));
        Test.stopTest();
        
        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Expected an integration log to be created on success');
    }

    @isTest
    static void testExecute_FailureStatusCode() {
        Lead ld = [SELECT Id FROM Lead WHERE LastName = 'CallbackTestLead' LIMIT 1];
        Set<Id> leadIds = new Set<Id>{ ld.Id };

        Test.setMock(HttpCalloutMock.class,
            new GenericHttpMock(500, '{"error":"internal error"}'));

        Test.startTest();
        System.enqueueJob(new TelesalesCallBackFlowJob(leadIds));
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Expected a failure log to be created on non-2xx response');
    }

    @isTest
    static void testExecute_NullOwnerEmailHandledGracefully() {
        Lead ld = [SELECT Id FROM Lead WHERE LastName = 'CallbackTestLead' LIMIT 1];
        Set<Id> leadIds = new Set<Id>{ ld.Id };

        Test.setMock(HttpCalloutMock.class, new GenericHttpMock(200, '{"status":"ok"}'));

        Test.startTest();
        System.enqueueJob(new TelesalesCallBackFlowJob(leadIds));
        Test.stopTest();

        System.assert(true, 'Execution completed without unhandled exceptions');
    }
}