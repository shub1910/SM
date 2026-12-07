@isTest
public class InvoicePenaltyBatchTest {

    // ─── Test Data Setup ───────────────────────────────────────────────────────

    @TestSetup
    static void setupTestData() {
        
        // Create test GL Period Master
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.now().addDays(-30),
            PeriodEndDate__c = Datetime.now().addDays(70)
        );
        insert glPeriod;
        
        // Create a sample GL Period Master record with a closed status
        GL_Period_Master__c closedGLPeriodMaster = new GL_Period_Master__c(
            Name = 'Closed GL Period',
            Module__c = 'GL',
            PeriodStartDate__c = Date.newInstance(system.today().Year(), 1, 1),
            PeriodEndDate__c = Datetime.now().addDays(70),
            Status__c = 'Closed'
        );
        insert closedGLPeriodMaster;
        
        List<Project__c> projectList = new List<Project__c>();
        // Create Project
        Project__c project = new Project__c(
            Name                            = 'Test Project',
            Is_Eligible_For_Penalty__c = true,
            Grace_Period_Count__c = 5,
            Grace_Period_Frequency__c = 'Days', 
            Grace_Period_Count_DP__c = 7,
            Grace_Period_Frequency_DP__c = 'Days', 
            Penalty_Recurrence_Count__c = 1,
            Penalty_Recurrence_Frequency__c = 'Months',
            Grace_Period_Penalty__c = 2000,
            Recurred_Penalty_After_Grace_Period__c = 500,
            Minimum_Balance__c = 500
            
        );
        projectList.add(project);
        
         // Create Project
        Project__c project1 = new Project__c(
            Name                            = 'Test Project',
            Is_Eligible_For_Penalty__c = true,
            Grace_Period_Count__c = 5,
            Grace_Period_Frequency__c = 'Days', 
            Grace_Period_Count_DP__c = 7,
            Grace_Period_Frequency_DP__c = 'Days', 
            Penalty_Recurrence_Count__c = 10,
            Penalty_Recurrence_Frequency__c = 'Days',
            Grace_Period_Penalty__c = 2000,
            Recurred_Penalty_After_Grace_Period__c = 500,
            Minimum_Balance__c = 500 );
        projectList.add(project1);
        insert projectList;
        
        List<Sales_Booking__c> sbList = new List<Sales_Booking__c>();
        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c                          = projectList[0].Id,
            Shariah_Compliant_Booking_LPF_Waiver__c = 'No'
        );
        sbList.add(booking);
        
        Sales_Booking__c booking1 = new Sales_Booking__c(
            Project__c                          = projectList[1].Id,
            Shariah_Compliant_Booking_LPF_Waiver__c = 'No'
        );
        sbList.add(booking1);
        insert sbList;


        // Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = booking.Id
        );
        insert cu;
        
        // Create new Debit Memo with sync flag true
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = cu .Id,
            Synch_Debit_Memo_to_Oracle__c = true,
            GL_Date__c = System.today(),
            Debit_Memo_Type__c = 'Penalty On Late Payment',
            Debit_Memo_Date__c = System.today()
        );
        insert testDebitMemo;
        
        
    }

    static Customer_Unit__c getCustomerUnit() {
        return [SELECT Id FROM Customer_Unit__c LIMIT 1];
    }


    // ─── Scenario 2: No Debit Memo When Balance Below Outstanding Limit ────────

    @isTest
    static void testDMRecurrenceMonths() {
        Transaction_Type__c tt = new Transaction_Type__c(Oracle_Transaction_Type_Name__c = 'Payment plan Invoices');
        insert tt;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Is_Active__c = TRUE);
        insert spp;
        
        Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c(Payment_Date__c = Date.today(), Selected_Payment_Plan__c = spp.Id);
        insert paymentTerm;
        Sales_Booking__c booking =  [SELECT Id, Project__c FROM Sales_Booking__c Where Project__r.Penalty_Recurrence_Frequency__c = 'Months' LIMIT 1];
        Customer_Unit__c cu      = getCustomerUnit();
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = booking.Id,
            Customer_Unit__c    = cu.Id,
            Invoice_Due_Date__c = System.today().addDays(-10),
            //BalanceToPay__c     = 100, // below LPF_Outstanding_Limit__c (500)
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Installment_No__c   = 'PI-1',
            Payment_Term__c = paymentTerm.Id,
            Transaction_Type__c = tt.Id
            
        );
        insert inv;
        
         Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Due_Amount_Number__c = 1000
        );
        insert testItem;
        List<Debit_Memo__c> debitMemoList = [Select Id from Debit_Memo__c];
        debitMemoList[0].Invoice__c = inv.Id;
        update debitMemoList[0];


        Test.startTest();
            Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();
    } 
    
    @isTest
    static void testDMRecurrenceDays() {
        Transaction_Type__c tt = new Transaction_Type__c(Oracle_Transaction_Type_Name__c = 'Payment plan Invoices');
        insert tt;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Is_Active__c = TRUE);
        insert spp;
        
        Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c(Payment_Date__c = Date.today(), Selected_Payment_Plan__c = spp.Id);
        insert paymentTerm;
        Sales_Booking__c booking =  [SELECT Id, Project__c FROM Sales_Booking__c Where Project__r.Penalty_Recurrence_Frequency__c = 'Days' LIMIT 1];
        Customer_Unit__c cu      = getCustomerUnit();
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = booking.Id,
            Customer_Unit__c    = cu.Id,
            Invoice_Due_Date__c = System.today().addDays(-10),
            //BalanceToPay__c     = 100, // below LPF_Outstanding_Limit__c (500)
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Installment_No__c   = 'PI-1',
            Payment_Term__c = paymentTerm.Id,
            Transaction_Type__c = tt.Id
            
        );
        insert inv;
        
         Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Due_Amount_Number__c = 1000
        );
        insert testItem;
        List<Debit_Memo__c> debitMemoList = [Select Id from Debit_Memo__c];
        debitMemoList[0].Invoice__c = inv.Id;
        update debitMemoList[0];


        Test.startTest();
            Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();
    } 
    
    @isTest
    static void testDMRecurrenceYears() {
        Transaction_Type__c tt = new Transaction_Type__c(Oracle_Transaction_Type_Name__c = 'Payment plan Invoices');
        insert tt;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Is_Active__c = TRUE);
        insert spp;
        
        Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c(Payment_Date__c = Date.today(), Selected_Payment_Plan__c = spp.Id);
        insert paymentTerm;
        Sales_Booking__c booking =  [SELECT Id, Project__c FROM Sales_Booking__c Where Project__r.Penalty_Recurrence_Frequency__c = 'Days' LIMIT 1];
        Customer_Unit__c cu      = getCustomerUnit();
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = booking.Id,
            Customer_Unit__c    = cu.Id,
            Invoice_Due_Date__c = System.today().addYears(-1),
            Invoice_Category__c = 'Actual',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Installment_No__c   = 'PI-1',
            Payment_Term__c = paymentTerm.Id,
            Transaction_Type__c = tt.Id
            
        );
        insert inv;
        
         Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Due_Amount_Number__c = 1000
        );
        insert testItem;
        List<Debit_Memo__c> debitMemoList = [Select Id from Debit_Memo__c];
        debitMemoList[0].Invoice__c = inv.Id;
        update debitMemoList[0];

        Test.startTest();
            Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();
    }   
}