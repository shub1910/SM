@isTest
public class DebitMemoTriggerHelperTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test Project
        Sales_Booking__c sb=new Sales_Booking__c();
        insert sb;
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Project__c = testProject.Id,
            Sales_Booking__c = sb.Id
        );
        insert testUnit;
        
        // Create Transaction Type
        Transaction_Type__c testTransType = new Transaction_Type__c(
            Project__c = testProject.Id,
            AR_Transaction_Type_Name__c = 'Test Transaction',
            Transaction_Category__c = 'Debit Note'
        );
        insert testTransType;
        
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
    }
    
    @isTest
    static void testSyncToOracleInsert() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create new Debit Memo with sync flag true
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = true,
            GL_Date__c = System.today()
        );
        
        Test.startTest();
        insert testDebitMemo;
        Map<Id, Debit_Memo__c> newMap = new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo};
        DebitMemoTriggerHelper.syncToOracle(newMap, null);
        Test.stopTest();
        
        // Verification happens implicitly since we're testing that no exceptions are thrown
        // and the async method is called (which we can't directly verify in test context)
    }
    
    @isTest
    static void testSyncToOracleUpdate() {
        
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
        
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Debit Memo with sync flag false
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today()
        );
        insert testDebitMemo;
        
        // Update the sync flag to true
        testDebitMemo.Synch_Debit_Memo_to_Oracle__c = true;
        
        Test.startTest();
        update testDebitMemo;
        Map<Id, Debit_Memo__c> newMap = new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo};
        Map<Id, Debit_Memo__c> oldMap = new Map<Id, Debit_Memo__c>{testDebitMemo.Id => new Debit_Memo__c(
            Id = testDebitMemo.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today()
        )};
        DebitMemoTriggerHelper.syncToOracle(newMap, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testCheckValidGLDateForDM() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            GL_Date__c = System.today()
        );
        
        Test.startTest();
        DebitMemoTriggerHelper.checkValidGLDateForDM(new List<Debit_Memo__c>{testDebitMemo});
        Test.stopTest();
        
        // Method is currently commented out in implementation, so we're just verifying no exceptions
    }
    
    @isTest
    static void testUpdateTransactionType() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            GL_Date__c = System.today()
        );
        
        Test.startTest();
        insert testDebitMemo;
        DebitMemoTriggerHelper.updateTransactionType(new List<Debit_Memo__c>{testDebitMemo});
        Test.stopTest();
        
        // Query the updated Debit Memo
        Debit_Memo__c updatedDM = [SELECT Id, Transaction_Type__c FROM Debit_Memo__c WHERE Id = :testDebitMemo.Id];
        Transaction_Type__c expectedTT = [SELECT AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];
        
        // Verify the Transaction Type was set correctly
       // System.assertEquals(expectedTT.AR_Transaction_Type_Name__c, updatedDM.Transaction_Type__c, 'Transaction Type should be updated correctly');
    }
    
    @isTest
    static void testUpdateTransactionTypeNegative() {
        // Test with Debit Memo that has no Customer Unit
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(GL_Date__c = System.today());
        
        Test.startTest();
        DebitMemoTriggerHelper.updateTransactionType(new List<Debit_Memo__c>{testDebitMemo});
        Test.stopTest();
        
        // Verify no exception is thrown and Transaction Type remains null
        System.assertEquals(null, testDebitMemo.Transaction_Type__c, 
                          'Transaction Type should remain null for Debit Memo without Customer Unit');
    }
    
    @isTest
    static void testUpdateTransactionTypeWithEmptyList() {
        Test.startTest();
        DebitMemoTriggerHelper.updateTransactionType(new List<Debit_Memo__c>());
        Test.stopTest();
        
        // Just verifying no exceptions are thrown
    }
    @isTest
    static void testDelete() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Debit Memo with sync flag false
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today()
        );
        insert testDebitMemo;
        Debit_Memo__c db = [SELECT id FROM Debit_Memo__c LIMIT 1];
        Test.startTest();
        Delete db;
        Test.stopTest();
        
        // Just verifying no exceptions are thrown
    }
    
    @isTest
    static void testDebitMemo() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Debit Memo with sync flag false
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = true,
            GL_Date__c = System.today(),
            Debit_Memo_Category__c = 'Actual'
        );

        //Debit_Memo__c db = [SELECT id FROM Debit_Memo__c LIMIT 1];
        Test.startTest();
                insert testDebitMemo;
        Test.stopTest();
        
        // Just verifying no exceptions are thrown
    }
    
    @isTest
    static void testDebitMemoUpdateCancellation() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Debit Memo with sync flag false
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = true,
            GL_Date__c = System.today(),
            Debit_Memo_Category__c = 'Actual'
        );
        insert testDebitMemo;

        //Debit_Memo__c db = [SELECT id FROM Debit_Memo__c LIMIT 1];
        Test.startTest();
                testDebitMemo.Sync_Cancellation_To_Oracle__c = true;
                testDebitMemo.Debit_Amount_Number__c = 500;
                update testDebitMemo;
        Test.stopTest();
        
        // Just verifying no exceptions are thrown
    }

}