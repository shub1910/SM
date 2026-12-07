// Covered CustomerUnitHelper class as well
@IsTest
public class CustomerUnitServiceTest {
	@TestSetup
    static void setupTestData() {
        // Create test records needed across test methods
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        
        Sales_Booking__c booking = new Sales_Booking__c();
        insert booking;
        
        Operating_Units__c operatingunit = new Operating_Units__c(Name = 'Test Operating Unit');
        insert operatingunit;
        
        Project__c project = New Project__c(
            Name = 'Test Project',
            Operating_Unit__c = operatingunit.Id,
            OracleProjectId__c = 'ORCL123'
        );
        insert project;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = testAccount.Id,
            Project__c = project.id,
            Status__c = 'Active',
            Sales_Booking__c = booking.id
        );
        insert testUnit;
     
    }
    @isTest
    static void testSuccessfulCallout() {
        // Get the test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id, CreatedDate, LastModifiedBy.Name, Status__c FROM Customer_Unit__c LIMIT 1];
        Set<Id> custUnitIds = new Set<Id>{testUnit.Id};
        Operating_Units__c operatingunit = [SELECT Id FROM Operating_Units__c LIMIT 1];
       
        List<CustomerUnitHelper.RevenueRecognitionWrpr> testWrprList = new List<CustomerUnitHelper.RevenueRecognitionWrpr>();
        CustomerUnitHelper.RevenueRecognitionWrpr testWrpr = new CustomerUnitHelper.RevenueRecognitionWrpr();
        testWrpr.recordId = testUnit.Id;
        testWrpr.businessUnitId = operatingunit.id;
        testWrpr.currentStatus = testUnit.Status__c;
        testWrprList.add(testWrpr);
                
        String mockResponse = '{"status": "success"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        
        // Call the method
        CustomerUnitService.sendCustomerUnitToFusion(custUnitIds);
        
        // Wait for the future method to complete
        Test.stopTest();
  
    }
    
    // Test failed callout
    @isTest
    static void testFailedCallout() {
        // Get the test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id, Status__c FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        Set<Id> custUnitIds = new Set<Id>{testUnit.Id};
        
        String mockResponse = '{"error": "Failed to process request"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, mockResponse));
        
        Test.startTest();
        
        // Call the method
        CustomerUnitService.sendCustomerUnitToFusion(custUnitIds);
        
        // Wait for the future method to complete
        Test.stopTest();
        
        
    }
    
    // Test exception handling
    @isTest
    static void testExceptionHandling() {
        // Get the test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        Set<Id> custUnitIds = new Set<Id>{testUnit.Id};
        
        // Set up the mock callout to throw an exception
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(true));

        Test.startTest();
        
        // Call the method
        CustomerUnitService.sendCustomerUnitToFusion(custUnitIds);
        
        // Wait for the future method to complete
        Test.stopTest();
        
      
    }
    
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String response;
        private Boolean throwException;
        
        public MockHttpResponseGenerator(Integer statusCode, String response) {
            this.statusCode = statusCode;
            this.response = response;
            this.throwException = false;
        }
        
        public MockHttpResponseGenerator(Boolean throwException) {
            this.throwException = throwException;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            if (throwException) {
                throw new CalloutException('Forced test exception');
            }
            
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(response);
            res.setStatusCode(statusCode);
            return res;
        }
    }
}