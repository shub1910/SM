@isTest
private class UpdateAgentStatusAPITest {

    @isTest static void testUpdateAgentStatusSuccess() {
        // Create an Agent record (Master record for the master-detail relationship)
        Agency__c agencyRecord = new Agency__c(
            Name = 'Test Agency'
        );
         insert agencyRecord;

        // Create a test agency employee record with the master-detail relationship to Agent__c
         Agency_Employee__c agentEmployee = new Agency_Employee__c(
            Signatory_Email__c = 'testagent@example.com',
            Status__c = 'Active',
            Agent__c = agencyRecord.Id  // Use the Id of the created Agency record (Master)
        );
        insert agentEmployee;

        // Create the request body for the API
        String requestBody = '{"email": "testagent@example.com", "status": "Inactive"}';

        // Start test context
        Test.startTest();

        // Simulate the REST request
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/UpdateAgentStatus/';
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;

        // Call the API
        UpdateAgentStatusAPI.AgentStatusUpdateResponse response = UpdateAgentStatusAPI.updateAgentStatus();

        Test.stopTest();

        // Verify that the agent's status was updated in the database
        agentEmployee = [SELECT Status__c,Agent__c FROM Agency_Employee__c WHERE Id = :agentEmployee.Id];
        System.assertEquals('Inactive', agentEmployee.Status__c, 'The agentEmployee status should be Inactive.');
    }

    @isTest static void testUpdateAgentStatusInvalidEmail() {
        // Create the request body with an invalid email
        String requestBody = '{"email": "nonexistent@example.com", "status": "Inactive"}';

        // Start test context
        Test.startTest();

        // Simulate the REST request
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/UpdateAgentStatus/';
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;

        // Call the API
        UpdateAgentStatusAPI.AgentStatusUpdateResponse response = UpdateAgentStatusAPI.updateAgentStatus();

        Test.stopTest();

        // Assert the response
        System.assertEquals(false, response.isSuccess, 'The agent status update should fail due to invalid email.');
        System.assertEquals('Agent not found with this email.', response.message);
    }

    @isTest static void testUpdateAgentStatusMissingFields() {
        // Create the request body with missing status
        String requestBody = '{"email": "testagent@example.com", "status": ""}';

        // Start test context
        Test.startTest();

        // Simulate the REST request
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/UpdateAgentStatus/';
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;

        // Call the API
        UpdateAgentStatusAPI.AgentStatusUpdateResponse response = UpdateAgentStatusAPI.updateAgentStatus();

        Test.stopTest();

        // Assert the response
        System.assertEquals(false, response.isSuccess, 'The agent status update should fail due to missing status.');
        System.assertEquals('Email and Status fields are required.', response.message);
    }

    @isTest static void testUpdateAgentStatusInvalidStatus() {
        // Create an Agent record (Master record for the master-detail relationship)
        Agency__c agencyRecord = new Agency__c(
            Name = 'Test Agency'
        );
        insert agencyRecord;

        // Create a test agency employee record with the master-detail relationship to Agent__c
       Agency_Employee__c agentEmployee = new Agency_Employee__c(
            Signatory_Email__c = 'testagent@example.com',
            Status__c = 'Active',
            Agent__c = agencyRecord.Id  // Use the Id of the created Agency record (Master)
        );
        insert agentEmployee;

        // Create the request body with an invalid status
        String requestBody = '{"email": "testagent@example.com", "status": "Active"}';

        // Start test context
        Test.startTest();

        // Simulate the REST request
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/UpdateAgentStatus/';
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;

        // Call the API
        UpdateAgentStatusAPI.AgentStatusUpdateResponse response = UpdateAgentStatusAPI.updateAgentStatus();

        Test.stopTest();

        // Assert the response
        System.assertEquals(false, response.isSuccess, 'The agent status update should fail due to invalid status.');
        System.assertEquals('Only status Inactive is allowed in this API.', response.message);
    }
}