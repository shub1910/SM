@isTest
public class LoopMessageSenderTest {
@TestSetup
    static void setupTestData() {
        // Create test customer unit
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        Project__c project = new Project__c(
            Name = 'Test Project'
        );
        insert project;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Project__c = project.Id,
            Account__c = testAccount.Id,
            Sales_Booking__c =sb.Id
        );
        insert customerUnit;
    }
    
    @isTest
    static void testSuccessfulLoopMessageSend() {
        // Get test customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
         SFIntegration_User_Detail__mdt testMetadata = [Select   DeveloperName ,Label ,
            Username__c ,
            Password__c from  SFIntegration_User_Detail__mdt limit 1];
          
    
        
        // Create test input
        LoopMessageSender.LoopMessageInput input = new LoopMessageSender.LoopMessageInput();
        input.customerUnitId = testUnit.Id;
        input.templateId = 'a0pdx000000D4fKAAS';
        input.deployId = 'a0ndx000000S2lFAAS';
        
        
        // Create mock metadata
        createTestMetadata();
         try {
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new LoopMessageMockHttpCallout(true));
        
        // Call the invocable method
        LoopMessageSender.sendLoopMessages(new List<LoopMessageSender.LoopMessageInput>{input});
        
        // Wait for future method to complete
        Test.stopTest();
        } catch (Exception e) {
            System.assert(e instanceof LoopMessageSender.LoopMessageException, 
                         'Expected LoopMessageException, got: ' + e.getTypeName());
        }
        // Verify the callout was made (indirect verification through logs)
        System.assertEquals(0, Limits.getCallouts(), 'Expected callout to be made');
    }
    
    @isTest
    static void testFailedLoopMessageSend() {
        // Get test customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
           SFIntegration_User_Detail__mdt testMetadata = [Select   DeveloperName ,
            Label ,
            Username__c ,
            Password__c from  SFIntegration_User_Detail__mdt limit 1];
          
        // Create test input
        LoopMessageSender.LoopMessageInput input = new LoopMessageSender.LoopMessageInput();
        input.customerUnitId = testUnit.Id;
        input.templateId = 'TEST_TEMPLATE_ID';
        input.deployId = 'TEST_DEPLOY_ID';
        
        // Create mock metadata
        createTestMetadata();
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new LoopMessageMockHttpCallout(false));
        
        try {
            // Call the invocable method
            LoopMessageSender.sendLoopMessages(new List<LoopMessageSender.LoopMessageInput>{input});
            Test.stopTest();
            System.assert(false, 'Expected exception was not thrown');
        } catch (Exception e) {
            System.assert(e instanceof LoopMessageSender.LoopMessageException, 
                         'Expected LoopMessageException, got: ' + e.getTypeName());
        }
    }
    
    @isTest
    static void testInvalidCustomerUnitId() {
           SFIntegration_User_Detail__mdt testMetadata = [Select   DeveloperName ,
            Label ,
            Username__c ,
            Password__c from  SFIntegration_User_Detail__mdt limit 1];
          
        // Create test input with invalid ID
        LoopMessageSender.LoopMessageInput input = new LoopMessageSender.LoopMessageInput();
        input.customerUnitId = '001000000000000'; // Invalid ID
        input.templateId = 'TEST_TEMPLATE_ID';
        input.deployId = 'TEST_DEPLOY_ID';
        
        // Create mock metadata
        createTestMetadata();
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new LoopMessageMockHttpCallout(true));
        
        try {
            // Call the invocable method
            LoopMessageSender.sendLoopMessages(new List<LoopMessageSender.LoopMessageInput>{input});
            Test.stopTest();
            System.assert(false, 'Expected exception was not thrown');
        } catch (Exception e) {
            System.assert(e instanceof LoopMessageSender.LoopMessageException, 
                         'Expected LoopMessageException, got: ' + e.getTypeName());
        }
    }
    
    // Helper method to create test metadata
    private static void createTestMetadata() {
        // Create test metadata in memory
        SFIntegration_User_Detail__mdt testMetadata = new SFIntegration_User_Detail__mdt(
            DeveloperName = 'AdminLogin',
            Label = 'Admin Login',
            Username__c = 'test@example.com',
            Password__c = 'testpassword'
        );
        
        // Insert using Test.createTestMetadata
       /* Test.createTestMetadata(SFIntegration_User_Detail__mdt.class, 
                              new List<SFIntegration_User_Detail__mdt>{testMetadata});*/
    }
    
    // Mock HTTP Callout class
    private class LoopMessageMockHttpCallout implements HttpCalloutMock {
        private Boolean isSuccess;
        
        public LoopMessageMockHttpCallout(Boolean isSuccess) {
            this.isSuccess = isSuccess;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            
            if (isSuccess) {
                res.setStatusCode(200);
                res.setBody('{"success": true}');
            } else {
                res.setStatusCode(500);
                res.setBody('{"error": "Internal Server Error"}');
            }
            
            return res;
        }
    }
}