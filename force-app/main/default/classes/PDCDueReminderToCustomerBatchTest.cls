@istest
public class PDCDueReminderToCustomerBatchTest {
    
    @testSetup
    static void setupTestData() {
        // Create BatchCounterSettings__c custom setting
       /* BatchCounterSettings__c setting = new BatchCounterSettings__c(
            Name = 'PDC',
            Batch_Number__c = 1000
        );
        insert setting;*/
        // Create a test Account
        Account testAccount = new Account(Name = 'Test Account',
                                          Email_Address__c = 'test@test.com');
        insert testAccount;
        
        // Create a Sales Booking linked to the Account
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id, Account__c = testAccount.id);
        insert testCustomerUnit;
        
        // Create PDC records for testing
        List<PDC__c> pdcs = new List<PDC__c>();
        for (Integer i = 0; i < 3; i++) {
            pdcs.add(new PDC__c(
                Customer_Unit__c = testCustomerUnit.Id,
                Inventory_cheque_status__c = 'Deposited',
                Cheque__c = 'CHK' + i,
                Cheque_Amount__c = 1000 + i * 100,
                Cheque_Date__c = System.today().addDays(+1),
                Synch_PDC_to_Oracle__c = false
            ));
        }
        insert pdcs;
    }
    @isTest
    static void testPDCDueReminderToCustomerBatch() {
        Test.startTest();
        Database.executeBatch(new PDCDueReminderToCustomerBatch(),10);
        Test.stopTest();
    }
}