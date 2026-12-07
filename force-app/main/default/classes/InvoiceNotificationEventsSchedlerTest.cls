@isTest
private class InvoiceNotificationEventsSchedlerTest {

    @isTest
    static void testSchedulerExecution() {

        Test.startTest();

        String cronExp = '0 0 0 1 1 ? 2099';

        System.schedule(
            'Test Invoice Notification Scheduler',
            cronExp,
            new InvoiceNotificationPlatformEventsSchedur()
        );

        Test.stopTest();
    }
}