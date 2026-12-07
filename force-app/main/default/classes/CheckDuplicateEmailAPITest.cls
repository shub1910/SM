@isTest
private class CheckDuplicateEmailAPITest {

    @isTest
    static void testDuplicateEmailFound() {
        String testEmail = 'duplicate@test.com';
        Agency_Onboarding__c record = new Agency_Onboarding__c(Email__c = testEmail);
        insert record;

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestUri = '/services/apexrest/api/CheckDuplicateEmail/';
        req.httpMethod = 'GET';
        req.addParameter('email', testEmail);
        RestContext.request = req;
        RestContext.response = res;

        CheckDuplicateEmailAPI.DuplicateEmailResponse response = CheckDuplicateEmailAPI.checkDuplicateEmail();

        System.assertEquals(true, response.isDuplicate, 'Should return true for duplicate email');
        System.assertEquals('Duplicate email found.', response.message);
    }

    @isTest
    static void testEmailIsUnique() {
        String uniqueEmail = 'unique@test.com';

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestUri = '/services/apexrest/api/CheckDuplicateEmail/';
        req.httpMethod = 'GET';
        req.addParameter('email', uniqueEmail);
        RestContext.request = req;
        RestContext.response = res;

        CheckDuplicateEmailAPI.DuplicateEmailResponse response = CheckDuplicateEmailAPI.checkDuplicateEmail();

        System.assertEquals(false, response.isDuplicate, 'Should return false for unique email');
        System.assertEquals('Email is unique.', response.message);
    }

    @isTest
    static void testMissingEmailParam() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestUri = '/services/apexrest/api/CheckDuplicateEmail/';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = res;

        CheckDuplicateEmailAPI.DuplicateEmailResponse response = CheckDuplicateEmailAPI.checkDuplicateEmail();

        System.assertEquals(false, response.isDuplicate, 'Should return false if email is not provided');
        System.assertEquals('Email parameter is required.', response.message);
    }
}