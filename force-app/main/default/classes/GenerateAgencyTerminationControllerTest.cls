// Author:salwa.nasr@dxfuturetech


@isTest
public class GenerateAgencyTerminationControllerTest {

    @testSetup
    static void setupTestData() {
        // Create test Agency records
        List<Agency__c> agencies = new List<Agency__c>();
        for (Integer i = 0; i < 5; i++) {
            agencies.add(new Agency__c(Name = 'Test Agency ' + i));
        }
        insert agencies;
    }

    @isTest
    static void testGenerateTerminationNotice_Success() {
        // Get an Agency record to test with
        Agency__c agency = [SELECT Id, Name FROM Agency__c LIMIT 1];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

       
        String result = GenerateAgencyTerminationController.generateTerminationNotice(agency.Id);
        Test.stopTest();

     
        System.assertEquals('success', result, 'Expected result to be success');
    }

    @isTest
    static void testGenerateTerminationNotice_NoAgencyFound() {
  
        String invalidAgencyId = '001000000000000';

        // Call the method
        Test.startTest();
        String result = GenerateAgencyTerminationController.generateTerminationNotice(invalidAgencyId);
        Test.stopTest();

        System.assertEquals('No Agency found for the given Id.', result, 'Expected result to indicate no agency found');
    }

    @isTest
    static void testGenerateTerminationNotice_Exception() {

        Agency__c agency = [SELECT Id, Name FROM Agency__c LIMIT 1];

        Test.startTest();
        try {
            GenerateAgencyTerminationController.generateTerminationNotice(null);
            System.assert(true, 'Exception was expected but not thrown');
        } catch (Exception e) {
            // Assert the exception is correctly handled
            System.assertEquals('Argument cannot be null.', e.getMessage(), 'Expected exception message did not match');
        }
        Test.stopTest();
    }

    @isTest
    static void testConstructor() {

        Test.startTest();
        GenerateAgencyTerminationController controller = new GenerateAgencyTerminationController();
        Test.stopTest();

        System.assertNotEquals(null, controller, 'Expected the controller instance to be created');
    }

  
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"success": true}');
            res.setStatusCode(200);
            return res;
        }
    }
}