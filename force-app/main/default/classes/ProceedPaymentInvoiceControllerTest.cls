@isTest
public class ProceedPaymentInvoiceControllerTest {
	@isTest
    static void testSendEmail() {
        Lead lead = TestDataFactoryClass.getLead();
        // Create test Account
       	List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        // Create test Customer Unit
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Account__c = accList[0].Id, Sales_Booking__c = sbList[0].Id);
        insert testCustomerUnit;
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(Customer_Unit__c = testCustomerUnit.Id);
        insert testInvoice;
        
        // Create test Invoice Item
        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(Invoice__c = testInvoice.Id, Due_Amount_Number__c = 100);
        insert testInvoiceItem;
        
        Test.startTest();
        ProceedPaymentInvoiceController.sendEmail(testInvoice.Id, '150');
        Test.stopTest();
        
        // Verify the updated Due Amount
        testInvoiceItem = [SELECT Due_Amount_Number__c FROM Invoice_Item__c WHERE Id = :testInvoiceItem.Id];
        System.assertEquals(150, testInvoiceItem.Due_Amount_Number__c, 'Due amount should be updated to 150');
    }
}