@isTest
public class DebitMemoTriggerHandlerTest {
@TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Project__c = testProject.Id,
            Sales_Booking__c =sb.Id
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
    static void testBeforeInsertEvent() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            GL_Date__c = System.today()
        );
        
        Test.startTest();
        // Create handler instance
        DebitMemoTriggerHandler handler = new DebitMemoTriggerHandler(
            new List<Debit_Memo__c>{testDebitMemo},
            null,
            null,
            null,
            true,
            false,
            false,
            false
        );
        
        // Call beforeInsert
        handler.BeforeInsertEvent();
        Test.stopTest();
        
        // Verify the sync flag is set to true
        System.assertEquals(true, testDebitMemo.Synch_Debit_Memo_to_Oracle__c, 
                          'Sync flag should be set to true on before insert');
    }
    
    @isTest
    static void testBeforeUpdateEvent() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create and insert test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            GL_Date__c = System.today()
        );
        insert testDebitMemo;
        
        // Prepare for update
        testDebitMemo.Memo_Description__c = 'Updated Description';
        
        Test.startTest();
        // Create handler instance for update
        DebitMemoTriggerHandler handler = new DebitMemoTriggerHandler(
            new List<Debit_Memo__c>{testDebitMemo},
            new List<Debit_Memo__c>{testDebitMemo.clone()},
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo},
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo.clone()},
            false,
            true,
            false,
            false
        );
        
        // Call beforeUpdate
        handler.BeforeUpdateEvent();
        Test.stopTest();
        
        // Method only calls helper method, so we're verifying no exceptions
    }
    
    @isTest
    static void testAfterInsertEvent() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = true,
            GL_Date__c = System.today()
        );
        insert testDebitMemo;
        
        Test.startTest();
        // Create handler instance
        DebitMemoTriggerHandler handler = new DebitMemoTriggerHandler(
            new List<Debit_Memo__c>{testDebitMemo},
            null,
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo},
            null,
            true,
            false,
            false,
            false
        );
        
        // Call afterInsert
        handler.AfterInsertEvent();
        Test.stopTest();
        
        // Verification is implicit as we're testing that no exceptions are thrown
        // and the async method is called (which we can't directly verify in test context)
    }
    
    @isTest
    static void testAfterUpdateEvent() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create and insert test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today()
        );
        insert testDebitMemo;
        
        // Update the Debit Memo
        testDebitMemo.Synch_Debit_Memo_to_Oracle__c = true;
        update testDebitMemo;
        
        Test.startTest();
        // Create handler instance for update
        DebitMemoTriggerHandler handler = new DebitMemoTriggerHandler(
            new List<Debit_Memo__c>{testDebitMemo},
            new List<Debit_Memo__c>{testDebitMemo.clone()},
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo},
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo.clone()},
            false,
            true,
            false,
            false
        );
        
        // Call afterUpdate
        handler.AfterUpdateEvent();
        delete testDebitMemo;
        Test.stopTest();
    }
    
    @isTest
    static void testOtherEvents() {
        // Get test Customer Unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testUnit.Id,
            GL_Date__c = System.today()
        );
        insert testDebitMemo;
        
        Test.startTest();
        // Create handler instance
        DebitMemoTriggerHandler handler = new DebitMemoTriggerHandler(
            new List<Debit_Memo__c>{testDebitMemo},
            new List<Debit_Memo__c>{testDebitMemo},
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo},
            new Map<Id, Debit_Memo__c>{testDebitMemo.Id => testDebitMemo},
            false,
            false,
            true,
            false
        );
        
        // Test remaining events
        handler.BeforeDeleteEvent();
        handler.AfterDeleteEvent();
        handler.AfterUndeleteEvent();
        Test.stopTest();
        
        // These methods are empty, so we're just verifying no exceptions
    }
    
    @isTest
    static void testRecursionController() {
        // Test the static recursion controller
        System.assertEquals(false, DebitMemoTriggerHandler.recursionController, 
                          'Recursion controller should be false by default');
        
        DebitMemoTriggerHandler.recursionController = true;
        System.assertEquals(true, DebitMemoTriggerHandler.recursionController, 
                          'Recursion controller should be settable to true');
    }
}