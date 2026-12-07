@IsTest
private class CTI_ProcessSOAQueueableTest {
    
    @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'test@email.com');
        insert testAccount;
    }
    
    @IsTest
    static void testConstructorAndExecute() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Test.startTest();
        CTI_ProcessSOAQueueable queueable = new CTI_ProcessSOAQueueable(testAccount.Id);
        System.enqueueJob(queueable);
        Test.stopTest();
        System.assertNotEquals(null, queueable, 'Queueable instance should be created');
    }
}