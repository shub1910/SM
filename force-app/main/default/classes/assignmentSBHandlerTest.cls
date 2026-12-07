@isTest
public class assignmentSBHandlerTest {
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
        // Set up invoices & invoice items
        Invoice__c inv = new Invoice__c(Sales_Booking__c = sb.Id, Customer_Unit__c = customerUnit.Id); insert inv;
        Invoice_Item__c invItem = new Invoice_Item__c(Invoice__c = inv.Id, Due_Amount_Number__c = 1500, Paid_Amount__c = 500); insert invItem;

        // Receipt with Applied Amount
        Receipt__c rc = new Receipt__c(Receipt_Amount_Number__c = 5000, Applied_Amount_Number__c = 3000); insert rc;

        // Credit Memo
        //Credit_Memo__c cm = new Credit_Memo__c(Credit_Amount_Number__c = 5000, Applied_Amount_Number__c = 2000); insert cm;

        // Debit Memo
        Debit_Memo__c dm = new Debit_Memo__c(Debit_Amount_Number__c  = 15000, Applied_Amount_Number__c = 1500, GL_Date__c = System.today()); insert dm;

        // Create transactions covering each branch
        List<Transaction__c> txs = new List<Transaction__c>{
            new Transaction__c(Invoice_Item__c = invItem.Id, Receipt__c = rc.Id, Amount_Number__c = 100, isUnapplied__c = false),
            new Transaction__c(Invoice_Item__c = invItem.Id, Debit_Memo__c = dm.Id, Amount_Number__c = 30, isUnapplied__c = false)
        };
        insert txs;
    }

    // @isTest
    // static void testUnapplyReceiptTransactionsCoreLogic() {
    //     // Fetch existing transactions
    //     List<Transaction__c> originalTxs = [SELECT Id, Name, Amount_Number__c, Invoice_Item__c, Receipt__c, Advance__c, 
    //                                         Credit_Memo__c, Debit_Memo__c, Applied_Transaction__c, isUnapplied__c,
    //                                         GL_Date__c, Synch_UnApply_Transaction_to_Oracle__c,
    //                                         Invoice_Item__r.Invoice__c, Invoice_Item__r.Name, Invoice_Item__r.Invoice__r.Name,
                                            
    //                                         Credit_Memo__r.Applied_Amount_Number__c, Debit_Memo__r.Applied_Amount_Number__c,
    //                                         Receipt__r.Applied_Amount_Number__c, Invoice_Item__r.Paid_Amount__c
    //                                            FROM Transaction__c WHERE isUnapplied__c = false];
    //     List<Invoice__c> invoices = [SELECT Id, Oracle_Invoice__c, Cancelled__c, Sync_Invoice_for_cancellation__c FROM Invoice__c];

    //     // Call method
    //     Test.startTest();
    //     assignmentSBHandler.unapplyReceiptTransactions(originalTxs, invoices);
    //     Test.stopTest();
    // }

    // @isTest
    // static void testUnapplyReceiptTransactionsEdgeCases() {
    //     // Null input
    //     Transaction__c tx = new Transaction__c(Amount_Number__c = 50, isUnapplied__c = false);
    //     insert tx;
    //     List<Invoice__c> invoices = [SELECT Id, Oracle_Invoice__c, Cancelled__c, Sync_Invoice_for_cancellation__c FROM Invoice__c];
    //     Test.startTest();
    //     assignmentSBHandler.unapplyReceiptTransactions(null,null);
    //     assignmentSBHandler.unapplyReceiptTransactions(new List<Transaction__c>(), invoices);
    //     assignmentSBHandler.unapplyReceiptTransactions(new List<Transaction__c>{tx}, invoices);
    //     Test.stopTest();
    // }
    @isTest
    static void testCreateResaleFTFullFlow() {
        // Create RecordType for 'Assignment' and 'Fund Transfer'
        RecordType assignmentRT = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = 'Assignment' LIMIT 1];
        RecordType fundTransferRT = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = 'Fund_Transfer' LIMIT 1];
    
        // Create account
        Account acct = new Account(Name = 'Test Account');
        insert acct;
    
        // Create sales booking
        Sales_Booking__c sb = new Sales_Booking__c(Head_Of_Sales__c = userInfo.getUserId());
        insert sb;
    
        // Create new sales booking
        Sales_Booking__c newSB = new Sales_Booking__c(Head_Of_Sales__c = userInfo.getUserId());
        insert newSB;
    
        // Create customer units
        Project__c project = new Project__c(Name = 'Test Project', Project_Currency__c = 'AED');
        insert project;
    
        Customer_Unit__c existingUnit = new Customer_Unit__c(Name = 'Existing Unit', Sales_Booking__c = sb.Id, Account__c = acct.Id, Project__c = project.Id);
        Customer_Unit__c newUnit = new Customer_Unit__c(Name = 'New Unit', Sales_Booking__c = newSB.Id, Account__c = acct.Id, Project__c = project.Id);
        insert new List<Customer_Unit__c>{ existingUnit, newUnit };
    
        // Create invoice
        Invoice__c invoice = new Invoice__c(Sales_Booking__c = sb.Id, Customer_Unit__c = existingUnit.Id);
        insert invoice;
    
        // Create invoice item
        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Item_Type__c = 'Installment', // Must match label list
            Paid_Amount__c = 500
        );
        insert item;
    
        // Create Receipt
        Receipt__c rc = new Receipt__c(
            Receipt_Amount_Number__c = 5000,
            Applied_Amount_Number__c = 500,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = existingUnit.Id
        );
        insert rc;
        // Create Transaction
        Transaction__c tx = new Transaction__c(
            Invoice_Item__c = item.Id,
            Receipt__c = rc.Id,
            Amount_Number__c = 500,
            isUnapplied__c = false
        );
        insert tx;
    
        // Create assignment case (Closed)
        Case parentCase = new Case(
            RecordTypeId = assignmentRT.Id,
            Status = 'Closed',
            Sales_Booking__c = sb.Id,
            New_Sales_Booking__c = newSB.Id,
            New_Customer_Unit__c = newUnit.Id,
            Existing_Customer_Unit__c = existingUnit.Id
        );
        insert parentCase;
        Test.startTest();
        assignmentSBHandler.createResaleFT(new List<Id>{ newSB.Id });
        Test.stopTest();
    }
}