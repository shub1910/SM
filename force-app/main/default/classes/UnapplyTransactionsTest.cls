@isTest
public class UnapplyTransactionsTest {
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
        Receipt__c rc = new Receipt__c(Exchange_Rate__c = 1,Receipt_Amount_Number__c = 55000, Applied_Amount_Number__c = 3000,Fund_Transfer_Amount__c=3000,Refund_Amount__c=2000); insert rc;

        // Credit Memo
        Credit_Memo__c cm = new Credit_Memo__c(Exchange_Rate__c = 1,Credit_Amount_Number__c = 55000, Applied_Amount_Number__c = 2000,Fund_Transfer_Amount__c=2000,Refund_Amount__c=4000); insert cm;

        // Debit Memo
        Debit_Memo__c dm = new Debit_Memo__c(Exchange_Rate__c = 1,Debit_Amount_Number__c  = 15000, Applied_Amount_Number__c = 1500, GL_Date__c = System.today()); insert dm;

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
            new Transaction__c(Receipt__c = rc.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false),
            new Transaction__c(Receipt__c = rc.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false),
                
            new Transaction__c( Credit_Memo__c = cm.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false,Type__c = 'Fund Transfer'),
            new Transaction__c( Credit_Memo__c = cm.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Credit_Memo__c = cm.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false),
            new Transaction__c( Credit_Memo__c = cm.Id,Debit_Memo__c = dm.Id, Amount_Number__c = 100, isUnapplied__c = false, Type__c = 'Fund Transfer'),
            new Transaction__c( Credit_Memo__c = cm.Id, Debit_Memo__c = dm.Id,Amount_Number__c = 30, isUnapplied__c = false,Type__c = 'Refund'),
            new Transaction__c(Credit_Memo__c = cm.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false),
            new Transaction__c(Credit_Memo__c = cm.Id,Invoice_Item__c = invItem.Id, Amount_Number__c = 30, isUnapplied__c = false)
        };
        insert txs;
    }



    @isTest
    static void testUnapplyCMTransactionsCoreLogic() {
        
        Test.startTest();
        List<Credit_Memo__c> cmLst = [select id from Credit_Memo__c limit 1];
        UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForCMs(cmLst));   
        Test.stopTest();
    } 
    
    @isTest
    static void testUnapplyReceiptTransactionsCoreLogic() {
        
        Test.startTest();
        List<Receipt__c> cmLst = [select id from Receipt__c limit 1];
        UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForReceipts(cmLst));   
        Test.stopTest();
    }
    
    
    @isTest
    static void testUnapplyInvoiceTransactionsCoreLogic() {
        
        Test.startTest();
        List<Invoice__c> cmLst = [select id from Invoice__c limit 1];
        UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForInvoices(cmLst));   
        Test.stopTest();
    }  
    @isTest
    static void testUnapplyDMTransactionsCoreLogic() {
        
        Test.startTest();
        List<Debit_Memo__c> cmLst = [select id from Debit_Memo__c limit 1];
        UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForDMs(cmLst));   
        Test.stopTest();
    }
  
    static void testUnapplyReceiptTransactionsEdgeCases() {
        // Null input
        Transaction__c tx = new Transaction__c(Amount_Number__c = 50, isUnapplied__c = false);
        insert tx;
        Test.startTest();
        UnapplyTransactions.unapplyReceiptTransactions(null);
        UnapplyTransactions.unapplyReceiptTransactions(new List<Transaction__c>());
        UnapplyTransactions.unapplyReceiptTransactions(new List<Transaction__c>{tx});
        Test.stopTest();
    }
    
    
}