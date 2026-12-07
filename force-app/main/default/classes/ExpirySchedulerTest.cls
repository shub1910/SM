@IsTest
private class ExpirySchedulerTest {

    @IsTest
    static void testExecuteDirectCall() {
        
        Test.startTest();

        ExpiryScheduler scheduler = new ExpiryScheduler();
        scheduler.execute(null);

        Test.stopTest();

        
        List<AsyncApexJob> batchJobs = [
            SELECT Id, JobType, Status
            FROM AsyncApexJob
            WHERE JobType = 'BatchApex'
        ];

        System.assert(
            batchJobs.size() >= 2,
            'Expected at least two batch jobs to be enqueued by ExpiryScheduler.'
        );
    }

    @IsTest
    static void testScheduledExecution() {
        
        String cron = '0 0 0 1 1 ? 2050'; 

        Test.startTest();

        String jobId = System.schedule(
            'ExpirySchedulerTestJob',
            cron,
            new ExpiryScheduler()
        );

        Test.stopTest();

        List<AsyncApexJob> batchJobs = [
            SELECT Id, JobType, Status
            FROM AsyncApexJob
            WHERE JobType = 'BatchApex'
        ];

        System.assert(
            batchJobs.size() >= 2,
            'Expected at least two batch jobs to be enqueued by scheduled ExpiryScheduler.'
        );
    }
}