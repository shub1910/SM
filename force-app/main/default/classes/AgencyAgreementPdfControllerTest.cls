@isTest
private class AgencyAgreementPdfControllerTest {

    // Utility method to get a valid picklist value dynamically
    private static String getPicklistValue(SObjectField field) {
        List<Schema.PicklistEntry> values = field.getDescribe().getPicklistValues();
        return values.isEmpty() ? null : values[0].getValue();
    }

    @isTest
    static void testControllerLoadsAgencySuccessfully() {
        // Create test Agency__c record with valid picklist values
        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Address_Line_1__c = '123 Street',
            Address_Line_2__c = 'Suite 456',
            Cities__c = 'Pristina',
            Country1__c = 'Kosovo',
            Trade_License_Number__c = 'TL123',
            RERA_Number__c = 'RERA456',
            Role__c = 'Agent',
            Company_Email__c = 'test@agency.com',
            Authorized_Signatory_Title__c = 'Manager',
            Passport_Number__c = 'P12345678',
            Nationality__c = getPicklistValue(Agency__c.Nationality__c),
            Country_Code__c = getPicklistValue(Agency__c.Country_Code__c),
            Bank_Account_Name__c = 'Test Agency LLC',
            Bank_Account_Number__c = '1234567890',
            Bank_Branch_Name__c = 'Main Branch',
            Bank_Currency__c = 'EUR',
            Bank_Address__c = 'Bank St. 1',
            Bank_City__c = 'Pristina',
            Bank_Country__c = 'Kosovo',
            IBAN_Number__c = 'XK051212012345678906',
            Beneficiary_Name__c = 'Test Beneficiary',
            Company_Telephone_No__c = '12345678',
            Company_Telephone_No_Country_Code__c = getPicklistValue(Agency__c.Company_Telephone_No_Country_Code__c),
            Actual_Contract_Date__c = Date.today(),
            Company_Phone__c = '98765432',
            Authorized_Signatory_First_Name__c = 'John',
            Authorized_Signatory_Last_Name__c = 'Doe',
            Bank_Name__c = 'Kosovo Bank',
            Operating_Unit__c = 'Unit A'
        );

        insert agency;

        // Instantiate standard controller with test record
        ApexPages.StandardController stdCtrl = new ApexPages.StandardController(agency);

        // Call the controller constructor
        Test.startTest();
        AgencyAgreementPdfController controller = new AgencyAgreementPdfController(stdCtrl);
        Test.stopTest();

        // Verify controller loaded agency
        System.assertNotEquals(null, controller.agency, 'Agency should be loaded');
        System.assertEquals('Test Agency', controller.agency.Name);
    }
@isTest
static void testControllerHandlesMissingAgency() {
    Id fakeAgencyId = 'a03000000000000'; // fake ID for Agency__c

    ApexPages.StandardController stdCtrl = new ApexPages.StandardController(
        new Agency__c(Id = fakeAgencyId)
    );

    Test.startTest();
    AgencyAgreementPdfController controller = new AgencyAgreementPdfController(stdCtrl);
    Test.stopTest();

    List<ApexPages.Message> msgs = ApexPages.getMessages();
    System.assert(!msgs.isEmpty(), 'Expected an error message for missing agency.');
    System.assertEquals(ApexPages.Severity.ERROR, msgs[0].getSeverity());
}
@isTest
static void testTemplateFlagsUsingFormulaDrivenSubtype() {
    Map<String, Schema.RecordTypeInfo> rtMap =
        Agency__c.SObjectType.getDescribe().getRecordTypeInfosByName();

    Id corporateRtId = rtMap.containsKey('Corporate') ? rtMap.get('Corporate').getRecordTypeId() : null;
    Id individualRtId = rtMap.containsKey('Individual') ? rtMap.get('Individual').getRecordTypeId() : null;

    // Corporate - Dubai RERA
    Agency_Onboarding__c onboardCorpDubai = new Agency_Onboarding__c(
        Agency_Sub_Type__c = 'Real Estate Company - Dubai - (RERA Registered)'
    );
    insert onboardCorpDubai;

    Agency__c corpDubai = new Agency__c(
        Name = 'Corp Dubai',
        RecordTypeId = corporateRtId,
        Address_Line_1__c = 'Addr 1',
        Cities__c = 'Dubai',
        Country1__c = 'United Arab Emirates',
        Agency_Onboarding__c = onboardCorpDubai.Id
    );
    insert corpDubai;

    insert new Agency_Employee__c(
        Agent__c = corpDubai.Id,
        First_Name__c = 'John',
        Last_Name__c = 'Doe',
        Role__c = 'Manager',
        Signatory_Email__c = 'john@test.com'
    );

    AgencyAgreementPdfController ctrl1 =
        new AgencyAgreementPdfController(new ApexPages.StandardController(corpDubai));

    System.assertNotEquals(null, ctrl1.primaryEmployee);
    System.assertEquals(System.Label.SamanaSignatureEmail, ctrl1.SignatureEmail);
    System.assertEquals(true, ctrl1.getIsCorporateReraDubai());
    System.assertEquals(false, ctrl1.getIsCorporateOtherEmirate());
    System.assertEquals(false, ctrl1.getIsDefaultCorporateTemplate());

    // Corporate - Other Emirate
    Agency_Onboarding__c onboardCorpOther = new Agency_Onboarding__c(
        Agency_Sub_Type__c = 'Real Estate Company - Other Emirate'
    );
    insert onboardCorpOther;

    Agency__c corpOther = new Agency__c(
        Name = 'Corp Other',
        RecordTypeId = corporateRtId,
        Address_Line_1__c = 'Addr 2',
        Cities__c = 'Sharjah',
        Country1__c = 'United Arab Emirates',
        Agency_Onboarding__c = onboardCorpOther.Id
    );
    insert corpOther;

    AgencyAgreementPdfController ctrl2 =
        new AgencyAgreementPdfController(new ApexPages.StandardController(corpOther));

    System.assertEquals(false, ctrl2.getIsCorporateReraDubai());
    System.assertEquals(true, ctrl2.getIsCorporateOtherEmirate());
    System.assertEquals(false, ctrl2.getIsDefaultCorporateTemplate());

    // Corporate - Default
    Agency_Onboarding__c onboardCorpDefault = new Agency_Onboarding__c(
        Agency_Sub_Type__c = ''
    );
    insert onboardCorpDefault;

    Agency__c corpDefault = new Agency__c(
        Name = 'Corp Default',
        RecordTypeId = corporateRtId,
        Address_Line_1__c = 'Addr 3',
        Cities__c = 'Abu Dhabi',
        Country1__c = 'United Arab Emirates',
        Agency_Onboarding__c = onboardCorpDefault.Id
    );
    insert corpDefault;

    AgencyAgreementPdfController ctrl3 =
        new AgencyAgreementPdfController(new ApexPages.StandardController(corpDefault));

    System.assertEquals(false, ctrl3.getIsCorporateReraDubai());
    System.assertEquals(false, ctrl3.getIsCorporateOtherEmirate());
    System.assertEquals(true, ctrl3.getIsDefaultCorporateTemplate());

    // Individual - UAE Resident
    Agency_Onboarding__c onboardIndUae = new Agency_Onboarding__c(
        Agency_Sub_Type__c = 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)'
    );
    insert onboardIndUae;

    Agency__c indUae = new Agency__c(
        Name = 'Ind UAE',
        RecordTypeId = individualRtId,
        Address_Line_1__c = 'Addr 4',
        Cities__c = 'Dubai',
        Country1__c = 'United Arab Emirates',
        Agency_Onboarding__c = onboardIndUae.Id
    );
    insert indUae;

    AgencyAgreementPdfController ctrl4 =
        new AgencyAgreementPdfController(new ApexPages.StandardController(indUae));

    System.assertEquals(true, ctrl4.getIsIndividualUaeResident());
    System.assertEquals(false, ctrl4.getIsIndividualInternational());
    System.assertEquals(false, ctrl4.getIsDefaultIndividualTemplate());

    // Individual - International
    Agency_Onboarding__c onboardIndIntl = new Agency_Onboarding__c(
        Agency_Sub_Type__c = 'INDIVIDUAL INTERNATIONAL'
    );
    insert onboardIndIntl;

    Agency__c indIntl = new Agency__c(
        Name = 'Ind Intl',
        RecordTypeId = individualRtId,
        Address_Line_1__c = 'Addr 5',
        Cities__c = 'London',
        Country1__c = 'United Kingdom',
        Agency_Onboarding__c = onboardIndIntl.Id
    );
    insert indIntl;

    AgencyAgreementPdfController ctrl5 =
        new AgencyAgreementPdfController(new ApexPages.StandardController(indIntl));

    System.assertEquals(false, ctrl5.getIsIndividualUaeResident());
    System.assertEquals(true, ctrl5.getIsIndividualInternational());
    System.assertEquals(false, ctrl5.getIsDefaultIndividualTemplate());

    // Individual - Default
    Agency_Onboarding__c onboardIndDefault = new Agency_Onboarding__c(
        Agency_Sub_Type__c = ''
    );
    insert onboardIndDefault;

    Agency__c indDefault = new Agency__c(
        Name = 'Ind Default',
        RecordTypeId = individualRtId,
        Address_Line_1__c = 'Addr 6',
        Cities__c = 'Muscat',
        Country1__c = 'Oman',
        Agency_Onboarding__c = onboardIndDefault.Id
    );
    insert indDefault;

    AgencyAgreementPdfController ctrl6 =
        new AgencyAgreementPdfController(new ApexPages.StandardController(indDefault));

    System.assertEquals(false, ctrl6.getIsIndividualUaeResident());
    System.assertEquals(false, ctrl6.getIsIndividualInternational());
    System.assertEquals(true, ctrl6.getIsDefaultIndividualTemplate());
}

}