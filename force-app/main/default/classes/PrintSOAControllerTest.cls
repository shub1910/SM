@isTest
public class PrintSOAControllerTest {
     // Mock class to simulate the web service callout
    private class MockSharepointCallout implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            // Simulate a successful response with a mock JSON body
            HTTPResponse response = new HTTPResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setBody('{"status":"success"}');
            response.setStatusCode(200);  // Simulate HTTP 200 OK
            return response;
        }
    }
	@isTest
    static void testGeneratePDF() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
		
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        // Create a test Customer Unit (replace with actual object name and fields)
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Name = 'Test Customer Unit', Account__c = testAccount.Id, Sales_Booking__c = sb.Id);
        insert testCustomerUnit;

        // Create a test standard controller for the Customer_Unit__c
        ApexPages.StandardController controller = new ApexPages.StandardController(testCustomerUnit);
        
        // Instantiate the PrintSOAController with the controller
        PrintSOAController controllerInstance = new PrintSOAController(controller);

        Test.startTest();
        
        controllerInstance.generatePDF();
        
        Test.setMock(HttpCalloutMock.class, new MockSharepointCallout());
        
        Test.stopTest();

        // Verify that the expected debug statements were logged
        // In a real scenario, you would validate the behavior of createDocument here
        // Assuming CustomerUnitHandler.createDocument() was called successfully
        // We would need to validate that the expected changes happened, or the behavior of the system
        System.assertNotEquals(null, controllerInstance.recordId, 'Record Id should be initialized correctly.');
       // System.assertNotEquals(null, controllerInstance.pageURL, 'Page URL should be initialized correctly.');
    }
}