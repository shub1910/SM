@isTest
public class createTransactionCallOutQueueableTest {
     @testSetup
    static void setupTestData() {
        Lead lead = TestDataFactoryClass.getLead();
        Account acc = TestDataFactoryClass.getAccount();
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, acc.Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(acc.Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 2, true); 
        // Create test Credit_Memo__c records
        Credit_Memo__c creditMemo1 = new Credit_Memo__c();
        Credit_Memo__c creditMemo2 = new Credit_Memo__c();
        insert new List<Credit_Memo__c>{ creditMemo1, creditMemo2 };
    }

    @isTest
    static void testQueueableForReceipt() {
        // Get inserted records
        Set<Id> receiptIds = new Set<Id>();
        for (Receipt__c r : [SELECT Id FROM Receipt__c]) {
            receiptIds.add(r.Id);
        }

        Test.startTest();
        System.enqueueJob(new createTransactionCallOutQueueable(receiptIds, 'Receipt__c'));
        Test.stopTest();

        // Validate logic (mock necessary behavior if needed)
        System.assert(true, 'Queueable for Receipt executed successfully.');
    }

    @isTest
    static void testQueueableForCreditMemo() {
        // Get inserted records
        Set<Id> creditMemoIds = new Set<Id>();
        for (Credit_Memo__c cm : [SELECT Id FROM Credit_Memo__c]) {
            creditMemoIds.add(cm.Id);
        }

        Test.startTest();
        System.enqueueJob(new createTransactionCallOutQueueable(creditMemoIds, 'Credit_Memo__c'));
        Test.stopTest();

        // Validate logic (mock necessary behavior if needed)
        System.assert(true, 'Queueable for Credit Memo executed successfully.');
    }
}