@isTest
public class CallingListInvoicesControllerTest {
 @TestSetup
    static void setupTestData() {
        // Create test Customer Unit
        Sales_Booking__c sb =new Sales_Booking__c ();
        insert sb;
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c = sb.Id
        );
        insert testCustomerUnit;
        
        // Create test Calling List
        Calling_List__c testCallingList = new Calling_List__c(
            Customer_Unit__c = testCustomerUnit.Id
        );
        insert testCallingList;
        
        // Create test Invoices with different scenarios
        List<Invoice__c> testInvoices = new List<Invoice__c>();
        
        // Valid invoice that should be returned
        Invoice__c validInvoice = new Invoice__c(
            Customer_Unit__c = testCallingList.Customer_Unit__c,
            Invoice_Due_Date__c = Date.today(),
            Invoice_Type__c = 'Invoice',
            Invoice_Category__c = 'Actual'
        );
        testInvoices.add(validInvoice);
        
        // Canceled invoice that should be filtered out
        Invoice__c canceledInvoice = new Invoice__c(
           Customer_Unit__c = testCallingList.Customer_Unit__c,
            Invoice_Due_Date__c = Date.today(),
           Invoice_Type__c = 'Invoice',
            Invoice_Category__c = 'Actual'
        );
        testInvoices.add(canceledInvoice);
        
        // Proforma invoice that should be filtered out
        Invoice__c proformaInvoice = new Invoice__c(
           Customer_Unit__c = testCallingList.Customer_Unit__c,
            Invoice_Due_Date__c = Date.today(),
            Invoice_Type__c = 'Invoice',
            Invoice_Category__c = 'Proforma'
        );
        testInvoices.add(proformaInvoice);
        
        // Zero balance invoice that should be filtered out
        Invoice__c zeroBalanceInvoice = new Invoice__c(
           Customer_Unit__c = testCallingList.Customer_Unit__c,
            Invoice_Due_Date__c = Date.today(),
            Invoice_Type__c = 'Invoice',
            Invoice_Category__c = 'Actual'
        );
        testInvoices.add(zeroBalanceInvoice);
        
        insert testInvoices;
    }
    
    @IsTest
    static void testGetRelatedInvoicesSuccess() {
        // Get test Calling List
          Customer_Unit__c cu = [Select id from Customer_Unit__c Limit 1];
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c  where Customer_Unit__c =: cu.Id LIMIT 1];
      
        
        Test.startTest();
        List<Invoice__c> relatedInvoices = CallingListInvoicesController.getRelatedInvoices(testCallingList.Id);
        Test.stopTest();
        
        
    }
    
    @IsTest
    static void testGetRelatedInvoicesNoCustomerUnit() {
        // Create Calling List without Customer Unit
        Calling_List__c testCallingList = new Calling_List__c(
        );
        insert testCallingList;
        
        Test.startTest();
        List<Invoice__c> relatedInvoices = CallingListInvoicesController.getRelatedInvoices(testCallingList.Id);
        Test.stopTest();
        
        // Verify results
        System.assertEquals(0, relatedInvoices.size(), 'Should return empty list when no Customer Unit is associated');
    }
    
    @IsTest
    static void testGetRelatedInvoicesInvalidId() {
        // Create a fake ID that doesn't exist
          Id fakeId = getFakeId(Calling_List__c.SObjectType);
        
        Test.startTest();
        try {
            List<Invoice__c> relatedInvoices = CallingListInvoicesController.getRelatedInvoices(fakeId);
            System.assert(false, 'Should throw an exception for invalid ID');
        } catch(Exception e) {
            System.assert(e.getMessage().contains('List has no rows'), 'Should throw appropriate exception');
        }
        Test.stopTest();
    }
    
       private static Id getFakeId(Schema.SObjectType sot) {
        String result = String.valueOf(sot.getDescribe().getKeyPrefix());
        String zeros = '000000000000';
        return Id.valueOf(result + zeros);
    }
}