@isTest
public class AWSPayment_CtlTest {
  @TestSetup
    static void setupTestData() {
        // Create test EOI record
        EOI__c testEOI = new EOI__c(
            Deposit_Amount__c = 1000.00,
            Currency__c = 'USD',
            Email_Address__c = 'test@example.com'
        );
        insert testEOI;
    }
    
    @IsTest
    static void testConstructorWithValidRecordId() {
        // Setup
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        // Set up the page parameters
        //PageReference pageRef = Page.YourPageName; // Replace with actual page name
        //Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('recordId', testEOI.Id);
        
        // Mock HTTP response
        Test.setMock(HttpCalloutMock.class, new PayfortHttpCalloutMock());
        
        // Execute
        Test.startTest();
        AWSPayment_Ctl controller = new AWSPayment_Ctl();
        Test.stopTest();
        
        // Verify
        System.assertNotEquals(null, controller.signature, 'Signature should not be null');
        System.assertNotEquals(null, controller.merchantReference, 'Merchant reference should not be null');
        System.assertEquals('en', controller.language, 'Language should be set to en');
    }
    
    @IsTest
    static void testConstructorWithoutRecordId() {
        // Setup
      //  PageReference pageRef = Page.YourPageName; // Replace with actual page name
      //  Test.setCurrentPage(pageRef);
        
        // Execute
        Test.startTest();
        AWSPayment_Ctl controller = new AWSPayment_Ctl();
        Test.stopTest();
        
        // Verify
      //  System.assert(controller.response.contains('Parameters'), 'Response should contain parameters message');
    }
    
    @IsTest
    static void testUpdatePaymentStatus() {
        // Setup
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
       // PageReference pageRef = Page.YourPageName; // Replace with actual page name
       // Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('recordId', testEOI.Id);
        
        // Execute
        Test.startTest();
        AWSPayment_Ctl controller = new AWSPayment_Ctl();
        PageReference result = controller.updatePaymentStatus();
        Test.stopTest();
        
        // Verify
        EOI__c updatedEOI = [SELECT EOI_Merchant_Reference__c FROM EOI__c WHERE Id = :testEOI.Id];
        System.assertNotEquals(null, updatedEOI.EOI_Merchant_Reference__c, 'Merchant reference should be updated');
    }
    
    @IsTest
    static void testLogResponseManuallySuccess() {
        // Setup
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
       // PageReference pageRef = Page.YourPageName; // Replace with actual page name
        //Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('recordId', testEOI.Id);
        
        // Execute
        Test.startTest();
        AWSPayment_Ctl controller = new AWSPayment_Ctl();
        controller.response = '{"merchant_reference":"TEST123","response_message":"Success"}';
        controller.logResponseManually();
        Test.stopTest();
        
        // Verify
        List<Exception__c> logs = [SELECT Success_Fail__c, EOI_Merchant_Reference__c FROM Exception__c];
        System.assertEquals(1, logs.size(), 'One exception log should be created');
        System.assertEquals('Success', logs[0].Success_Fail__c, 'Success_Fail__c should be Success');
     //   System.assertEquals('TEST123', logs[0].EOI_Merchant_Reference__c, 'Merchant reference should match');
    }
    
    @IsTest
    static void testLogResponseManuallyFailure() {
        // Setup
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
      //  PageReference pageRef = Page.YourPageName; // Replace with actual page name
       // Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('recordId', testEOI.Id);
        
        // Execute
        Test.startTest();
        AWSPayment_Ctl controller = new AWSPayment_Ctl();
        controller.response = '{"merchant_reference":"TEST123","response_message":"Failure"}';
        controller.logResponseManually();
        Test.stopTest();
        
        // Verify
        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assertEquals(1, logs.size(), 'exception log should be created for failure response');
    }
    
    // Mock HTTP Callout class
    private class PayfortHttpCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"merchant_reference":"TEST123","response_message":"Success"}');
            res.setStatusCode(200);
            return res;
        }
    }
}