@isTest
private class NotificationsPlatformEventsSchedulerTest {

    @isTest
    static void testSchedulerExecution() {

        Test.startTest();

        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule(
            'Test Notifications Scheduler',
            cronExp,
            new NotificationsPlatformEventsScheduler()
        );

        Test.stopTest();
    }
}