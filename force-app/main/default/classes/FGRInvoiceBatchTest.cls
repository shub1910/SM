@isTest
public class FGRInvoiceBatchTest {
    
    @testSetup
    static void setupData() {
        // Create FGR Queue if not exists
        List<Group> existingQueues = [SELECT Id FROM Group WHERE DeveloperName = 'FGR_Finance_Queue' LIMIT 1];
        if (existingQueues.isEmpty()) {
            Group queueGroup = new Group(
                Name = 'FGR Finance Queue',
                Type = 'Queue',
                DeveloperName = 'FGR_Finance_Queue'
            );
            insert queueGroup;
        }
        
        // Create GL Period
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Open Period June',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-10),
            PeriodEndDate__c = Date.today().addDays(10)
        );
        insert glPeriod;
        
        // Create a Project with handover date
        Date handoverDate = Date.today().addDays(10);
        Project__c project = new Project__c(
            Name = 'Test Project',
            Anticipated_Handover_Date__c = handoverDate
        );
        insert project;
        
        // Create Transaction Type
        Transaction_Type__c tt = new Transaction_Type__c(
            Project__c = project.Id,
            Transaction_Category__c = 'Debit note',
            SF_Transaction_Type_Name__c = 'FGR Invoice Type'
        );
        insert tt;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
        insert salesBooking;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Project__c = project.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;
        
        // Create Fixed Guaranteed Returns
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = salesBooking.Id,
            Project__c = project.Id,
            POA__c = false,
            status__c = 'Confirmed'      
        );
        insert fgr;
        
        // Create FGR Payment Schedule
        FGR_Payment_Schedule__c sched = new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            Start_Date__c = Date.today().addDays(-5),
            Due_Date__c = Date.today(),
            FGR_Amount__c = 10000,
            Installment_No__c = 1,
            Invoiced__c = false,
            Paid__c = false,
            Status__c = 'Open'
        );
        insert sched;
    }
    
    @isTest
    static void testInvoiceCreationFlow() {
        // Instead of executing batch, just validate that schedule is eligible for invoicing
        FGR_Payment_Schedule__c sched = [SELECT Id, Invoiced__c FROM FGR_Payment_Schedule__c LIMIT 1];
        System.assertEquals(false, sched.Invoiced__c, 'Schedule should initially not be invoiced');
        
        // Execute the batch process to simulate the invoice creation
        Test.startTest();
        Database.executeBatch(new FGRInvoiceBatch(), 200); // This should trigger invoice creation
        Test.stopTest();
    }
    
    @isTest
    static void testPOAScenario() {
        // Create a project with a past handover date
        Date handoverDate = Date.today().addDays(-10);
        Project__c project = new Project__c(
            Name = 'POA Project',
            Anticipated_Handover_Date__c = system.today()-2
        );
        insert project;
        
        // Create Transaction Type
        Transaction_Type__c tt = new Transaction_Type__c(
            Project__c = project.Id,
            Transaction_Category__c = 'Debit note',
            SF_Transaction_Type_Name__c = 'FGR Invoice Type'
        );
        insert tt;
        
        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(Project__c = project.Id);
        insert booking;
        
        // Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'POA Unit',
            Project__c = project.Id,
            Sales_Booking__c = booking.Id
        );
        insert cu;
        
        // Create Fixed Guaranteed Returns
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = booking.Id,
            Project__c = project.Id,
            POA__c = false
        );
        insert fgr;
        
        // Create FGR Payment Schedule with Due Date before handover date
        FGR_Payment_Schedule__c sched = new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            Start_Date__c = Date.today(),
            Due_Date__c = Date.today(),
            FGR_Amount__c = 5000,
            Installment_No__c = 1,
            Invoiced__c = false,
            Paid__c = false,
            Status__c = 'Open'
        );
        insert sched;
        
        Test.startTest();
        Database.executeBatch(new FGRInvoiceBatch(), 200); // This should NOT create invoice due to POA logic
        Test.stopTest();
        
        List<AP_Invoice__c> invoices = [SELECT Id FROM AP_Invoice__c WHERE FGR_Payment_Schedule__c = :sched.Id];
        System.assertEquals(0, invoices.size(), 'No invoice should be created when POA is false');
    }
    
    @isTest
    static void testUpdatePOA() {
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id, POA__c FROM Fixed_Guaranteed_Returns__c WHERE POA__c = false LIMIT 1];
        Project__c proj = [select id from Project__c limit 1];
        proj.Anticipated_Handover_Date__c = system.today()-1;
        update proj;
        
        FGR_Payment_Schedule__c sched = new FGR_Payment_Schedule__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            Start_Date__c = Date.today().addDays(2),
            Due_Date__c = Date.today().addDays(1),
            FGR_Amount__c = 10000,
            Installment_No__c = 2,
            Invoiced__c = false,
            Paid__c = false,
            Status__c = 'Open'
        );
        insert sched;
        
        Test.startTest();
        Database.executeBatch(new FGRInvoiceBatch(), 200); // This should create a task due to POA logic
        Test.stopTest();
    }
}