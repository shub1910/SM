@isTest
public class FGRBalanceDueUpdateBatchTest {

    @testSetup
static void setupData() {
    Project__c project = new Project__c(Name = 'Test Project', Anticipated_Handover_Date__c = Date.today().addDays(30));
    insert project;

    Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
    insert salesBooking;

    Customer_Unit__c customerUnit = new Customer_Unit__c(
        Name = 'Test Customer Unit',
        Project__c = project.Id,
        Sales_Booking__c = salesBooking.Id
    );
    insert customerUnit;

    Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
        Customer_Unit__c = customerUnit.Id,
        Sales_Booking__c = salesBooking.Id,
        Project__c = project.Id,
        POA__c = false
    );
    insert fgr;

    FGR_Payment_Schedule__c schedule = new FGR_Payment_Schedule__c(
        Fixed_Guaranteed_Returns__c = fgr.Id,
        Start_Date__c = Date.today().addDays(-5),
        Due_Date__c = Date.today().addDays(5),
        FGR_Amount__c = 10000,
        Installment_No__c = 1,
        Invoiced__c = false,
        Paid__c = false,
        Status__c = 'Open'
    );
    insert schedule;

    // Insert invoices
    List<AP_Invoice__c> invoices = new List<AP_Invoice__c>{
        new AP_Invoice__c(
            Invoice_Description__c = 'FGR Payment for Jan',
            Due_Date__c = Date.today().addDays(-10),
            Due_Amount__c = 15000,
            Fixed_Guaranteed_Returns__c = fgr.Id,
            FGR_Payment_Schedule__c = schedule.Id,
            Customer_Unit__c = customerUnit.Id
        ),
        new AP_Invoice__c(
            Invoice_Description__c = 'FGR Payment for Feb',
            Due_Date__c = Date.today().addDays(-5),
            Due_Amount__c = 15000,
            Fixed_Guaranteed_Returns__c = fgr.Id,
            FGR_Payment_Schedule__c = schedule.Id,
            Customer_Unit__c = customerUnit.Id
        )
    };
    insert invoices;

}
    @isTest
    static void testScheduledExecution() {
        Test.startTest();
        System.schedule('Test Batch Schedule', '0 0 2 * * ?', new FGRBalanceDueUpdateBatch());
        Test.stopTest();
    }

    @isTest
    static void testScheduleIfNotExists_WhenJobMissing() {
        Test.startTest();
        FGRBalanceDueUpdateBatch.scheduleIfNotExists();
        Test.stopTest();

        List<CronTrigger> jobs = [SELECT CronJobDetail.Name FROM CronTrigger WHERE CronJobDetail.Name = 'Update Balance Due On FGR'];
        System.assertEquals(1, jobs.size(), 'Job should be scheduled when not already present.');
    }

}