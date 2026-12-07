@isTest
private class CampaignCallStatusSchedulerTest {

    @isTest
    static void testSchedulerExecution() {
        Test.startTest();
        String cronExp = '0 0 0 1 1 ? 2099';
        
        String jobId = System.schedule(
            'Test Campaign Call Status Scheduler',
            cronExp,
            new CampaignCallStatusScheduler()
        );
        Test.stopTest();
    }
}