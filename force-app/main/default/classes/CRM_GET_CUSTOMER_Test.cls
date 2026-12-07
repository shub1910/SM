@isTest
private class CRM_GET_CUSTOMER_Test {

    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            // Create a new HTTPResponse
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"message":"This is a mock response."}');
            res.setStatusCode(200);
            return res;
        }
    }

    class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }
    @testSetup
    static void setup() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Project__c testProject = new Project__c();
        testProject.Project_Code__c = 'TV';
        testProject.Project_Currency__c = 'AED';
        insert testProject;

        Sales_Booking__c testSalesBooking = new Sales_Booking__c(First_Name__c = 'Test Booking', Email__c = 'test@example.com',
                                                                 KYC_Done__c = false, SPA_Status__c = 'Signed SPA Received by Buyer', Project__c = testProject.Id,
                                                                 Grace_Period_Approval_Status__c = 'Approved');
        insert testSalesBooking;

        // Create test Customer Unit
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Status__c = 'SPA Executed'
        );
        insert testCustomerUnit;

        // Create test Customer_Unit__c with active status
        /**Customer_Unit__c activeCustomerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = testAccount.Id,
            Unit_Active__c = 'Yes'
        );
        insert activeCustomerUnit;**/

        // Create test Customer_Unit__c with inactive status
        Customer_Unit__c inactiveCustomerUnit = new Customer_Unit__c(
            Name = 'Inactive Unit',
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Status__c = 'Cancelled'
        );
        insert inactiveCustomerUnit;
    }

    @isTest
    static void testDoGet_Success() {
        Test.startTest();
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        Customer_Unit__c testCustomerUnit = [SELECT Id,Name FROM Customer_Unit__c  where Status__c != 'Terminated' LIMIT 1];
        req.requestURI = '/services/apexrest/getCustomer/';
        req.addParameter('unitName', testCustomerUnit.Name);
        RestContext.request = req;
        RestContext.response = res;
        
        CRM_GET_CUSTOMER.doGet();

        Test.stopTest();

        // Verify response
        System.assertEquals(200, res.statusCode);
        String responseBody = res.responseBody.toString();
        //System.assert(responseBody.contains('"accountName":"Test Account"'));
    }

    @isTest
    static void testDoGet_MissingParameter() {
        Test.startTest();
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/getCustomer/';
        RestContext.request = req;
        RestContext.response = res;
       
        CRM_GET_CUSTOMER.doGet();
        Test.stopTest();
        // Verify response
        System.assertEquals(400, res.statusCode);
        String responseBody = res.responseBody.toString();
       // System.assert(responseBody.contains('Error: Missing required parameter "unitName".'));
    }

    @isTest
    static void testDoGet_UnitNotFound() {
        Test.startTest();
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/getCustomer/';
        req.addParameter('unitName', 'Nonexistent Unit');
        RestContext.request = req;
        RestContext.response = res;
        
        CRM_GET_CUSTOMER.doGet();
        Test.stopTest();
        // Verify response
        System.assertEquals(404, res.statusCode);
        String responseBody = res.responseBody.toString();
       // System.assert(responseBody.contains('Error: No active Customer Unit found with the provided unit name.'));
    }

    @isTest
    static void testDoGet_InactiveUnit() {
        Test.startTest();
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/getCustomer/';
        req.addParameter('unitName', 'Inactive Unit');
        RestContext.request = req;
        RestContext.response = res;
        
        CRM_GET_CUSTOMER.doGet();
        Test.stopTest();
        // Verify response
        System.assertEquals(404, res.statusCode);
        String responseBody = res.responseBody.toString();
       // System.assert(responseBody.contains('Error: No active Customer Unit found with the provided unit name.'));
    }

    @isTest
    static void testDoGet_ExceptionHandling() {

        // Mocking an exception scenario by manipulating the unitName parameter
        Test.startTest();
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/getCustomer/';
        req.addParameter('unitName', ''); // This will cause an exception in the query
        RestContext.request = req;
        RestContext.response = res;
        
        CRM_GET_CUSTOMER.doGet();
        Test.stopTest();

        // Verify response
        System.assertEquals(400, res.statusCode);
        String responseBody = res.responseBody.toString();
       // System.assert(responseBody.contains('Error: Missing required parameter "unitName".'));
    }
}