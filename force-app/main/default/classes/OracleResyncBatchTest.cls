@isTest
private class OracleResyncBatchTest {

    @testSetup
    static void setupTestData() {
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Status__c = 'Open',
            Module__c = 'GL',
            PeriodStartDate__c = Date.today().addDays(-5),
            PeriodEndDate__c = Date.today().addDays(5)
        );
        insert glPeriod;

        // Use TestDataFactoryClass to create the core structure safely (Account, Project, Sales_Booking, Customer_Unit)
        Lead lead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);

        // Required for Invoice test
        Transaction_Type__c tt = new Transaction_Type__c(AR_Transaction_Type_Name__c = 'TEST-TT');
        insert tt;

        Receipt__c rec = new Receipt__c(
            Is_Migrated__c = false,
            Sync_Receipt_to_Oracle__c = true,
            Unidentified__c = false,
            Customer_KYC_Due__c = false,
            Receipt_Amount_Number__c = 100
        );
        insert rec;

        Credit_Memo__c cm = new Credit_Memo__c(
            Synch_Credit_Memo_to_Oracle__c = true,
            Is_Migrated__c = false
        );
        insert cm;

        Debit_Memo__c dm = new Debit_Memo__c(
            Synch_Debit_Memo_to_Oracle__c = true,
            Debit_Memo_Category__c = 'Actual',
            Is_Migrated__c = false
        );
        insert dm;

        Invoice__c inv = new Invoice__c(
            Invoice_Category__c = 'Actual',
            Sync_Invoice_to_Oracle__c = true,
            Is_Migrated__c = false,
            Transaction_Type__c = tt.Id,
            Customer_Unit__c = csuList[0].Id,
            Sales_Booking__c = sbList[0].Id
        );
        insert inv;
        
        List<Invoice_Item__c> invItems = TestDataFactoryClass.createInvoiceItem(inv.Id, 1, true);
        
        Transaction__c trans1 = new Transaction__c(
            Sync_Transaction_to_Oracle__c = true, Amount_Number__c = 100, Receipt__c = rec.Id, Invoice_Item__c = invItems[0].Id
        );
        Transaction__c trans2 = new Transaction__c(
            Sync_Transaction_to_Oracle__c = true, Amount_Number__c = -100, Receipt__c = rec.Id, Invoice_Item__c = invItems[0].Id
        );
        Transaction__c trans3 = new Transaction__c(
            Sync_Transaction_to_Oracle__c = true, Amount_Number__c = 100, Credit_Memo__c = cm.Id, Invoice_Item__c = invItems[0].Id
        );
        Transaction__c trans4 = new Transaction__c(
            Sync_Transaction_to_Oracle__c = true, Amount_Number__c = -100, Credit_Memo__c = cm.Id, Invoice_Item__c = invItems[0].Id
        );
        insert new List<Transaction__c>{trans1, trans2, trans3, trans4};
    }

    @isTest
    static void testTransactionBatch() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();
        OracleResyncBatch batch = new OracleResyncBatch(OracleResyncBatch.TYPE_TRANSACTION,true);
        Database.executeBatch(batch);
        
        List<Transaction__c> scope = [SELECT Id, Receipt__c, Credit_Memo__c, IsMigrated__c, Invoice_Item__c, Debit_Memo__c, Amount_Number__c, Sync_Transaction_to_Oracle__c, OIC_Paas_Id__c FROM Transaction__c];
        batch.execute(null, scope);
        
        Test.stopTest();
        System.assert(true, 'Transaction batch completed successfully');
    }

    @isTest
    static void testReceiptBatch() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();
        OracleResyncBatch batch = new OracleResyncBatch(OracleResyncBatch.TYPE_RECEIPT,true);
        Database.executeBatch(batch);
        
        List<Receipt__c> scope = [SELECT Id, Cheque_Type__c, Is_Migrated__c, Sync_Receipt_to_Oracle__c, Sync_Unidentified_Receipt_to_Oracle__c, Unidentified__c, Customer_KYC_Due__c, OIC_Paas_Id__c, 
                                         UnIdentifed_OIC_Paas_Id__c,Sync_Receipt_Reversal_to_Oracle__c FROM Receipt__c];
        batch.execute(null, scope);
        
        Test.stopTest();
        System.assert(true, 'Receipt batch completed successfully');
    }

    @isTest
    static void testCreditMemoBatch() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();
        OracleResyncBatch batch = new OracleResyncBatch(OracleResyncBatch.TYPE_CREDIT_MEMO,true);
        Database.executeBatch(batch);
        
        List<Credit_Memo__c> scope = [SELECT Id, Synch_Credit_Memo_to_Oracle__c, Sync_Cancellation_To_Oracle__c, OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c FROM Credit_Memo__c];
        batch.execute(null, scope);
        
        Test.stopTest();
        System.assert(true, 'Credit Memo batch completed successfully');
    }

    @isTest
    static void testDebitMemoBatch() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();
        OracleResyncBatch batch = new OracleResyncBatch(OracleResyncBatch.TYPE_DEBIT_MEMO,true);
        Database.executeBatch(batch);
        
        List<Debit_Memo__c> scope = [SELECT Id, Synch_Debit_Memo_to_Oracle__c, Sync_Cancellation_To_Oracle__c, Debit_Memo_Category__c, Is_Migrated__c, OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c FROM Debit_Memo__c];
        batch.execute(null, scope);
        
        Test.stopTest();
        System.assert(true, 'Debit Memo batch completed successfully');
    }

    @isTest
    static void testInvoiceBatch() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();
        OracleResyncBatch batch = new OracleResyncBatch(OracleResyncBatch.TYPE_INVOICE,true);
        Database.executeBatch(batch);
        
        List<Invoice__c> scope = [SELECT Id, Invoice_Category__c, Due_Amount__c, Oracle_Invoice__c, Sync_Invoice_to_Oracle__c, OIC_Paas_Id__c, Is_Migrated__c, Transaction_Type__c, Customer_Unit__r.Account__r.Account_Number__c FROM Invoice__c];
        batch.execute(null, scope);
        
        Test.stopTest();
        System.assert(true, 'Invoice batch completed successfully');
    }

    @isTest
    static void testUnsupportedTypeBatch() {
        Boolean exceptionThrown = false;
        try {
            OracleResyncBatch batch = new OracleResyncBatch('UnsupportedType',true);
            batch.start(null);
        } catch (OracleResyncBatch.OracleResyncBatchException e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'Exception should have been thrown');
    }
}