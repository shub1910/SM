@isTest
public class RecalcualtionAR_Batch_test {
    
    @TestSetup
    static void setupAllData() {
        
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-500),
            PeriodEndDate__c = Date.today().addDays(9000)
        );
        insert gl;
        
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'USD'
        );
        insert project;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Project__c = project.Id
        );
        insert customerUnit;
        
        // Receipt with Applied Amount
        Receipt__c rc = new Receipt__c(Receipt_Amount_Number__c = 55000, Applied_Amount_Number__c = 3000,Fund_Transfer_Amount__c=3000,Refund_Amount__c=2000,Customer_Unit__c = customerUnit.Id); insert rc;
        Receipt__c rc1 = new Receipt__c(Receipt_Amount_Number__c = 55000, Applied_Amount_Number__c = 3000,Fund_Transfer_Amount__c=3000,Refund_Amount__c=2000,Customer_Unit__c = customerUnit.Id); insert rc1;

        // Credit Memo
        Credit_Memo__c cm = new Credit_Memo__c(Credit_Amount_Number__c = 55000, Applied_Amount_Number__c = 2000,Fund_Transfer_Amount__c=2000,Refund_Amount__c=4000,Customer_Unit__c = customerUnit.Id); insert cm;
        Credit_Memo__c cm1 = new Credit_Memo__c(Credit_Amount_Number__c = 55000, Applied_Amount_Number__c = 2000,Fund_Transfer_Amount__c=2000,Refund_Amount__c=4000,Customer_Unit__c = customerUnit.Id); insert cm1;

        // Debit Memo
        Debit_Memo__c dm = new Debit_Memo__c(Debit_Amount_Number__c  = 15000, Applied_Amount_Number__c = 1500, GL_Date__c = System.today(),Customer_Unit__c = customerUnit.Id); insert dm;

        // Set up invoices & invoice items
        Invoice__c inv = new Invoice__c(Sales_Booking__c = sb.Id, Customer_Unit__c = customerUnit.Id); insert inv;
        Invoice_Item__c invItem = new Invoice_Item__c(Invoice__c = inv.Id, Due_Amount_Number__c = 1500, Paid_Amount__c = 500); insert invItem;

        
        // Create transactions covering each branch
        List<Transaction__c> txs = new List<Transaction__c>{
            new Transaction__c( Receipt__c = rc.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false,Type__c = 'Fund Transfer'),
            new Transaction__c( Receipt__c = rc.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Receipt__c = rc.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false),
            new Transaction__c( Receipt__c = rc.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false,Type__c = 'Fund Transfer'),
            new Transaction__c( Receipt__c = rc.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Receipt__c = rc.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false)  };
        insert txs;
        
        List<Transaction__c> txs1 = new List<Transaction__c>{
            new Transaction__c( Receipt__c = rc1.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false,Type__c = 'Fund Transfer'),
            new Transaction__c( Receipt__c = rc1.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Receipt__c = rc1.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false)
            };
        insert txs1;
        
        List<Transaction__c> txs2 = new List<Transaction__c>{
            new Transaction__c( Credit_Memo__c = cm.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false,Type__c = 'Fund Transfer'),
            new Transaction__c( Credit_Memo__c = cm.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Credit_Memo__c = cm.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false),
            new Transaction__c( Credit_Memo__c = cm.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false,Type__c = 'Fund Transfer'),
            new Transaction__c( Credit_Memo__c = cm.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Credit_Memo__c = cm.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false)};
        insert txs2;
        
        List<Transaction__c> txs3 = new List<Transaction__c>{
            new Transaction__c( Credit_Memo__c = cm1.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false, Type__c = 'Fund Transfer'),
            new Transaction__c( Credit_Memo__c = cm1.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Credit_Memo__c = cm1.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false)
        };
        insert txs3;
    }
    
    @isTest
    static void testUpdateReceipts() {
        Test.startTest();
        List<Customer_Unit__c> cmLst = [select id from Customer_Unit__c limit 2];
        RecalcualtionAR_Batch.updateReceipts(cmLst);   
        Test.stopTest();
        
    } 
    
    @isTest
    static void testUpdateInvoices() {
         Test.startTest();
        List<Customer_Unit__c> cmLst = [select id from Customer_Unit__c limit 2];
        RecalcualtionAR_Batch.updateInvoices(cmLst);   
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateCMs() {
         Test.startTest();
        List<Customer_Unit__c> cmLst = [select id from Customer_Unit__c limit 2];
        RecalcualtionAR_Batch.updateInvoices(cmLst);   
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateDMs() {
         Test.startTest();
        List<Customer_Unit__c> cmLst = [select id from Customer_Unit__c limit 2];
        RecalcualtionAR_Batch.updateInvoices(cmLst);   
        Test.stopTest();
    }
    
    
    @isTest
    static void testMethods() {
        List<Customer_Unit__c> cmLst = [select id from Customer_Unit__c limit 2];
        RecalcualtionAR_Batch batch = new RecalcualtionAR_Batch();
        batch.execute(null);
        batch.execute(null,cmLst);
        batch.start(null);
        
    }

}