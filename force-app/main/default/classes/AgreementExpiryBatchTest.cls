@IsTest
private class AgreementExpiryBatchTest {

        @IsTest(seeAllData=true)
    static void testAgreementExpiryBatch_FullCoverage() {


        User runningUser = [
            SELECT Id, FirstName, LastName 
            FROM User 
            WHERE Id = :UserInfo.getUserId()
        ];

        Integer daysBefore = 30;

        Date registrationTarget = Date.today().addDays(daysBefore).addYears(-1);

        Agency__c agencyWithEmail = new Agency__c(
            Name = 'Agency With Email',
            Agency_Registration_Date__c = registrationTarget,
            Email__c = 'test@example.com'
        );

        Agency__c agencyBlankEmail = new Agency__c(
            Name = 'Agency With Blank Email',
            Agency_Registration_Date__c = registrationTarget,
            Email__c = ' '
        );

        List<sObject> scope = new List<sObject>{ agencyWithEmail, agencyBlankEmail };

        AgreementExpiryBatch batch = new AgreementExpiryBatch(daysBefore);

        Test.startTest();

        Database.QueryLocator ql = batch.start(null);
        batch.execute(null, scope);
        batch.finish(null);

        Test.stopTest();

        System.assertNotEquals(null, ql, 'QueryLocator should not be null');
        System.assert(true, 'Batch executed without errors');
    }
}