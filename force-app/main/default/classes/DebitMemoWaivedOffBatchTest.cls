@isTest
public class DebitMemoWaivedOffBatchTest {
    @TestSetup 
    public static void setupData() {
        GL_Period_Master__c gpm = new GL_Period_Master__c(Status__c = 'Open', Module__c = 'GL', PeriodStartDate__c = Date.valueOf('2026-01-01'), PeriodEndDate__c = Date.valueOf('2026-12-12'));
        insert gpm;
        
        List<Project__c> projectsToInsert = new List<Project__c>();
        Project__c project1 = new Project__c(Name = 'Test Project Days', Grace_Period_Count__c = 5, Grace_Period_Frequency__c = 'Days', Grace_Period_Count_DP__c = 7, Grace_Period_Frequency_DP__c = 'Days', Recurrence_Cycle_Days__c = 2,Minimum_Balance__c = 500);
        Project__c project2 = new Project__c(Name = 'Test Project Months', Grace_Period_Count__c = 4, Grace_Period_Frequency__c = 'Months', Grace_Period_Count_DP__c = 7, Grace_Period_Frequency_DP__c = 'Days', Recurrence_Cycle_Days__c = 30,Minimum_Balance__c = 500);
        Project__c project3 = new Project__c(Name = 'Test Project DP Months', Grace_Period_Count__c = 4, Grace_Period_Frequency__c = 'Months', Grace_Period_Count_DP__c = 7, Grace_Period_Frequency_DP__c = 'Days', Recurrence_Cycle_Days__c = 4,Minimum_Balance__c = 500);
        projectsToInsert.add(project1);
        projectsToInsert.add(project2);
        projectsToInsert.add(project3);
        insert projectsToInsert;
        
        List<Sales_Booking__c> salesBookingsToInsert = new List<Sales_Booking__c>();
        Sales_Booking__c sb1 = new Sales_Booking__c(Project__c = project1.Id);
        Sales_Booking__c sb2 = new Sales_Booking__c(Project__c = project2.Id);
        Sales_Booking__c sb3 = new Sales_Booking__c(Project__c = project3.Id);
        salesBookingsToInsert.add(sb1);
        salesBookingsToInsert.add(sb2);
        salesBookingsToInsert.add(sb3);
        insert salesBookingsToInsert;
        
        List<Customer_Unit__c> customerUnitsToInsert = new List<Customer_Unit__c>();
        Customer_Unit__c cu1 = new Customer_Unit__c(Sales_Booking__c = sb1.Id);
        Customer_Unit__c cu2 = new Customer_Unit__c(Sales_Booking__c = sb2.Id);
        Customer_Unit__c cu3 = new Customer_Unit__c(Sales_Booking__c = sb3.Id);
        customerUnitsToInsert.add(cu1);
        customerUnitsToInsert.add(cu2);
        customerUnitsToInsert.add(cu3);
        insert customerUnitsToInsert;
        
        Transaction_Type__c tt = new Transaction_Type__c(Oracle_Transaction_Type_Name__c = 'Payment plan Invoices');
        insert tt;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Is_Active__c = TRUE);
        insert spp;
        
        Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c(Payment_Date__c = Date.today(), Selected_Payment_Plan__c = spp.Id);
        insert paymentTerm;
        
        List<Invoice__c> invoicesToInsert = new List<Invoice__c>();
        Invoice__c invoice1 = new Invoice__c(Sales_Booking__c = sb1.Id, Customer_Unit__c = cu1.Id, Invoice_Due_Date__c = Date.today().addDays(-10), Invoice_Category__c = 'Actual', GL_Date__c = Date.today(), Transaction_Type__c = tt.Id, Payment_Term__c = paymentTerm.Id);
        Invoice__c invoice2 = new Invoice__c(Sales_Booking__c = sb2.Id, Customer_Unit__c = cu2.Id, Invoice_Due_Date__c = Date.today().addMonths(-8).addDays(-3), Invoice_Category__c = 'Actual', GL_Date__c = Date.today(), Transaction_Type__c = tt.Id, Payment_Term__c = paymentTerm.Id, Is_Penalty_Created__c = TRUE);
        Invoice__c invoice3 = new Invoice__c(Sales_Booking__c = sb3.Id, Customer_Unit__c = cu3.Id, Invoice_Due_Date__c = Date.today().addMonths(-1), Invoice_Category__c = 'Actual', GL_Date__c = Date.today(), Transaction_Type__c = tt.Id, Payment_Term__c = paymentTerm.Id, Is_Penalty_Created__c = TRUE);
        invoicesToInsert.add(invoice1);
        invoicesToInsert.add(invoice2);
        invoicesToInsert.add(invoice3);
        insert invoicesToInsert;
        
        invoice3.Installment_No__c = 'DP';
        update invoice3;

        List<Invoice_Item__c> invoiceItemsToInsert = new List<Invoice_Item__c>();
        Invoice_Item__c invoiceItem1 = new Invoice_Item__c(Invoice__c = invoice1.Id, Due_Amount_Number__c = 10);
        Invoice_Item__c invoiceItem2 = new Invoice_Item__c(Invoice__c = invoice2.Id, Due_Amount_Number__c = 10);
        Invoice_Item__c invoiceItem3 = new Invoice_Item__c(Invoice__c = invoice3.Id, Due_Amount_Number__c = 10);
        invoiceItemsToInsert.add(invoiceItem1);
        invoiceItemsToInsert.add(invoiceItem2);
        invoiceItemsToInsert.add(invoiceItem3);
        insert invoiceItemsToInsert;
        
        List<Debit_Memo__c> debitMemosToInsert = new List<Debit_Memo__c>();
        Debit_Memo__c dm1 = new Debit_Memo__c(Invoice__c = invoice1.Id, Transaction_Type__c = 'Penalty', GL_Date__c = Date.valueOf('2026-02-03'), Debit_Memo_Type__c = 'Penalty On Late Payment', Debit_Memo_Category__c = 'Proforma', Debit_Memo_Date__c = Date.valueOf('2026-02-05'));
        Debit_Memo__c dm2 = new Debit_Memo__c(Invoice__c = invoice2.Id, Transaction_Type__c = 'Penalty', GL_Date__c = Date.valueOf('2026-02-03'), Debit_Memo_Type__c = 'Penalty On Late Payment', Debit_Memo_Category__c = 'Proforma', Debit_Memo_Date__c = Date.valueOf('2026-01-01'));
        Debit_Memo__c dm3 = new Debit_Memo__c(Invoice__c = invoice2.Id, Transaction_Type__c = 'Penalty', GL_Date__c = Date.valueOf('2026-02-03'), Debit_Memo_Type__c = 'Penalty On Late Payment', Debit_Memo_Category__c = 'Proforma', Debit_Memo_Date__c = Date.valueOf('2026-03-03'));
        Debit_Memo__c dm4 = new Debit_Memo__c(Invoice__c = invoice3.Id, Transaction_Type__c = 'Penalty', GL_Date__c = Date.valueOf('2026-02-03'), Debit_Memo_Type__c = 'Penalty On Late Payment', Debit_Memo_Category__c = 'Proforma', Debit_Memo_Date__c = Date.valueOf('2026-02-15'));
        debitMemosToInsert.add(dm1);
        debitMemosToInsert.add(dm2);
        debitMemosToInsert.add(dm3);
        debitMemosToInsert.add(dm4);
        insert debitMemosToInsert;
        
        List<Credit_Memo__c> creditMemosToInsert = new List<Credit_Memo__c>();
        Credit_Memo__c cd1 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-03'),GL_Date__c = Date.valueOf('2026-02-03'));
        Credit_Memo__c cd2 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-02'),GL_Date__c = Date.valueOf('2026-02-02'));
        Credit_Memo__c cd3 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-01'),GL_Date__c = Date.valueOf('2026-02-01'));
        Credit_Memo__c cd4 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-08'),GL_Date__c = Date.valueOf('2026-02-08'));
        Credit_Memo__c cd5 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-07'),GL_Date__c = Date.valueOf('2026-02-07'));
        Credit_Memo__c cd6 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-12'),GL_Date__c = Date.valueOf('2026-02-12'));
        Credit_Memo__c cd7 = new Credit_Memo__c(Value_Date__c = Date.valueOf('2026-02-11'),GL_Date__c = Date.valueOf('2026-02-11'));
        Credit_Memo__c cd8 = new Credit_Memo__c(GL_Date__c = Date.valueOf('2026-02-15'));
        creditMemosToInsert.add(cd1);
        creditMemosToInsert.add(cd2);
        creditMemosToInsert.add(cd3);
        creditMemosToInsert.add(cd4);
        creditMemosToInsert.add(cd5);
        creditMemosToInsert.add(cd6);
        creditMemosToInsert.add(cd7);
        creditMemosToInsert.add(cd8);
        insert creditMemosToInsert;
        
        Receipt__c receipt1 = new Receipt__c();
        insert receipt1;
        
        List<Transaction__c> transactionsToInsert = new List<Transaction__c>();
        Transaction__c transaction1 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 200, Credit_Memo__c = cd1.Id, Invoice_Item__c = invoiceItem1.Id);
        Transaction__c transaction2 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 900, Credit_Memo__c = cd2.Id, Invoice_Item__c = invoiceItem1.Id);
        Transaction__c transaction3 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 1200, Credit_Memo__c = cd3.Id, Invoice_Item__c = invoiceItem1.Id);
        Transaction__c transaction4 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 200, Credit_Memo__c = cd4.Id, Invoice_Item__c = invoiceItem2.Id);
        Transaction__c transaction5 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 300, Credit_Memo__c = cd5.Id, Invoice_Item__c = invoiceItem2.Id);
        Transaction__c transaction6 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 2000, Credit_Memo__c = cd6.Id, Invoice_Item__c = invoiceItem3.Id);
        Transaction__c transaction7 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 1000, Credit_Memo__c = cd7.Id, Invoice_Item__c = invoiceItem3.Id);
        Transaction__c transaction8 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 500, Credit_Memo__c = cd8.Id, Invoice_Item__c = invoiceItem3.Id);
        Transaction__c transaction9 = new Transaction__c(isUnapplied__c = false, Amount_Number__c = 600, Receipt__c = receipt1.Id, Invoice_Item__c = invoiceItem3.Id);
        transactionsToInsert.add(transaction1);
        transactionsToInsert.add(transaction2);
        transactionsToInsert.add(transaction3);
        transactionsToInsert.add(transaction4);
        transactionsToInsert.add(transaction5);
        transactionsToInsert.add(transaction6);
        transactionsToInsert.add(transaction7);
        transactionsToInsert.add(transaction8);
        transactionsToInsert.add(transaction9);
        insert transactionsToInsert;
    }
    
    @isTest
    public static void testBatch() {
        Test.startTest();
        Database.executeBatch(new DebitMemoWaivedOffBatch());
        Test.stopTest();
        
        List<Invoice__c> invoiceList = [SELECT Id, Paid_Date__c FROM Invoice__c];
        for(Invoice__c inv: invoiceList) {
            System.debug('Invoice: '+ inv.Paid_Date__c);
        }
    }
    
    @isTest
    public static void testSchedulable() {
        Test.startTest();
        String cronExpr = '0 0 0 15 3 ? 2028';
        System.schedule('DebitMemoWaivedOffBatchTest', cronExpr, new DebitMemoWaivedOffBatch());
        Test.stopTest();
    }
}