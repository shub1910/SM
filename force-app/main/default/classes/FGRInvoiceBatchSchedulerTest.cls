@isTest
public class FGRInvoiceBatchSchedulerTest {

    @isTest
    static void testSchedulerExecutesBatch() {
        // Create required data using existing test setup
        Test.startTest();

        // Schedule the job to run one minute from now
        String cronExp = '0 0 0 1 1 ? 2050'; // Future date to ensure it runs
        String jobId = System.schedule('Test FGR Invoice Batch Job', cronExp, new FGRInvoiceBatchScheduler());

        // Fetch the scheduled job
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, NextFireTime FROM CronTrigger WHERE Id = :jobId];

        System.assertEquals('0 0 0 1 1 ? 2050', ct.CronExpression);
        System.assertEquals(0, ct.TimesTriggered, 'Job should not have triggered yet');

        Test.stopTest(); // This will cause the scheduled job to run and execute the batch
    }
}