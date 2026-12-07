@IsTest
global class CaseAutoCloseEmailBatchTest {

    private static Id getEmailRecordTypeId() {
        return [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Case'
            AND DeveloperName = 'Collections_Email'
            LIMIT 1
        ].Id;
    }

    @IsTest
    static void testBatchClosesOldCompletedEmailCases() {
        Id emailRtId = getEmailRecordTypeId();

        Case c = new Case(
            Subject = 'Completed Email Case',
            Origin = 'Email',
            Status = 'Completed',
            RecordTypeId = emailRtId
        );
        insert c;

        EmailMessage em = new EmailMessage(
            ParentId = c.Id,
            Incoming = true,
            FromAddress = 'customer@test.com',
            ToAddress = 'support@test.com',
            Subject = 'Old inbound',
            TextBody = 'Test',
            MessageDate = System.now().addDays(-8)

        );
        insert em;

        Test.startTest();
        Database.executeBatch(new CaseAutoCloseEmailBatch(), 1);
        Test.stopTest();

        Case updated = [
            SELECT Status
            FROM Case
            WHERE Id = :c.Id
        ];

        System.assertEquals(
            'Closed',
            updated.Status
        );
    }

    @IsTest
    static void testSchedulerExecutesBatch() {
        Test.startTest();
        String jobId = System.schedule(
            'Auto Close Email Cases',
            '0 0 0 1 1 ? 2099',
            new CaseAutoCloseEmailScheduler()
        );
        Test.stopTest();

        System.assertNotEquals(
            null,
            jobId
        );
    }
}