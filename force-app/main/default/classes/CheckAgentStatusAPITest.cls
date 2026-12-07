@isTest
public class CheckAgentStatusAPITest {

    @isTest static void testCheckAgentStatusByEmail_Success() {
        // Step 1: Create a valid Agency record (Master Record for Master-Detail relationship)
        Agency__c agencyRecord = new Agency__c(
            Name = 'Test Agency'
        );
        insert agencyRecord;

        // Step 2: Setup test data for Agency_Employee__c (Ensure required fields are populated)
        Agency_Employee__c agentEmployee = new Agency_Employee__c(
            Signatory_Email__c = 'testagent@example.com',
            Status__c = 'Active',
            Agent__c = agencyRecord.Id
        );
        insert agentEmployee;

        // Step 3: Create test REST request
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckAgentStatus/';
        req.params.put('email', 'testagent@example.com');
        RestContext.request = req;

        // Step 4: Call the API method
        Test.startTest();
        CheckAgentStatusAPI.AgentStatusResponse response = CheckAgentStatusAPI.checkAgentStatusByEmail();
        Test.stopTest();

        // Step 5: Assertions
        System.assertEquals(true, response.isSuccess, 'Agent status should be found');
        System.assertEquals('Agent found', response.message, 'Message should be "Agent found"');
        System.assertEquals('Active', response.agentStatus, 'Agent status should be "Active"');
    }

    @isTest static void testCheckAgentStatusByEmail_EmailNotProvided() {
        // Step 1: Create test REST request without email
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckAgentStatus/';
        RestContext.request = req;

        // Step 2: Call the API method
        Test.startTest();
        CheckAgentStatusAPI.AgentStatusResponse response = CheckAgentStatusAPI.checkAgentStatusByEmail();
        Test.stopTest();

        // Step 3: Assertions
        System.assertEquals(false, response.isSuccess, 'Success should be false');
        System.assertEquals('Email parameter is required.', response.message, 'Message should indicate email is required');
    }

    @isTest static void testCheckAgentStatusByEmail_NoAgentFound() {
        // Step 1: Create test REST request with non-existing email
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckAgentStatus/';
        req.params.put('email', 'nonexistent@example.com');
        RestContext.request = req;

        // Step 2: Call the API method
        Test.startTest();
        CheckAgentStatusAPI.AgentStatusResponse response = CheckAgentStatusAPI.checkAgentStatusByEmail();
        Test.stopTest();

        // Step 3: Assertions
        System.assertEquals(false, response.isSuccess, 'Success should be false');
        System.assertEquals('Invalid Email: No agent found with this email.', response.message, 'Message should indicate no agent was found');
    }

    @isTest static void testCheckAgentStatusByEmail_Exception() {
        // Step 1: Create test REST request with invalid email (simulate query exception)
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/CheckAgentStatus/';
        req.params.put('email', 'invalidemail');
        RestContext.request = req;

        // Step 2: Call the API method
        Test.startTest();
        CheckAgentStatusAPI.AgentStatusResponse response = CheckAgentStatusAPI.checkAgentStatusByEmail();
        Test.stopTest();

        // Step 3: Assertions
        System.assertEquals(false, response.isSuccess, 'Success should be false');
        System.assertEquals('Invalid Email: No agent found with this email.', response.message, 'Message should indicate invalid email');
    }
}