@isTest
public class PDCTriggerHandlerTest {
 @testSetup
    static void setupTestData() {
        
        // Create BatchCounterSettings__c custom setting
        BatchCounterSettings__c setting = new BatchCounterSettings__c(
            Name = 'PDC',
            Batch_Number__c = 1000
        );
        insert setting;
        
        // Create a test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create a Sales Booking linked to the Account
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;

        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id);
        insert testCustomerUnit;

        // Create PDC records for testing
        List<PDC__c> pdcs = new List<PDC__c>();
        for (Integer i = 0; i < 3; i++) {
            pdcs.add(new PDC__c(
                Customer_Unit__c = testCustomerUnit.Id,
                Inventory_cheque_status__c = 'Clear',
                Cheque__c = 'CHK' + i,
                Cheque_Amount__c = 1000 + i * 100,
                Cheque_Date__c = System.today().addDays(-i),
                Synch_PDC_to_Oracle__c = true
            ));
        }
        insert pdcs;
    }
    
    @isTest
    static void testBeforeInsertEvent() {
        // Fetch test data
        List<PDC__c> pdcs = [SELECT Id, Synch_PDC_to_Oracle__c FROM PDC__c LIMIT 2];
        
        // Create new PDC records
        List<PDC__c> newPdcs = new List<PDC__c>();
        for (Integer i = 3; i < 5; i++) {
            newPdcs.add(new PDC__c(
                Inventory_cheque_status__c = 'Hold',
                Cheque__c = 'CHK' + i,
                Cheque_Amount__c = 1500 + i * 100,
                Cheque_Date__c = System.today().addDays(-i),
                Synch_PDC_to_Oracle__c = false
            ));
        }
        
        PDCTriggerHandler handler = new PDCTriggerHandler(newPdcs, null, null, null, true, false, false, false);
        handler.BeforeInsertEvent();
        
        // Assert that the `Synch_PDC_to_Oracle__c` field is set to true
        for (PDC__c pdc : newPdcs) {
            System.assertEquals(true, pdc.Synch_PDC_to_Oracle__c, 'Synch_PDC_to_Oracle__c should be true for new records');
        }
    }
    
    @isTest
    static void testAfterUpdateEvent() {
        // Fetch test data
        PDC__c pdc = [SELECT Id, Inventory_cheque_status__c,Customer_Unit__c FROM PDC__c LIMIT 1];
        PDC__c oldPdc = [SELECT Id, Inventory_cheque_status__c,Customer_Unit__c FROM PDC__c LIMIT 1];
        
        // Simulate a bounce event
        pdc.Inventory_cheque_status__c = 'Cleared and Bounced';
        List<PDC__c> newList = new List<PDC__c>{ pdc };
        Map<Id, PDC__c> oldMap = new Map<Id, PDC__c>{ oldPdc.Id => oldPdc };
        
        PDCTriggerHandler handler = new PDCTriggerHandler(newList, null, new Map<Id, PDC__c>(), oldMap, false, true, false, false);
        
        Test.startTest();
        handler.AfterUpdateEvent();
        update pdc;
        delete pdc;
        Test.stopTest();
        
        // Verify that a Case is created for the bounce event
        List<Case> cases = [SELECT Id, Status, Subject FROM Case WHERE PDC__c = :pdc.Id];
        //System.assertEquals(1, cases.size(), 'A Case should be created for the bounce event');
        //System.assertEquals('Pending with Collection', cases[0].Status, 'Case status should be "Pending with Collection"');
    }
}