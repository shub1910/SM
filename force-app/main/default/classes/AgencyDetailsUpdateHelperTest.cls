@isTest
private class AgencyDetailsUpdateHelperTest {

    // Utility method to get a valid picklist value dynamically
    private static String getValidPicklistValue(Schema.SObjectField fieldRef) {
        List<Schema.PicklistEntry> entries = fieldRef.getDescribe().getPicklistValues();
        return (entries.isEmpty() ? null : entries[0].getValue());
    }

    // Utility method to create Agency and related Employee records
    private static Agency__c createAgency(String tradeLicense, String email, String passport, String status) {
        String validStatus = getValidPicklistValue(Agency__c.Status__c);
        Agency__c ag = new Agency__c(
            Name = 'Test Agency ' + tradeLicense,
            Trade_License_Number__c = tradeLicense,
            Company_Email__c = email,
            Passport_Number__c = passport,
            Status__c = validStatus
        );
        insert ag;
        return ag;
    }

    private static Agency_Employee__c createAgencyEmployee(Agency__c agency) {
        Agency_Employee__c emp = new Agency_Employee__c(
            Agent__c = agency.Id
        );
        insert emp;
        return emp;
    }

    private static Agency_Onboarding__c createOnboarding(String license, String status) {
        String validStatus = getValidPicklistValue(Agency_Onboarding__c.Status__c);
        Agency_Onboarding__c ob = new Agency_Onboarding__c(
            Trade_License_Number__c = license,
            Status__c = validStatus
        );
        insert ob;
        return ob;
    }

    // Test checkAgencyDetails()
    @isTest static void test_checkAgencyDetails_duplicateFound() {
        Agency__c ag = createAgency('TL123', 'abc@test.com', 'P123', 'Active');
        Agency_Employee__c emp = createAgencyEmployee(ag);

        Test.startTest();
        Map<String, Object> result = AgencyDetailsUpdateHelper.checkAgencyDetails('TL123', 'abc@test.com', 'P123');
        Test.stopTest();

        System.assertEquals(false, result.get('validation'));
        System.assert(result.containsKey('Key'));
    }

    @isTest static void test_checkAgencyDetails_noDuplicate() {
        Test.startTest();
        Map<String, Object> result = AgencyDetailsUpdateHelper.checkAgencyDetails('NON_EXIST', 'no@test.com', 'NP123');
        Test.stopTest();
        System.assertEquals(true, result.get('validation'));
    }

    @isTest static void test_checkAgencyDetails_blankInputs() {
        Test.startTest();
        Map<String, Object> result = AgencyDetailsUpdateHelper.checkAgencyDetails('', '', '');
        Test.stopTest();
        System.assertEquals(false, result.get('validation'));
    }

    // Test checkBankDetails()
    @isTest static void test_checkBankDetails_valid() {
        Agency__c ag = createAgency('TL001', 'bank@test.com', 'PASS1', 'Active');

        Test.startTest();
        List<Agency__c> res = AgencyDetailsUpdateHelper.checkBankDetails('TL001', 'bank@test.com');
        Test.stopTest();
        System.assert(!res.isEmpty());
    }

    @isTest static void test_checkBankDetails_invalid() {
        try {
            AgencyDetailsUpdateHelper.checkBankDetails('XTL', 'xyz@test.com');
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('No Trade License'));
        }
    }

    @isTest static void test_checkBankDetails_blankInputs() {
        try {
            AgencyDetailsUpdateHelper.checkBankDetails('', '');
            System.assert(false);
        } catch (Exception e) {
            System.assert(e.getMessage().contains('cannot be null'));
        }
    }

    // Test checkAgencyEmployee()
    @isTest static void test_checkAgencyEmployee_valid() {
        Agency__c ag = createAgency('TL002', 'em@test.com', 'PS002', 'Active');
        Agency_Employee__c emp = createAgencyEmployee(ag);

        Test.startTest();
        List<Agency_Employee__c> res = AgencyDetailsUpdateHelper.checkAgencyEmployee(emp.Id, ag.Id);
        Test.stopTest();
        System.assertEquals(1, res.size());
    }

    @isTest static void test_checkAgencyEmployee_invalid() {
        Agency__c ag = createAgency('TL003', 'wrong@test.com', 'PS003', 'Active');
        Agency_Employee__c emp = createAgencyEmployee(ag);
        try {
            AgencyDetailsUpdateHelper.checkAgencyEmployee(emp.Id, '001000000000000AAA');
            System.assert(false);
        } catch (Exception e) {
            System.assert(e.getMessage().contains('does not belong'));
        }
    }

    @isTest static void test_checkAgencyEmployee_blankId() {
        try {
            AgencyDetailsUpdateHelper.checkAgencyEmployee('', '001000000000000AAA');
            System.assert(false);
        } catch (Exception e) {
            System.assert(e.getMessage().contains('cannot be null'));
        }
    }

    // Test checkDuplicates()
    @isTest static void test_checkDuplicates_duplicateFound() {
        createOnboarding('TL004', 'Pending');
        try {
            AgencyDetailsUpdateHelper.checkDuplicates('TL004');
            System.assert(false);
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Duplicate'));
        }
    }

    @isTest static void test_checkDuplicates_noDuplicate() {
        Test.startTest();
        List<Agency_Onboarding__c> onboardingList = AgencyDetailsUpdateHelper.checkDuplicates('NEW004');
        Test.stopTest();
        System.assertEquals(0, onboardingList.size());
    }

    // Test getDocuments()
    @isTest static void test_getDocuments_withDocs() {
        Agency__c ag = createAgency('TL005', 'docs@test.com', 'PS005', 'Active');

        Blob body = Blob.valueOf('test data');
        ContentVersion cv = new ContentVersion(
            Title = 'testdoc',
            PathOnClient = 'testdoc.txt',
            VersionData = body
        );
        insert cv;

        Id docId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = docId,
            LinkedEntityId = ag.Id,
            ShareType = 'V'
        );
        insert cdl;

        Test.startTest();
        Map<Id, List<AgencyDetailsUpdateHelper.MarketingDocuments>> docs = AgencyDetailsUpdateHelper.getDocuments(new Set<Id>{ag.Id});
        Test.stopTest();

        System.assert(!docs.isEmpty(), 'Expected documents');
        System.assertEquals(ag.Id, docs.keySet().iterator().next());
    }

    @isTest static void test_getDocuments_emptyAndNull() {
        Map<Id, List<AgencyDetailsUpdateHelper.MarketingDocuments>> result1 = AgencyDetailsUpdateHelper.getDocuments(new Set<Id>());
        System.assert(result1.isEmpty());

        Map<Id, List<AgencyDetailsUpdateHelper.MarketingDocuments>> result2 = AgencyDetailsUpdateHelper.getDocuments(null);
        System.assert(result2.isEmpty());
    }

    // Test insertMultiplePartners()
    @isTest static void test_insertMultiplePartners() {
        Agency_Onboarding__c onboarding = createOnboarding('TL006', 'Pending');

        List<AgencyAPI.AgencyPartnerWrapper> wrapperList = new List<AgencyAPI.AgencyPartnerWrapper>();
        AgencyAPI.AgencyPartnerWrapper wrap = new AgencyAPI.AgencyPartnerWrapper();
        wrap.First_Name = 'John';
        wrap.Last_Name = 'Doe';
        wrap.Nationality = 'Indian';
        wrap.Phone = '9876543210';
        wrap.Signatory_Email = 'john@test.com';
        wrap.Country_Code = '+91';
        wrap.Role = 'Manager';
        wrap.Passport = 'P9876';
        wrap.Designation = 'Director';
        wrap.Broker_RERA_Registration_No = 'RERA123';
        wrap.Broker_RERA_Registration_Exp_Date = System.today().addYears(1);
        wrap.EID_Expiry_Date = System.today().addYears(2);
        wrapperList.add(wrap);

        Test.startTest();
        List<Agency_Partner__c> inserted = AgencyDetailsUpdateHelper.insertMultiplePartners(onboarding.Id, wrapperList);
        Test.stopTest();
        System.assert(!inserted.isEmpty(), 'Partner should be inserted');
    }

    @isTest static void test_insertMultiplePartners_emptyList() {
        List<Agency_Partner__c> res = AgencyDetailsUpdateHelper.insertMultiplePartners(null, new List<AgencyAPI.AgencyPartnerWrapper>());
        System.assert(res.isEmpty());
    }

    // Test attachment creation
    @isTest static void test_handleAttachments() {
        Agency__c ag = createAgency('TL007', 'file@test.com', 'PS007', 'Active');
        String base64 = EncodingUtil.base64Encode(Blob.valueOf('dummy'));
        String docId = AgencyDetailsUpdateHelper.handleAttachments(base64, 'testfile.txt', 'TypeA', ag.Id);
        System.assertNotEquals(null, docId);
    }

    @isTest static void test_createContentVersion_and_LinkFailures() {
        ContentVersion cv = AgencyDetailsUpdateHelper.createContentVersion(
            EncodingUtil.base64Encode(Blob.valueOf('data')), 'sample.txt', 'DocType'
        );
        System.assertNotEquals(null, cv.Id);

        ContentDocumentLink link = AgencyDetailsUpdateHelper.createContentLink(cv.Id, null);
        System.assertEquals(null, link);
    }
}