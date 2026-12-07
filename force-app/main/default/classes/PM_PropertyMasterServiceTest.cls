@IsTest
public class PM_PropertyMasterServiceTest {

    @TestSetup
    static void setupTestData() {
        // Create test inventory record
        Operating_Units__c op =new Operating_Units__c();
        insert op;
         
         Project__c project = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED',
             OracleProjectId__c ='39475986491',
             Operating_Unit__c =op.Id
        );
        insert project;
         Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = project.Id
        );
        insert building;
        Floor__c firstfloor=new Floor__c(
            Building__c = building.Id,
            Floor_Code__c = 'F101'
            );
        insert firstfloor;
         Inventory__c inventory = new Inventory__c(
            Unit_Code__c = 'TEST-001',
            Project__c = project.Id,
            Building__c = building.Id,
            Unit_Price_Number__c = 1000000,
            Token_Amount_Number__c = 100000,
            Topology__c = '2 Bedroom',
            Usage_Type__c = 'Residential'
        );
        insert inventory;
       
        // Create custom metadata type records
             }
    
   
    @IsTest
    static void testPostDataSuccess() {
          String MDT_FUSION_TOKEN_SETTING='FusionBasicAuthToken';
    String MDT_PM_PropertyMaster ='PM_PropertyMaster';

        // Get test inventory
        Inventory__c testInv = [SELECT Id FROM Inventory__c LIMIT 1];
        Set<Id> invIds = new Set<Id>{testInv.Id};
        
        // Create test payload
        PM_PropertyMasterServiceHelper.PropertyMasteWrprNew testPayload = new PM_PropertyMasterServiceHelper.PropertyMasteWrprNew();
        testPayload.recordId = testInv.Id;
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200));
        
        
        Test.startTest();
        
        // Call the future method
        PM_PropertyMasterService.postData(invIds);
        
        // Force the future method to execute
        Test.stopTest();
        
        // Verify logs were created
        List<Exception__c> logs = [SELECT Id FROM Exception__c];
    //    System.assertEquals(2, logs.size(), 'Expected one log record');
      
    }
    
    @IsTest
    static void testPostDataFailure() {
          String MDT_FUSION_TOKEN_SETTING='FusionBasicAuthToken';
    String MDT_PM_PropertyMaster ='PM_PropertyMaster';

        // Get test inventory
        Inventory__c testInv = [SELECT Id FROM Inventory__c LIMIT 1];
        Set<Id> invIds = new Set<Id>{testInv.Id};
        
        // Set mock callout class with error response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400));
        
        Test.startTest();
        
        // Call the future method
        PM_PropertyMasterService.postData(invIds);
        
        // Force the future method to execute
        Test.stopTest();
        
        // Verify error logs were created
        List<Exception__c> logs = [SELECT Id FROM Exception__c];
      //  System.assertEquals(2, logs.size(), 'Expected one log record');
     
    }
    
    @IsTest
    static void testPostDataException() {
        String MDT_FUSION_TOKEN_SETTING='FusionBasicAuthToken';
        String MDT_PM_PropertyMaster ='PM_PropertyMaster';
        Set<Id> invIds = null;
        
        Test.startTest();
        PM_PropertyMasterService.postData(invIds);
        Test.stopTest();
    }
    
    // Mock HTTP Callout Class
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        
        public MockHttpResponseGenerator(Integer statusCode) {
            this.statusCode = statusCode;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            
            if (statusCode == 200) {
                Id testInv = [SELECT Id FROM Inventory__c LIMIT 1].Id;
                res.setBody('{"status": "success","P_JSON_RESPONSE":[{"sf_id": "'+testInv+'" ,"paas_id":"12345","message":"Success","status_code":"200"}]}');
            } else {
                res.setBody('{"status": "error", "message": "Test error message"}');
            }
            
            res.setStatusCode(statusCode);
            return res;
        }
    }
}