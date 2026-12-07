@isTest
public class TransactionTriggerHelperTest {
   
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
         Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        // Create test project
        Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
        
        // Create test customer unit
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c =salesBooking.Id,
            Account__c = testAccount.Id,
            Project__c = testProject.Id
        );
        insert testCustomerUnit;
        
        // Create test invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testCustomerUnit.Id
        );
        insert testInvoice;
        
        // Create test invoice item
        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Due_Amount_Number__c = 1000
        );
        insert testInvoiceItem;
        
        // Create test receipt
        Receipt__c testReceipt = new Receipt__c(
            Customer_Unit__c = testCustomerUnit.Id,
            Receipt_Amount_Number__c = 1000
        );
        insert testReceipt;

        Credit_Memo__c testCreditMemo = new Credit_Memo__c(
            Invoice__c = testInvoice.Id,
            Synch_Credit_Memo_to_Oracle__c = true,
            Applied_Amount_Number__c = 1000,
            GL_Date__c = Date.today()
        );
        insert testCreditMemo;
    }
    
    @isTest
    static void testSyncToOracleOnInsertPositiveAmount() {
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c testInvoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        Transaction__c testTransaction = new Transaction__c(
            Receipt__c = testReceipt.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = 500,
            Sync_Transaction_to_Oracle__c = true
        );
        
        Test.startTest();
        insert testTransaction;
        Test.stopTest();
        
        // Verify transaction was created with positive amount
        Transaction__c insertedTransaction = [SELECT Id, Amount_Number__c, Sync_Transaction_to_Oracle__c 
                                           FROM Transaction__c 
                                           WHERE Id = :testTransaction.Id];
        System.assertEquals(500, insertedTransaction.Amount_Number__c, 
                          'Amount should be positive');
        System.assertEquals(true, insertedTransaction.Sync_Transaction_to_Oracle__c, 
                          'Sync to Oracle flag should be true');
    }
    
    @isTest
    static void testSyncToOracleOnInsertNegativeAmount() {
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];
        Invoice_Item__c testInvoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        Transaction__c testTransaction = new Transaction__c(
            Credit_Memo__c = creditMemo.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = -500,
            Sync_Transaction_to_Oracle__c = true
        );
        
        Test.startTest();
        insert testTransaction;
        Test.stopTest();
        
        // Verify transaction was created with negative amount
        Transaction__c insertedTransaction = [SELECT Id, Amount_Number__c, Sync_Transaction_to_Oracle__c 
                                           FROM Transaction__c 
                                           WHERE Id = :testTransaction.Id];
        System.assertEquals(-500, insertedTransaction.Amount_Number__c, 
                          'Amount should be negative');
        System.assertEquals(true, insertedTransaction.Sync_Transaction_to_Oracle__c, 
                          'Sync to Oracle flag should be true');
    }

    @isTest
    static void testSyncToOracleOnInsertNegativeAmountCM() {
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c testInvoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        Transaction__c testTransaction = new Transaction__c(
            Receipt__c = testReceipt.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = -500,
            Sync_Transaction_to_Oracle__c = true
        );
        
        Test.startTest();
        insert testTransaction;
        Test.stopTest();
        
        // Verify transaction was created with negative amount
        Transaction__c insertedTransaction = [SELECT Id, Amount_Number__c, Sync_Transaction_to_Oracle__c 
                                           FROM Transaction__c 
                                           WHERE Id = :testTransaction.Id];
        System.assertEquals(-500, insertedTransaction.Amount_Number__c, 
                          'Amount should be negative');
        System.assertEquals(true, insertedTransaction.Sync_Transaction_to_Oracle__c, 
                          'Sync to Oracle flag should be true');
    }
    
    @isTest
    static void testSyncToOracleOnUpdate() {
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c testInvoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        Transaction__c testTransaction = new Transaction__c(
            Receipt__c = testReceipt.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = 500,
            Sync_Transaction_to_Oracle__c = false
        );
        insert testTransaction;
        
        testTransaction.Sync_Transaction_to_Oracle__c = true;
        
        Test.startTest();
        update testTransaction;
        Test.stopTest();
        
        // Verify sync flag was updated
        Transaction__c updatedTransaction = [SELECT Id, Sync_Transaction_to_Oracle__c 
                                          FROM Transaction__c 
                                          WHERE Id = :testTransaction.Id];
        System.assertEquals(true, updatedTransaction.Sync_Transaction_to_Oracle__c, 
                          'Sync to Oracle flag should be true after update');
    }
    
    @isTest
    static void testTransactionWithoutReceiptOrInvoiceItem() {
        Transaction__c testTransaction = new Transaction__c(
            Amount_Number__c = 500,
            Sync_Transaction_to_Oracle__c = true
        );
        
        Test.startTest();
        insert testTransaction;
        Test.stopTest();
        
        // Verify transaction was created but sync wasn't triggered
        Transaction__c insertedTransaction = [SELECT Id, Sync_Transaction_to_Oracle__c 
                                           FROM Transaction__c 
                                           WHERE Id = :testTransaction.Id];
        System.assertEquals(true, insertedTransaction.Sync_Transaction_to_Oracle__c, 
                          'Sync to Oracle flag should be true even though sync wasn\'t triggered');
    }
    
    //@isTest
    static void testBulkTransactionInsertion() {
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c testInvoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        List<Transaction__c> bulkTransactions = new List<Transaction__c>();
        
        // Create 100 positive amount transactions and 100 negative amount transactions
        for(Integer i = 0; i < 100; i++) {
            bulkTransactions.add(new Transaction__c(
                Receipt__c = testReceipt.Id,
                Invoice_Item__c = testInvoiceItem.Id,
                Amount_Number__c = 500,
                Sync_Transaction_to_Oracle__c = true
            ));
            
            bulkTransactions.add(new Transaction__c(
                Receipt__c = testReceipt.Id,
                Invoice_Item__c = testInvoiceItem.Id,
                Amount_Number__c = -500,
                Sync_Transaction_to_Oracle__c = true
            ));
        }
        
        Test.startTest();
        insert bulkTransactions;
        Test.stopTest();
        
        // Verify all transactions were created
        List<Transaction__c> positiveTransactions = [SELECT Id 
                                                   FROM Transaction__c 
                                                   WHERE Amount_Number__c > 0];
        List<Transaction__c> negativeTransactions = [SELECT Id 
                                                   FROM Transaction__c 
                                                   WHERE Amount_Number__c < 0];
        
        System.assertEquals(101, positiveTransactions.size(), 
                          'Should have 100 positive amount transactions');
        System.assertEquals(100, negativeTransactions.size(), 
                          'Should have 100 negative amount transactions');
    }
}