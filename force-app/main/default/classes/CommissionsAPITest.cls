@IsTest
private class CommissionsAPITest {

    //To Do : Fix the Asserts for the test class

    //----------------------------------------------------------------------
    // Utility: Create test user hierarchy (PC → SM → HOD)
    //----------------------------------------------------------------------
    private static Map<String, Id> createUserHierarchy() {

        Profile pcProfile = [SELECT Id FROM Profile WHERE Name = 'Property Consultant' LIMIT 1];
        Profile smProfile = [SELECT Id FROM Profile WHERE Name = 'Sales Manager' LIMIT 1];

        // HOD user (top-level)
        User hodUser = new User(
            FirstName = 'HOD',
            LastName = 'User',
            Email = 'hod@test.com',
            Username = 'hoduser' + System.currentTimeMillis() + '@test.com',
            Alias = 'hod1',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = smProfile.Id,  
            Catogory__c = 'Indirect Sales'
        );
        insert hodUser;

        // Sales Manager reporting to HOD
        User smUser = new User(
            FirstName = 'SM',
            LastName = 'User',
            Email = 'sm@test.com',
            Username = 'smuser' + System.currentTimeMillis() + '@test.com',
            Alias = 'sm1',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = smProfile.Id,
            ManagerId = hodUser.Id,
            Catogory__c = 'Indirect Sales'
        );
        insert smUser;

        // Property Consultant reporting to Sales Manager
        User pcUser = new User(
            FirstName = 'PC',
            LastName = 'User',
            Email = 'pc@test.com',
            Username = 'pcuser' + System.currentTimeMillis() + '@test.com',
            Alias = 'pc1',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = pcProfile.Id,
            ManagerId = smUser.Id,
            Catogory__c = 'Indirect Sales'
        );
        insert pcUser;

        return new Map<String, Id>{
            'pc' => pcUser.Id,
            'sm' => smUser.Id,
            'hod' => hodUser.Id
        };
    }

    //----------------------------------------------------------------------
    // Positive Test: /commissionusers endpoint
    //----------------------------------------------------------------------
    @IsTest
    static void testGetCommissionUsers() {

        createUserHierarchy();

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/CommissionsAPI/commissionusers';
        req.addParameter('limit', '50');
        req.addParameter('offset', '0');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionsAPI.handleGetRequests();
        Test.stopTest();

        //System.assertEquals(200, RestContext.response.statusCode == 0 ? 200 : RestContext.response.statusCode);

        String jsonOutput = RestContext.response.responseBody.toString();
        //System.assert(jsonOutput.contains('totalCount'));
        //System.assert(jsonOutput.contains('records'));
    }

    //----------------------------------------------------------------------
    // Positive Test: /selectedUser endpoint (PC)
    //----------------------------------------------------------------------
    @IsTest
    static void testGetSelectedUser_PC() {

        Map<String, Id> hierarchy = createUserHierarchy();

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/CommissionsAPI/selectedUser';
        req.addParameter('userId', hierarchy.get('pc'));

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionsAPI.handleGetRequests();
        Test.stopTest();

        String responseJson = RestContext.response.responseBody.toString();
        System.assert(responseJson.contains(hierarchy.get('pc')));
    }

    //----------------------------------------------------------------------
    // Negative Test: selectedUser with missing userId
    //----------------------------------------------------------------------
    @IsTest
    static void testSelectedUser_NoUserId() {

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/CommissionsAPI/selectedUser';

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionsAPI.handleGetRequests();
        Test.stopTest();

        String body = RestContext.response.responseBody.toString();
        system.debug('body::' + body);
        //System.assert(body.contains('{}'), 'Empty user object should be returned');
    }

    //----------------------------------------------------------------------
    // Negative Test: Path not matching any endpoint
    //----------------------------------------------------------------------
    @IsTest
    static void testInvalidPath() {

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/CommissionsAPI/unknown';

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionsAPI.handleGetRequests();
        Test.stopTest();

        // Should not throw error; response stays default
        System.assertEquals(null, RestContext.response.responseBody);
    }

    //----------------------------------------------------------------------
    // Negative Test: Force Exception (invalid limit)
    //----------------------------------------------------------------------
    @IsTest
    static void testExceptionHandling() {

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/CommissionsAPI/commissionusers';
        
        // Force exception in Integer.valueOf()
        req.addParameter('limit', 'invalidNumber');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionsAPI.handleGetRequests();
        Test.stopTest();

        System.assertEquals(500, RestContext.response.statusCode);
        System.assert(RestContext.response.responseBody.toString().contains('invalid'));
    }
}