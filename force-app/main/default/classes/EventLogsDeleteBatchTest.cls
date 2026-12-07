@isTest
private class EventLogsDeleteBatchTest {

    @isTest
    static void testBatchDeletesOldRecords() {
        List<Event_Logs__c> logs = new List<Event_Logs__c>();
        for(Integer i = 0; i < 5; i++) {
            logs.add(new Event_Logs__c(
                Name = 'Test Log ' + i,
                Event_Type__c = 'Test',
                Message__c = 'Test Message',
                TimeStamp__c = System.now(),
                Short_Description__c = 'Test',
                RecordId__c = null
            ));
        }
        insert logs;

        Test.setCreatedDate(logs[0].Id, System.now().addMonths(-3));
        Test.setCreatedDate(logs[1].Id, System.now().addMonths(-3));
        Test.setCreatedDate(logs[2].Id, System.now().addMonths(-3));

        Test.startTest();
        Database.executeBatch(new EventLogsDeleteBatch(), 200);
        Test.stopTest();

        List<Event_Logs__c> remaining = [SELECT Id FROM Event_Logs__c];
        System.assertEquals(2, remaining.size());
    }

    @isTest
    static void testSchedulerExecutesBatch() {
        List<Event_Logs__c> logs = new List<Event_Logs__c>();
        for(Integer i = 0; i < 2; i++) {
            logs.add(new Event_Logs__c(
                Name = 'Sched Log ' + i,
                Event_Type__c = 'Test',
                Message__c = 'Test Message',
                TimeStamp__c = System.now(),
                Short_Description__c = 'Test',
                RecordId__c = null
            ));
        }
        insert logs;

        for(Event_Logs__c log : logs) {
            Test.setCreatedDate(log.Id, System.now().addMonths(-3));
        }

        Test.startTest();
        System.schedule('Test EventLogs Scheduler', '0 0 0 * * ?', new EventLogsDeleteBatch());
        Test.stopTest();

    }
}