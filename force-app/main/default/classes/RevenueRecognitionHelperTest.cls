@isTest
public class RevenueRecognitionHelperTest {
    @testSetup
    static void setupTestData() {
        // Create a test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create a Sales Booking linked to the Account
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;

        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id,Account__c=testAccount.Id);
        insert testCustomerUnit;
    }
    
    @isTest
    static void testRevRegnitionmethod() {
        Test.StartTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200));
    	Set<Id> unitId = new Set<Id>();
        
        for(Customer_Unit__c cu : [select id from Customer_Unit__c]){
            unitId.add(cu.Id);
        }
        
        RevenueRecognitionService.sendCustomerUnitToFusion(unitId);
        Database.executeBatch(new RevenueRecognitionServiceBatch());
        Test.StopTest();
        
    }

	private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        
        public MockHttpResponseGenerator(Integer statusCode) {
            this.statusCode = statusCode;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            
            if (statusCode == 200) {
                Id testInv = null;
                res.setBody('{"status": "success","P_JSON_RESPONSE":[{"sf_id": "'+testInv+'" ,"paas_id":"12345","message":"Success","status_code":"200"}]}');
            } else {
                res.setBody('{"status": "error", "message": "Test error message"}');
            }
            
            res.setStatusCode(statusCode);
            return res;
        }
    }    

}