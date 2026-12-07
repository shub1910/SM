@IsTest
public class ReceiptAutoApplyButtonControllerTest {
    @TestSetup
    static void setupTestData() {
      
        Account account = new Account(
            Name = 'Test Account',
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' LIMIT 1].Id
        );
        insert account;
        Project__c project = new Project__c();
        insert project;
        // Create a Sales_Booking__c record for relationship testing
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Account__c = account.Id,
            Project__c = project.id 
        );
        insert salesBooking;
        Customer_Unit__c customerunit = new Customer_Unit__c(Sales_Booking__c = salesBooking.Id,Unapplied_Credit_Memo_Amount__c = 100);
        insert customerunit;

        // Create Invoice__c records for testing
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(
                Sales_Booking__c = salesBooking.Id,
                Customer_Unit__c = customerunit.id
            ),
            new Invoice__c(
                Sales_Booking__c = salesBooking.Id,
                Customer_Unit__c = customerunit.id
            )
        };
        insert invoices;
    }

    @isTest
    static void testAutoApplyReceiptsOverCustomerUnit() {
        Test.startTest();
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        ReceiptAutoApplyButtonController.autoApplyReceiptsOverCustomerUnit(custUnit.Id);
        ReceiptAutoApplyButtonController.autoApplyReceiptsOverCustomerUnit('123');
        Test.stopTest();
    }
    
    @isTest
    static void testAutoApplyScheduler()
    {
         Test.startTest();
        String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleReceiptIntoInvoices());
        Test.stopTest();
    }
}