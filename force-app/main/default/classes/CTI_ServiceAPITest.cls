@isTest
private class CTI_ServiceAPITest {
    @TestSetup
    static void setupTestData() {
        
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@email.com'
        );
        insert testAccount;
        
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia'
        );
        insert testProject;
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
        
        Buyer__c buyer = new Buyer__c(
            Platform_Source__c = 'Bangalore Event', 
            Medium__c = 'Walk-in', 
            Sales_Booking__c = sb.Id,
            Status__c = 'Active', 
            Email__c = 'buyer1@yopmail.com');
        
        Insert buyer;
        
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 1; i <= 5; i++) {
            receipts.add(new Receipt__c(
                Customer_Unit__c = testUnit.Id,
                Sales_Booking__c = sb.Id,
                Is_Receipt_Reversed__c = false,
                Receipt_Date__c = Date.today(),
                Receipt_Amount_Number__c = 100.00 * i,
                Mode_of_Payment__c = 'Credit Card',
                Oracle_Receipt_Status__c = 'CLEARED',
                Approval_Status__c = 'Approved'
            ));
        }
        insert receipts;
    }
    
    private static void setupRestContextForPost(String endpoint, String requestBody) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = endpoint;
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);
        
        RestContext.request = req;
        RestContext.response = res;
    }
    
    @isTest
    static void testSOAEndpointSuccessPost() {
        Customer_Unit__c testUnit = [SELECT Id, Account__c FROM Customer_Unit__c LIMIT 1];
        
        String requestBody = JSON.serialize(new Map<String, String>{
            'accountId' => testUnit.Account__c,
                'unitId' => testUnit.Id
                });
        
        setupRestContextForPost('/samanaSFDC/sendEmail/SendSOA', requestBody);
        
        Test.startTest();
        CTI_ServiceAPI.handlePostRequest();
        Test.stopTest();
        
        RestResponse res = RestContext.response;
        System.assertNotEquals(null, res.responseBody, 'Response body should not be null');
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
    }
    
    @isTest
    static void testReceiptsEndpointSuccessPost() {
        Customer_Unit__c testUnit = [SELECT Id, Sales_Booking__c, Account__c FROM Customer_Unit__c LIMIT 1];
        
        Receipt__c testReceipt = new Receipt__c(
            Customer_Unit__c = testUnit.Id,
            Sales_Booking__c = testUnit.Sales_Booking__c,
            Oracle_Receipt_Status__c = 'CLEARED',
            Approval_Status__c = 'Approved',
            Receipt_Amount_Number__c = 1000
        );
        insert testReceipt;
        
        String requestBody = JSON.serialize(new Map<String, String>{
            'accountId' => testUnit.Account__c,
                'unitId' => testUnit.Id
                });
        
        setupRestContextForPost('/samanaSFDC/sendEmail/SendReceipt', requestBody);
        
        Test.startTest();
        CTI_ServiceAPI.handlePostRequest();
        Test.stopTest();
        
        RestResponse res = RestContext.response;
        System.assertNotEquals(null, res.responseBody, 'Response body should not be null');
    }
    
    @isTest
    static void testMissingUnitIdParameterPost() {
        List<Account> testAcc = [Select Id from Account Where Name = 'Test Account'];
        String requestBody = JSON.serialize(new Map<String, String>{
            'accountId' => testAcc[0].Id
                });
        
        setupRestContextForPost('/samanaSFDC/sendEmail/SendSOA', requestBody);
        
        Test.startTest();
        CTI_ServiceAPI.handlePostRequest();
        Test.stopTest();
        
        RestResponse res = RestContext.response;
        System.assertEquals(400, res.statusCode, 'Should return 400 for missing unitId');
        
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(400, responseMap.get('status_code'), 'Status code should be 400');
        System.assert(String.valueOf(responseMap.get('status_message')).contains('UnitId'), 'Error message should mention UnitId');
    }
    
    @isTest
    static void testEmptyRequestBodyPost() {
        setupRestContextForPost('/samanaSFDC/sendEmail/SendSOA', '');
        
        Test.startTest();
        CTI_ServiceAPI.handlePostRequest();
        Test.stopTest();
        
        RestResponse res = RestContext.response;
        System.assertEquals(500, res.statusCode, 'Should return 500 for empty request body');
        
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(500, responseMap.get('status_code'), 'Status code should be 500');
    }
    
    @isTest
    static void testInvalidJsonPost() {
        setupRestContextForPost('/samanaSFDC/sendEmail/SendSOA', '{invalid json');
        
        Test.startTest();
        CTI_ServiceAPI.handlePostRequest();
        Test.stopTest();
        
        RestResponse res = RestContext.response;
        System.assertEquals(500, res.statusCode, 'Should return 500 for invalid JSON');
        
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(500, responseMap.get('status_code'), 'Status code should be 500');
    }
}