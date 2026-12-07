@IsTest
public class InvoiceTest {
	@TestSetup
    public static void setupData() {
        GL_Period_Master__c gpm = new GL_Period_Master__c(Status__c = 'Open', Module__c = 'GL', PeriodStartDate__c = Date.today().addDays(-7), PeriodEndDate__c = Date.today().addDays(7));
        insert gpm;
        
        List<Project__c> projectsToInsert = new List<Project__c>();
        Project__c project1 = new Project__c(Name = 'Test Project Days', Grace_Period_Count__c = 5, Grace_Period_Frequency__c = 'Days', Grace_Period_Count_DP__c = 7, Grace_Period_Frequency_DP__c = 'Days', Recurrence_Cycle_Days__c = 2);
		Project__c project2 = new Project__c(Name = 'Test Project Months', Grace_Period_Count__c = 4, Grace_Period_Frequency__c = 'Months', Grace_Period_Count_DP__c = 7, Grace_Period_Frequency_DP__c = 'Days', Recurrence_Cycle_Days__c = 30);
		Project__c project3 = new Project__c(Name = 'Test Project DP Months', Grace_Period_Count__c = 4, Grace_Period_Frequency__c = 'Months', Grace_Period_Count_DP__c = 7, Grace_Period_Frequency_DP__c = 'Days', Recurrence_Cycle_Days__c = 4);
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
        Invoice_Item__c invoiceItem1 = new Invoice_Item__c(Invoice__c = invoice1.Id, Due_Amount_Number__c = 600);
        Invoice_Item__c invoiceItem2 = new Invoice_Item__c(Invoice__c = invoice2.Id, Due_Amount_Number__c = 600);
		Invoice_Item__c invoiceItem3 = new Invoice_Item__c(Invoice__c = invoice3.Id, Due_Amount_Number__c = 600);
        invoiceItemsToInsert.add(invoiceItem1);
        invoiceItemsToInsert.add(invoiceItem2);
        invoiceItemsToInsert.add(invoiceItem3);
        insert invoiceItemsToInsert;
        
        List<Debit_Memo__c> debitMemosToInsert = new List<Debit_Memo__c>();
        Debit_Memo__c dm1 = new Debit_Memo__c(Invoice__c = invoice1.Id, Debit_Memo_Type__c = 'Penalty On Late Payment');
        Debit_Memo__c dm2 = new Debit_Memo__c(Invoice__c = invoice2.Id, Debit_Memo_Type__c = 'Penalty On Late Payment');
        Debit_Memo__c dm3 = new Debit_Memo__c(Invoice__c = invoice2.Id, Debit_Memo_Type__c = 'Penalty On Late Payment');
        Debit_Memo__c dm4 = new Debit_Memo__c(Invoice__c = invoice3.Id, Debit_Memo_Type__c = 'Penalty On Late Payment');
        debitMemosToInsert.add(dm1);
        debitMemosToInsert.add(dm2);
        debitMemosToInsert.add(dm3);
        debitMemosToInsert.add(dm4);
        insert debitMemosToInsert;
    }
    
    @isTest
    public static void testBatch() {
        
        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch());
        Test.stopTest();
        
        List<Debit_Memo__c> debitMemos = [SELECT Id, Invoice__r.Name, Debit_Amount_Number__c FROM Debit_Memo__c];
        for(Debit_Memo__c dm: debitMemos) {
            System.debug('Test: '+dm.Invoice__r.Name + ' '+dm.Debit_Amount_Number__c+ ' '+dm);
        }
        for(Invoice__c inv: [SELECT Id, Name, Is_Penalty_Created__c FROM Invoice__c]) {
            System.debug('Test Invoice: '+ inv.Name + ' '+ inv.Is_Penalty_Created__c);
        }
        Assert.areEqual(debitMemos.size(), 4);
    }
}