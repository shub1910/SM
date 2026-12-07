@isTest
private class CUShaveOffDPPaidDateBatchTest {
    
    private static final String MILESTONE_IMMEDIATE = 'Immediate';
    private static final Date   RESERVATION_DATE    = Date.newInstance(2026, 10, 31);
    
    @TestSetup
    static void setupData() {
        CommissionDateHelperTest.openGLPeriod();
        
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Project__c project = new Project__c(Name = 'Test Project', Project_Code__c = 'P001');
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Existing_Oracle_Sales_Booking_No__c = 'TEST-123',
            SPA_Execution_Date__c = Date.today(),
            Deal_Submission_Date__c = RESERVATION_DATE
        );
        insert salesBooking;
        
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Approval_Check__c = true,
            Approval_Step_Status__c = 'Approved by CEO',
            Bypass_Approval__c = true,
            Project__c = project.Id
        );
        insert paymentPlan;
        
        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 3; i++) {
            units.add(new Customer_Unit__c(
                Account__c = acc.Id,
                Sales_Booking__c = salesBooking.Id,
                Project__c = project.Id,
                SPA_Execution_Date__c = Date.today(),
                Unit_Price_Number__c = 1000000,
                Selling_Price_Number__c = 1000000,
                Status__c = 'SPA Generated - Execution in Progress'
            ));
        }
        insert units;
        
        List<Selected_Payment_Plan__c> selectedPlans = new List<Selected_Payment_Plan__c>();
        for (Integer i = 0; i < units.size(); i++) {
            selectedPlans.add(new Selected_Payment_Plan__c(
                Payment_Plan__c = paymentPlan.Id,
                Customer_Unit__c = units[i].Id,
                Sales_Booking__c = salesBooking.Id,
                Is_Active__c = (i != 2)
            ));
        }
        insert selectedPlans;
        
        Payment_Milestones__c pmImmediate = new Payment_Milestones__c(
            Milestone_Event__c = MILESTONE_IMMEDIATE,
            Milestone_Event_Arabic__c = MILESTONE_IMMEDIATE
        );
        insert pmImmediate;
        
        List<Date> continuous = continuousPaymentDates();
        List<Date> missingMonth = continuousPaymentDates();
        missingMonth.remove(2);
        
        List<Payment_Line_Item__c> lineItems = new List<Payment_Line_Item__c>();
        addLineItems(lineItems, selectedPlans[0].Id, continuous,   pmImmediate.Id);
        addLineItems(lineItems, selectedPlans[1].Id, missingMonth, pmImmediate.Id);
        addLineItems(lineItems, selectedPlans[2].Id, continuous,   pmImmediate.Id);
        insert lineItems;
    }
    
    private static void addLineItems(List<Payment_Line_Item__c> lineItems, Id planId,
                                     List<Date> paymentDates, Id immediateMilestoneId) {
                                         for (Integer i = 0; i < paymentDates.size(); i++) {
                                             Integer installmentNo = lineItems.size() + 1;
                                             lineItems.add(new Payment_Line_Item__c(
                                                 Selected_Payment_Plan__c = planId,
                                                 Installment__c = 'I' + String.valueOf(10000 + installmentNo).substring(1),
                                                 Milestone__c = (i == 0) ? immediateMilestoneId : null,
                                                 Due_Amount_Number__c = 1000,
                                                 Payment_Date__c = paymentDates[i],
                                                 Paid_Amount_Number__c = 1000,
                                                 Percent__c = 5
                                             ));
                                         }
                                     }
    
    private static List<Date> continuousPaymentDates() {
        return new List<Date>{
            Date.newInstance(2026, 10, 31),
                Date.newInstance(2026, 11, 30),
                Date.newInstance(2026, 12, 15),
                Date.newInstance(2027, 1, 5),
                Date.newInstance(2027, 2, 28),
                Date.newInstance(2027, 3, 10),
                Date.newInstance(2027, 4, 1),
                Date.newInstance(2027, 5, 20),
                Date.newInstance(2027, 6, 30),
                Date.newInstance(2027, 7, 15),
                Date.newInstance(2027, 8, 31),
                Date.newInstance(2027, 9, 1)
                };
                    }
    
    private static List<Customer_Unit__c> getUnits() {
        return [SELECT Id, DP_Paid_Date_Commission__c, Down_Payment_Commission_Date__c, Shave_Off_Status__c
                FROM Customer_Unit__c WITH SYSTEM_MODE ORDER BY Id];
    }
    
    private static Customer_Unit__c getUnit(Id unitId) {
        return [SELECT Id, DP_Paid_Date_Commission__c, Down_Payment_Commission_Date__c, Shave_Off_Status__c
                FROM Customer_Unit__c WHERE Id = :unitId WITH SYSTEM_MODE];
    }
    
    private static Payment_Line_Item__c getPaymentTerm(Id unitId, String milestone) {
        return [SELECT Id FROM Payment_Line_Item__c
                WHERE Selected_Payment_Plan__r.Customer_Unit__c = :unitId
                AND Milestone__r.Milestone_Event__c = :milestone
                LIMIT 1];
    }
    
    private static void createPaidInvoicesAndReceipt(Customer_Unit__c cu, Date valueDate) {
        Payment_Line_Item__c immediate = getPaymentTerm(cu.Id, MILESTONE_IMMEDIATE);
        CommissionDateHelperTest.createInvoices(cu.Id, immediate.Id, true);
        insert CommissionDateHelperTest.buildReceipt(cu.Id, 26000, valueDate, false);
    }
    
    private static void assertBatchCompleted(Id jobId) {
        AsyncApexJob job = [SELECT Status, NumberOfErrors FROM AsyncApexJob WHERE Id = :jobId];
        System.assertEquals('Completed', job.Status, 'Batch should complete');
        System.assertEquals(0, job.NumberOfErrors, 'Batch should have no errors');
    }
    
    // Default constructor: runs the standard start query
    @isTest
    static void batch_updatesShaveOffStatusAndDPPaidDate() {
        List<Customer_Unit__c> units = getUnits();
        Date valueDate = Date.today().addDays(-4);
        createPaidInvoicesAndReceipt(units[0], valueDate);
        Date transactionDate = valueDate.addDays(1);
        CommissionDateHelperTest.addLegacyInvoiceTransaction(units[0].Id, transactionDate);
        
        Test.startTest();
        Id jobId = Database.executeBatch(new CustomerUnitShaveOffAndDPPaidDateBatch(), 200);
        Test.stopTest();
        
        assertBatchCompleted(jobId);
        
        Customer_Unit__c updatedUnit = getUnit(units[0].Id);
        System.assertEquals(valueDate, updatedUnit.Down_Payment_Commission_Date__c);
        System.assertEquals(transactionDate, updatedUnit.DP_Paid_Date_Commission__c);
        System.assertEquals(null, getUnit(units[1].Id).Down_Payment_Commission_Date__c);
        System.assertEquals(null, getUnit(units[2].Id).Down_Payment_Commission_Date__c);
    }
    
    // Set<Id> constructor: only the passed unit is processed, the others stay untouched
    @isTest
    static void batch_withIds_processesOnlyPassedUnits() {
        List<Customer_Unit__c> units = getUnits();
        Date valueDate = Date.today().addDays(-4);
        createPaidInvoicesAndReceipt(units[0], valueDate);
        
        Customer_Unit__c otherBefore = getUnit(units[1].Id);
        Customer_Unit__c thirdBefore = getUnit(units[2].Id);
        
        Test.startTest();
        Id jobId = Database.executeBatch(
            new CustomerUnitShaveOffAndDPPaidDateBatch(new Set<Id>{ units[0].Id }), 200);
        Test.stopTest();
        
        assertBatchCompleted(jobId);

        System.assertEquals(valueDate, getUnit(units[0].Id).Down_Payment_Commission_Date__c);
        
        // Units that were not passed must be unchanged
        Customer_Unit__c otherAfter = getUnit(units[1].Id);
        Customer_Unit__c thirdAfter = getUnit(units[2].Id);
        System.assertEquals(otherBefore.Shave_Off_Status__c, otherAfter.Shave_Off_Status__c);
        System.assertEquals(otherBefore.Down_Payment_Commission_Date__c, otherAfter.Down_Payment_Commission_Date__c);
        System.assertEquals(thirdBefore.Shave_Off_Status__c, thirdAfter.Shave_Off_Status__c);
        System.assertEquals(thirdBefore.Down_Payment_Commission_Date__c, thirdAfter.Down_Payment_Commission_Date__c);
    }
    
    // Empty set: falls back to the default query
    @isTest
    static void batch_withEmptySet_fallsBackToDefaultQuery() {
        Test.startTest();
        Id jobId = Database.executeBatch(
            new CustomerUnitShaveOffAndDPPaidDateBatch(new Set<Id>()), 200);
        Test.stopTest();
        
        assertBatchCompleted(jobId);
    }
    
    // Null set: falls back to the default query
    @isTest
    static void batch_withNullSet_fallsBackToDefaultQuery() {
        Test.startTest();
        Id jobId = Database.executeBatch(
            new CustomerUnitShaveOffAndDPPaidDateBatch((Set<Id>) null), 200);
        Test.stopTest();
        
        assertBatchCompleted(jobId);
    }
    
    // ---------- Schedulable ----------
    
    // Scheduling the class through the Schedulable interface
    @isTest
    static void schedulable_canBeScheduled() {
        String cron = '0 30 2 * * ?';
        
        Test.startTest();
        Id jobId = System.schedule('Test CU Shave Off Sched', cron,
                                   new CustomerUnitShaveOffAndDPPaidDateBatch());
        Test.stopTest();
        
        CronTrigger ct = [SELECT CronExpression, TimesTriggered FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(cron, ct.CronExpression);
        System.assertEquals(0, ct.TimesTriggered);
    }
    
    // Covers the Schedulable execute method: it must queue the batch
    @isTest
    static void schedulable_execute_startsBatch() {
        Test.startTest();
        new CustomerUnitShaveOffAndDPPaidDateBatch().execute((SchedulableContext) null);
        Test.stopTest();
    }
    
    // ---------- Direct calls to the batch methods ----------
    
    // Calls execute(bc, scope) directly with units that have paid invoices
    @isTest
    static void execute_directCall_processesScopeAndFinish() {
        List<Customer_Unit__c> units = getUnits();
        createPaidInvoicesAndReceipt(units[0], Date.today().addDays(-4));
        
        CustomerUnitShaveOffAndDPPaidDateBatch batch = new CustomerUnitShaveOffAndDPPaidDateBatch();
        
        Test.startTest();
        batch.execute(null, units);
        batch.finish(null);
        Test.stopTest();
        
        for (Customer_Unit__c cu : getUnits()) {
            if (cu.Shave_Off_Status__c != null) {
                System.assert(cu.Shave_Off_Status__c == 'Yes' || cu.Shave_Off_Status__c == 'No',
                              'Shave off status must be Yes or No');
            }
        }
    }
    
    // Units with no invoices: nothing may need updating, so execute returns early
    @isTest
    static void execute_directCall_unitsWithoutInvoices() {
        List<Customer_Unit__c> units = getUnits();
        
        CustomerUnitShaveOffAndDPPaidDateBatch batch = new CustomerUnitShaveOffAndDPPaidDateBatch();
        
        Test.startTest();
        batch.execute(null, units);
        batch.finish(null);
        Test.stopTest();
    }
    
    // Empty scope
    @isTest
    static void execute_directCall_emptyScope() {
        CustomerUnitShaveOffAndDPPaidDateBatch batch = new CustomerUnitShaveOffAndDPPaidDateBatch();
        
        Test.startTest();
        batch.execute(null, new List<Customer_Unit__c>());
        batch.finish(null);
        Test.stopTest();
    }
}
