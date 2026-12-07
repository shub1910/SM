@isTest
public class AWSInvoicePayment_CtlTest {
  @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com' // Ensure this field exists on Account
        );
        insert testAccount;
		Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        // Create Customer Unit record
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Sales_Booking__c = sb.id
        );
        insert testCustomerUnit;

        // Create Invoice record with lookup to Customer_Unit__c
        Invoice__c testInv = new Invoice__c(
            Currency__c = 'USD',
            Customer_Unit__c = testCustomerUnit.Id // Assign related Customer Unit
        );
        insert testInv;
    }
    
    @IsTest
    static void testConstructorWithValidRecordId() {
        // Setup
        Invoice__c testInv = [SELECT Id FROM Invoice__c LIMIT 1];
        
        // Set up the page parameters
        //PageReference pageRef = Page.YourPageName; // Replace with actual page name
        //Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('recordId', testInv.Id);
        
        // Mock HTTP response
        Test.setMock(HttpCalloutMock.class, new PayfortHttpCalloutMock());
        
        // Execute
        Test.startTest();
        AWSInvoicePayment_Ctl controller = new AWSInvoicePayment_Ctl();
        Test.stopTest();
        
       
    }
    
    @IsTest
    static void testConstructorWithoutRecordId() {
        // Setup
      //  PageReference pageRef = Page.YourPageName; // Replace with actual page name
      //  Test.setCurrentPage(pageRef);
        
        // Execute
        Test.startTest();
        AWSInvoicePayment_Ctl controller = new AWSInvoicePayment_Ctl();
        Test.stopTest();
        
        // Verify
      //  System.assert(controller.response.contains('Parameters'), 'Response should contain parameters message');
    }
    @isTest
    static void testUpdateInvoicePaymentStatus() {
        Test.startTest();
        Invoice__c testInvoice = [SELECT Id FROM Invoice__c LIMIT 1];
        AWSInvoicePayment_Ctl controller = new AWSInvoicePayment_Ctl();
        
        // Set required variables
        controller.merchantReference = 'TestRef123';
        controller.requestPayload = '{"sample": "payload"}';
        
        // Call method
        controller.updateInvoicePaymentStatus();

        // Fetch updated record
        Invoice__c updatedInvoice = [SELECT Invoice_Merchant_Reference__c, Payfort_Payload__c, isInvoicePayment__c 
                                     FROM Invoice__c WHERE Id = :testInvoice.Id];
        Test.stopTest();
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