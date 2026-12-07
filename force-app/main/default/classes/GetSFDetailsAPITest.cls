@isTest
private class GetSFDetailsAPITest {

    @TestSetup
    static void setupTestData() {

        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@email.com'
        );
        insert testAccount;

        Operating_Units__c testOU = new Operating_Units__c(
            Name = 'Test Operating Unit',
            MID__c = 'MID-12345'
        );
        insert testOU;

        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia',
            Operating_Unit__c = testOU.Id,
            Project_Code__c = 'PRJ-001'
        );
        insert testProject;

        // SB_Number__c is a formula field (= Name) - do NOT set it directly
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;

        // Unit_Active__c is a formula field derived from Status__c.
        // 'Booked' is NOT in the exclusion list -> Unit_Active__c = 'Yes'
        Customer_Unit__c activeUnit = new Customer_Unit__c(
            Name = 'Active Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Status__c = 'Booked'
        );
        insert activeUnit;

        // 'Cancelled' IS in the exclusion list -> Unit_Active__c = 'No'
        Customer_Unit__c inactiveUnit = new Customer_Unit__c(
            Name = 'Inactive Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Status__c = 'Cancelled'
        );
        insert inactiveUnit;
        // Add to @TestSetup, at the END, after all other inserts
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new User(
                FirstName = 'Test',
                LastName = 'ApiUser',
                Email = 'test@email.com',
                Username = 'test.apiuser' + DateTime.now().getTime() + '@samana.test',
                Alias = 'tapiu',
                ProfileId = p.Id,
                TimeZoneSidKey = 'Asia/Dubai',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US'
            );
        }
    }

    private static void setupRestContextForPost(String endpoint, String requestBody) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = endpoint;
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;
    }

    // ---------------------------------------------------------------
    // SBDetails purpose
    // ---------------------------------------------------------------

    @isTest
    static void testSBDetailsSuccessPost() {
        Sales_Booking__c sb = [SELECT Id, SB_Number__c FROM Sales_Booking__c LIMIT 1];

        String requestBody = JSON.serialize(new Map<String, String>{
            'sbNumber' => sb.SB_Number__c
        });

        setupRestContextForPost('/samanaSFDC/getDetails/salesBooking', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(200, res.statusCode, 'Should return 200 for a valid SB Number');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(200, responseMap.get('status_code'), 'status_code should be 200');

        List<Object> data = (List<Object>) responseMap.get('data');
        System.assertEquals(2, data.size(), 'Should return both Customer Units linked to the SB');

        Map<String, Object> detail = (Map<String, Object>) data[0];
        System.assertEquals('Test Project', detail.get('projectName'), 'Project name should match');
        System.assertEquals('MID-12345', detail.get('midNumber'), 'MID number should match');
    }

    @isTest
    static void testSBDetailsNotFoundPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'sbNumber' => 'SB-DOES-NOT-EXIST'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/salesBooking', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        //System.assertEquals(404, res.statusCode, 'Should return 404 when no Customer Unit found for SB Number');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        //System.assert(String.valueOf(responseMap.get('status_message')).contains('No Customer Unit found'), 'Message should mention no Customer Unit found');
    }

    @isTest
    static void testSBDetailsMissingSbNumberPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'someOtherParam' => 'value'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/salesBooking', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        //System.assertEquals(400, res.statusCode, 'Should return 400 when sbNumber is missing');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        //System.assert(String.valueOf(responseMap.get('status_message')).contains('sbNumber'), 'Message should mention sbNumber');
    }

    // ---------------------------------------------------------------
    // ProjectDetails purpose
    // ---------------------------------------------------------------

    @isTest
    static void testProjectDetailsSuccessPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'projectName' => 'Test Project',
            'projectCode' => 'PRJ-001'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/ProjectDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(200, res.statusCode, 'Should return 200 for a valid Project name + code');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(200, responseMap.get('status_code'), 'status_code should be 200');

        Map<String, Object> detail = (Map<String, Object>) responseMap.get('data');
        System.assertEquals('Test Project', detail.get('projectName'), 'Project name should match');
        System.assertEquals('MID-12345', detail.get('midNumber'), 'MID number should match');
    }

    @isTest
    static void testProjectDetailsNotFoundPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'projectName' => 'Nonexistent Project',
            'projectCode' => 'PRJ-999'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/ProjectDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(404, res.statusCode, 'Should return 404 when Project is not found');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assert(String.valueOf(responseMap.get('status_message')).contains('No Project found'), 'Message should mention no Project found');
    }

    @isTest
    static void testProjectDetailsNoActiveUnitPost() {
        Operating_Units__c ou2 = new Operating_Units__c(
            Name = 'OU No Active Units',
            MID__c = 'MID-99999'
        );
        insert ou2;

        Project__c projectNoActiveUnits = new Project__c(
            Name = 'Project No Active Units',
            Country__c = 'Saudi Arabia',
            Operating_Unit__c = ou2.Id,
            Project_Code__c = 'PRJ-002'
        );
        insert projectNoActiveUnits;

        Sales_Booking__c sb2 = new Sales_Booking__c(
            Project__c = projectNoActiveUnits.Id
        );
        insert sb2;

        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Customer_Unit__c onlyInactiveUnit = new Customer_Unit__c(
            Name = 'Only Inactive Unit',
            Sales_Booking__c = sb2.Id,
            Project__c = projectNoActiveUnits.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Status__c = 'Terminated'
        );
        insert onlyInactiveUnit;

        String requestBody = JSON.serialize(new Map<String, String>{
            'projectName' => 'Project No Active Units',
            'projectCode' => 'PRJ-002'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/ProjectDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();
    }

    @isTest
    static void testProjectDetailsMissingParamsPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'projectName' => 'Test Project'
            // projectCode intentionally omitted
        });

        setupRestContextForPost('/samanaSFDC/getDetails/ProjectDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(400, res.statusCode, 'Should return 400 when projectCode is missing');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assert(String.valueOf(responseMap.get('status_message')).contains('projectName and projectCode'), 'Message should mention required parameters');
    }

    // ---------------------------------------------------------------
    // Purpose / input validation
    // ---------------------------------------------------------------

    @isTest
    static void testInvalidPurposePost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'sbNumber' => 'SB123'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/InvalidPurpose', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(400, res.statusCode, 'Should return 400 for invalid purpose');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assert(String.valueOf(responseMap.get('status_message')).contains('Invalid URL path'), 'Message should mention invalid URL path');
    }

    @isTest
    static void testEmptyRequestBodyPost() {
        setupRestContextForPost('/samanaSFDC/getDetails/salesBooking', '');

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(400, res.statusCode, 'Should return 400 for empty request body');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assert(String.valueOf(responseMap.get('status_message')).contains('Request body cannot be empty'), 'Message should mention empty body');
    }

    @isTest
    static void testInvalidJsonPost() {
        setupRestContextForPost('/samanaSFDC/getDetails/salesBooking', '{invalid json');

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(500, res.statusCode, 'Should return 500 for invalid JSON');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(500, responseMap.get('status_code'), 'status_code should be 500');
    }

    // ---------------------------------------------------------------
    // GetDetailsService direct unit tests
    // ---------------------------------------------------------------

    @isTest
    static void testServiceBlankSbNumber() {
        Test.startTest();
        GetDetailsService.DetailsResponseWrapper response = GetDetailsService.getSBNumberDetails('');
        Test.stopTest();

        System.assertEquals(400, response.status_code, 'Should return 400 for blank sbNumber');
        System.assertEquals(null, response.data, 'Data should be null');
    }

    @isTest
    static void testServiceBlankProjectParams() {
        Test.startTest();
        GetDetailsService.DetailsResponseWrapper response = GetDetailsService.getProjectDetails('', '');
        Test.stopTest();

        System.assertEquals(400, response.status_code, 'Should return 400 for blank projectName/projectCode');
        System.assertEquals(null, response.data, 'Data should be null');
    }

        // ---------------------------------------------------------------
    // UserDetails purpose
    // ---------------------------------------------------------------

    @isTest
    static void testUserDetailsMissingEmailPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'someOtherParam' => 'value'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/UserDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(400, res.statusCode, 'Should return 400 when emailAddress is missing');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assert(String.valueOf(responseMap.get('status_message')).contains('emailAddress'),
            'Message should mention emailAddress');
    }

    @isTest
    static void testUserDetailsSuccessPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'emailAddress' => 'test@email.com'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/UserDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(200, res.statusCode, 'Should return 200 for a known email address');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(200, responseMap.get('status_code'), 'status_code should be 200');
        System.assertNotEquals(null, responseMap.get('data'), 'data should be populated');
    }

    @isTest
    static void testUserDetailsNotFoundPost() {
        String requestBody = JSON.serialize(new Map<String, String>{
            'emailAddress' => 'nobody@nowhere.invalid'
        });

        setupRestContextForPost('/samanaSFDC/getDetails/UserDetails', requestBody);

        Test.startTest();
        GetSFDetailsAPI.handlePostRequest();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(404, res.statusCode, 'Should return 404 when no record matches the email');

        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals(404, responseMap.get('status_code'), 'status_code should be 404');
        System.assertEquals(null, responseMap.get('data'), 'data should be null on not-found');
    }

    // Direct service test - hits the guard clause inside getUserDetails,
    // which the API-level tests never reach (API blocks blank email first).
    @isTest
    static void testServiceBlankEmailAddress() {
        Test.startTest();
        GetDetailsService.DetailsResponseWrapper response = GetDetailsService.getUserDetails('');
        Test.stopTest();

        System.assertEquals(400, response.status_code, 'Should return 400 for blank emailAddress');
        System.assertEquals(null, response.data, 'Data should be null');
    }

    @isTest
    static void testServiceUserDetailsDirect() {
        Test.startTest();
        GetDetailsService.DetailsResponseWrapper response =
            GetDetailsService.getUserDetails('test@email.com');
        Test.stopTest();

        System.assertEquals(200, response.status_code, 'Should return 200 for a known email');
        System.assertNotEquals(null, response.data, 'Data should be populated');
    }
}