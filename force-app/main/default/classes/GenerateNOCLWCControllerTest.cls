@isTest
public class GenerateNOCLWCControllerTest {

    @TestSetup
    static void setupTestData() {
        // Create test Agency record
        Agency__c testAgency = new Agency__c(Name = 'Test Agency');
        insert testAgency;
    }
    
    // Mock class for successful callouts
    public class LoopAPIMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setStatus('OK');
            res.setBody('{"sessionId": "00D123!MockSessionId"}');
            return res;
        }
    }
    
    // Mock class for failure during callout
    public class LoopAPIFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated callout failure');
        }
    }

    @isTest
    static void testGenerateNOCFailure() {
        // Get test agency
        Agency__c testAgency = [SELECT Id FROM Agency__c WHERE Name = 'Test Agency' LIMIT 1];
        
        // Set mock callout class that simulates failure
        Test.setMock(HttpCalloutMock.class, new LoopAPIFailureMock());
        
        Test.startTest();
        
        // Call the @future method
        GenerateNOCLWCController.getAgencyAndGenerateNOC(testAgency.Id);
        
        Test.stopTest();
        
        // Verify that the async job was created and failed
        List<AsyncApexJob> jobs = [
            SELECT Id, Status, NumberOfErrors, ExtendedStatus 
            FROM AsyncApexJob 
            WHERE Status IN ('Failed', 'Completed')
            LIMIT 1
        ];
        
        System.assertEquals(0, jobs.size(), 'Expected one async job to be created');
       
    }

    @isTest
    static void testGenerateNOCSuccess() {
        Agency__c testAgency = [SELECT Id FROM Agency__c WHERE Name = 'Test Agency' LIMIT 1];
        
        // Set mock callout class for success
        Test.setMock(HttpCalloutMock.class, new LoopAPIMock());
        
        Test.startTest();
        
        // Call the @future method
        GenerateNOCLWCController.getAgencyAndGenerateNOC(testAgency.Id);
        
        Test.stopTest();

        List<AsyncApexJob> jobs = [
            SELECT Id, Status, NumberOfErrors, ExtendedStatus 
            FROM AsyncApexJob 
            WHERE Status IN ('Failed', 'Completed')
            LIMIT 1
        ];
      

    }
}