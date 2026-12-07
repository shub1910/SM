@IsTest
private class NotificationsPlatformEventsBatchTest {

    @IsTest
    public static void testBatchExecution() {

        Date targetDate = Date.today().addDays(30);

        List<Account> accountsToInsert = new List<Account>();

        accountsToInsert.add(new Account(
            Name = 'Account 1',
            EID_Number__c = 'EID12345',
            EID_Expiry_Date__c = targetDate,
            Passport_Number__c = 'P12345',
            Passport_Expiry_Date__c = targetDate,
            Trade_License_Number__c = 'TL12345',
            Trade_License_Expiry_Date__c = targetDate
        ));

        accountsToInsert.add(new Account(
            Name = 'Account 2',
            EID_Number__c = 'EID67890',
            EID_Expiry_Date__c = targetDate
        ));

        accountsToInsert.add(new Account(
            Name = 'Account 3',
            Passport_Number__c = 'P67890',
            Passport_Expiry_Date__c = targetDate
        ));

        accountsToInsert.add(new Account(
            Name = 'Account 4',
            Trade_License_Number__c = 'TL67890',
            Trade_License_Expiry_Date__c = targetDate
        ));

        insert accountsToInsert;

        NotificationsPlatformEventsBatch batch = new NotificationsPlatformEventsBatch();

        Test.startTest();
        ID batchId = Database.executeBatch(batch);
        Test.stopTest();

        System.assertNotEquals(null, batchId, 'Batch should have executed and returned an ID');
    }
}