@isTest
private class ProjectUnitPreferencesAPITest {

    // Helper method to create test data
    private static Id createTestData() {
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        EOI__c eoi = new EOI__c(Project__c = project.Id);
        insert eoi;

        insert new List<Unit_Preference__c>{
            new Unit_Preference__c(EOI__c = eoi.Id, No_Of_Units__c = 2, EOI_Amount__c = 40000),
            new Unit_Preference__c(EOI__c = eoi.Id, No_Of_Units__c = 3, EOI_Amount__c = 50000)
        };
        return project.Id;
    }

    @isTest
    static void testMissingProjectId() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/getUnitPreferences/';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        ProjectUnitPreferencesAPI.getUnitPreferencesFromProject();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
        System.assert(RestContext.response.responseBody.toString().contains('Missing search projectId'));
    }

    @isTest
    static void testNoMatchingUnitPreferences() {
        // Create data so the project exists but doesn't match query
        Id validProjectId = createTestData();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/getUnitPreferences/';
        req.httpMethod = 'GET';
        req.params.put('projectId', 'a123FakeProjectId'); // Invalid project ID
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        ProjectUnitPreferencesAPI.getUnitPreferencesFromProject();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode);
    }

    @isTest
    static void testSuccessfulResponse() {
        Id projectId = createTestData();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/getUnitPreferences/';
        req.httpMethod = 'GET';
        req.params.put('projectId', projectId);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        ProjectUnitPreferencesAPI.getUnitPreferencesFromProject();
        Test.stopTest();

        RestResponse res = RestContext.response;
        System.assertEquals(200, res.statusCode);
    }
}