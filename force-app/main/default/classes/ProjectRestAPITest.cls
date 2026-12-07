@isTest
public class ProjectRestAPITest {
	@isTest
    public static void testCreateProject() {
        Operating_Units__c unit1 = new Operating_Units__c(Name = 'Unit1', Business_Unit_Id__c = 'BU001', Legal_Entity_Id__c = 'LegalEntity1');
        insert unit1;

        Project__c project1 = new Project__c(Name = 'Test Project 1', OracleProjectId__c = 'Oracle123', Project_Code__c = 'TP001');
        insert project1;

        String requestBody = '[{' +
            '"SalesforceProjectId": "' + project1.Id + '",' +
            '"OracleProjectId": "Oracle123",' +
            '"projectStartDate": "2024-01-01",' +
            '"projectEndDate": "2024-12-31",' +
            '"propertyStatus": "Active",' +
            '"projectCode": "TP001",' +
            '"projectNameArabic": "اسم المشروع",' +
            '"projectName": "Test Project 1",' +
            '"sfbuid": "' + unit1.Id + '",' +
            '"businessUnitId": "BU001",' +
            '"businessUnit": "Unit1",' +
            '"legalEntityId": "LegalEntity1",' +
            '"legalEntity": "Legal Entity 1"}]';

        // Mock the RestRequest and RestResponse
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        Test.startTest();
        
        ProjectRestAPI.createProject();

        Test.stopTest();

        Project__c updatedProject = [SELECT Id, Name, OracleProjectId__c, Project_Code__c FROM Project__c WHERE OracleProjectId__c = 'Oracle123' LIMIT 1];
        System.assertNotEquals(null, updatedProject, 'Project should be created or updated');
        System.assertEquals('Test Project 1', updatedProject.Name, 'Project name should match');
        System.assertEquals('Oracle123', updatedProject.OracleProjectId__c, 'Oracle Project ID should match');
        System.assertEquals('TP001', updatedProject.Project_Code__c, 'Project code should match');

        String responseBody = res.responseBody.toString();
        System.debug('Response Body: ' + responseBody);
    }
    @isTest
    public static void testCreateProjectWithMissingParameters() {
        String requestBody = '[{' +
            '"SalesforceProjectId": "001xx000003zGeqAAE",' +
            '"OracleProjectId": "Oracle123",' +
            '"projectStartDate": "2024-01-01",' +
            '"projectEndDate": "2024-12-31",' +
            '"propertyStatus": "Active",' +
            '"projectCode": "TP002",' +
            '"projectNameArabic": "اسم المشروع",' +
            '"projectName": "Test Project 2",' +
            '"sfbuid": "NonExistentSFBUID",' +
            '"businessUnitId": "BU002",' +
            '"businessUnit": "Unit2",' +
            '"legalEntityId": "LegalEntity2",' +
            '"legalEntity": "Legal Entity 2"}]';

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        Test.startTest();

        ProjectRestAPI.createProject();

        Test.stopTest();

        String responseBody = res.responseBody.toString();
        System.debug('Response Body: ' + responseBody);
        System.assert(responseBody.contains('Failure'), 'Response should contain Failure');
    }
}