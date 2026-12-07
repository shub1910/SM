@isTest
private class CheckDuplicatePhoneAPITest {
    
    @isTest
    static void testDuplicatePhoneExists() {
        Agency_Onboarding__c onboarding = new Agency_Onboarding__c(
            Company_Phone__c = '9999999999'
        );
        insert onboarding;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator()); 

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckDuplicatePhone/';
        req.httpMethod = 'GET';
        req.addParameter('phone', '9999999999');
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        CheckDuplicatePhoneAPI.DuplicatePhoneResponse response = CheckDuplicatePhoneAPI.checkDuplicatePhone();
        System.assertEquals(true, response.isDuplicate, 'Phone should be marked as duplicate');
        System.assertEquals('Duplicate phone number found.', response.message);
    }

    @isTest
    static void testPhoneDoesNotExist() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckDuplicatePhone/';
        req.httpMethod = 'GET';
        req.addParameter('phone', '1234567890'); 
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        CheckDuplicatePhoneAPI.DuplicatePhoneResponse response = CheckDuplicatePhoneAPI.checkDuplicatePhone();
        System.assertEquals(false, response.isDuplicate, 'Phone should be marked as unique');
        System.assertEquals('Phone number is unique.', response.message);
    }

    @isTest
    static void testBlankPhoneParam() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckDuplicatePhone/';
        req.httpMethod = 'GET';
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        CheckDuplicatePhoneAPI.DuplicatePhoneResponse response = CheckDuplicatePhoneAPI.checkDuplicatePhone();
        System.assertEquals(false, response.isDuplicate, 'Should not be duplicate for blank input');
        System.assertEquals('Phone parameter is required.', response.message);
    }

    @isTest
    static void testExceptionHandling() {
        RestContext.request = null;
        RestContext.response = new RestResponse();

        CheckDuplicatePhoneAPI.DuplicatePhoneResponse response = CheckDuplicatePhoneAPI.checkDuplicatePhone();
        System.assertEquals(false, response.isDuplicate, 'Should handle exception gracefully');
        System.assert(response.message.startsWith('Error:'), 'Message should begin with Error:');
    }
}