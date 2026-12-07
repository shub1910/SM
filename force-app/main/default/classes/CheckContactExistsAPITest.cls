@isTest
private class CheckContactExistsAPITest {

    @testSetup
    static void setupData() {

        // Create required master record for Agent__c lookup
        Agency__c agency = new Agency__c(
            Name = 'Test Agency'
        );
        insert agency;

        // Insert Agency Employee record
        Agency_Employee__c emp = new Agency_Employee__c(
            Agent__c = agency.Id,
            Email__c = 'employee@test.com',
            Mobile_Number__c = '9999999999',
            Signatory_Mobile__c = '9999999999'
        );
        insert emp;

        // Insert Agency Onboarding record
          Agency_Onboarding__c onboard = new Agency_Onboarding__c(
            Signatory_Email1__c = 'multi@test.com',
            Signatory_Email__c = 'signatory@test.com',
            Company_Email__c = 'company@test.com',
            Email__c = 'emailfield@test.com',
            Company_Alternate_Email_2__c = 'alt2@test.com',
            Company_Alternate_Email_1__c = 'alt1@test.com',
            Alternate_Email__c = 'alternate@test.com',
            Phone__c = '8888888888'
        );
        insert onboard;
    }

    private static void setRequest(String contactdetail, String type) {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/CheckContactDetails';
        req.httpMethod = 'GET';
        req.params.put('contactdetail', contactdetail);
        req.params.put('type', type);
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    @isTest
    static void testEmailFound() {
        setRequest('employee@test.com', 'email');
        Test.startTest();
        CheckContactExistsAPI.checkContactExists();
        Test.stopTest();

        System.assert(RestContext.response.responseBody.toString().contains('"isEmailExists":true'));
    }
    @isTest
    static void testEmailFoundFromAlternateFields() {
        setRequest('alt1@test.com', 'email');
        Test.startTest();
        CheckContactExistsAPI.checkContactExists();
        Test.stopTest();

        System.assert(RestContext.response.responseBody.toString().contains('"isEmailExists":true'));
    }
    @isTest
    static void testPhoneFound() {
        setRequest('8888888888', 'phone');
        Test.startTest();
        CheckContactExistsAPI.checkContactExists();
        Test.stopTest();

        System.assert(RestContext.response.responseBody.toString().contains('"isPhoneExists":true'));
    }

    @isTest
    static void testInvalidType() {
        setRequest('employee@test.com', 'wrongType');
        Test.startTest();
        CheckContactExistsAPI.checkContactExists();
        Test.stopTest();

        System.assert(RestContext.response.responseBody.toString().contains('Invalid type'));
    }

    @isTest
    static void testMissingParameters() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/CheckContactDetails';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CheckContactExistsAPI.checkContactExists();
        Test.stopTest();

        System.assert(RestContext.response.responseBody.toString().contains('Both contactdetail and type are required'));
    }
}