@IsTest
private class GenerateAgencyAgreementControllerTest {

    // Utility method to get RecordType Id
    private static RecordType getAgencyRecordType(String developerName) {
        return [
            SELECT Id FROM RecordType
            WHERE SObjectType = 'Agency__c'
            AND DeveloperName = :developerName
            LIMIT 1
        ];
    }

    @IsTest
    static void testGenerateAgreement_Corporate() {
        RecordType rt = getAgencyRecordType('Corporate');

        Agency__c agency = new Agency__c(
            Name = 'Corp Agency',
            RecordTypeId = rt.Id,
            Generate_Broker_Agreement__c = false
        );
        insert agency;

        Test.startTest();
        GenerateAgencyAgreementController.AgreementResponse res =
            GenerateAgencyAgreementController.generateAgreement(agency.Id);
        Test.stopTest();

        System.assertNotEquals(null, res);
        System.assertEquals(true, res.isCorporate, 'Should be Corporate');
        System.assertEquals(agency.Id, res.agencyId);
    }

    @IsTest
    static void testGenerateAgreement_Individual() {
        RecordType rt = getAgencyRecordType('Individual');

        Agency__c agency = new Agency__c(
            Name = 'Individual Agency',
            RecordTypeId = rt.Id,
            Generate_Broker_Agreement__c = false
        );
        insert agency;

        Test.startTest();
        GenerateAgencyAgreementController.AgreementResponse res =
            GenerateAgencyAgreementController.generateAgreement(agency.Id);
        Test.stopTest();

        System.assertNotEquals(null, res);
        System.assertEquals(false, res.isCorporate, 'Should be Individual');
        System.assertEquals(agency.Id, res.agencyId);
    }

    @IsTest
static void testGenerateAgreement_AlreadyGenerated() {
    RecordType rt = getAgencyRecordType('Corporate');

    Agency__c agency = new Agency__c(
        Name = 'Already Generated',
        RecordTypeId = rt.Id,
        Generate_Broker_Agreement__c = true
    );
    insert agency;

    Test.startTest();
    Boolean exceptionThrown = false;
    try {
        GenerateAgencyAgreementController.generateAgreement(agency.Id);
    } catch (AuraHandledException e) {
        exceptionThrown = true;
    }
    Test.stopTest();

    System.assertEquals(true, exceptionThrown, 'Expected AuraHandledException to be thrown');
}


    @IsTest
    static void testSaveAgreementDocument_WithMockPdf() {
        RecordType rt = getAgencyRecordType('Corporate');

        Agency__c agency = new Agency__c(
            Name = 'PDF Save Test',
            RecordTypeId = rt.Id,
            Generate_Broker_Agreement__c = false
        );
        insert agency;

        Test.startTest();
        Id contentVersionId = GenerateAgencyAgreementController.saveAgreementDocument(
            agency.Id,
            'AgencyAgreement_Corporate'
        );
        Test.stopTest();

        System.assertNotEquals(null, contentVersionId, 'ContentVersion should be created');

        Agency__c updatedAgency = [SELECT Generate_Broker_Agreement__c FROM Agency__c WHERE Id = :agency.Id];
        System.assertEquals(true, updatedAgency.Generate_Broker_Agreement__c, 'Flag should be true');
    }

   @IsTest
static void testSaveAgreementDocument_InvalidVFPage() {
    RecordType rt = getAgencyRecordType('Corporate');

    Agency__c agency = new Agency__c(
        Name = 'Invalid VF Page Test',
        RecordTypeId = rt.Id,
        Generate_Broker_Agreement__c = false
    );
    insert agency;

    Test.startTest();
    Boolean exceptionThrown = false;
    try {
        GenerateAgencyAgreementController.saveAgreementDocument(agency.Id, 'INVALID_PAGE');
    } catch (AuraHandledException e) {
        exceptionThrown = true;
    }
    Test.stopTest();

    System.assertEquals(true, exceptionThrown, 'Expected AuraHandledException to be thrown');
}

}