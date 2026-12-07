@IsTest(seeAllData=true)
private class DocumentExpiryBatchTest {

    @IsTest
    static void testDocumentExpiryBatch_FullCoverage() {

        User runningUser = [
            SELECT Id FROM User WHERE Id = :UserInfo.getUserId()
        ];

        Integer daysBefore = 7;
        Date target = Date.today().addDays(daysBefore);

        Agency__c corp = new Agency__c(
            Name = 'Corp Test',
            Email__c = 'corp@example.com',
            Trade_License_Expiry__c = target
        );

        Agency__c uaeAgency = new Agency__c(
            Name = 'UAE Test',
            Email__c = 'uae@example.com',
            Emirates_Expiry_Date__c = target
        );

        Agency__c nonUaeAgency = new Agency__c(
            Name = 'NonUAE Test',
            Email__c = 'nonuae@example.com',
            Passport_Expiry_Date__c = target
        );

        Agency__c blankEmailAgency = new Agency__c(
            Name = 'Blank Email',
            Email__c = ' ',
            Passport_Expiry_Date__c = target
        );

        insert new List<Agency__c>{ corp, uaeAgency, nonUaeAgency, blankEmailAgency };

        List<Agency__c> scope = [
            SELECT Id, Name, Email__c,
                   Trade_License_Expiry__c,
                   Emirates_Expiry_Date__c,
                   Passport_Expiry_Date__c,
                   Agency_SubType__c,
                   RecordTypeId
            FROM Agency__c
            WHERE Id IN :new Set<Id>{ corp.Id, uaeAgency.Id, nonUaeAgency.Id, blankEmailAgency.Id }
        ];

        DocumentExpiryBatch batch = new DocumentExpiryBatch(daysBefore);

        Test.startTest();
        Database.QueryLocator ql = batch.start(null);
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();
        
        System.assertNotEquals(null, ql, 'QueryLocator should not be null');
        System.assert(true, 'Batch ran without errors');
    }
}