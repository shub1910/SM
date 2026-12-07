@RestResource(urlMapping='/api/CheckAgentStatus/*')
global with sharing class CheckAgentStatusAPI {

    @HttpGet
    global static AgentStatusResponse checkAgentStatusByEmail() {
        RestRequest req = RestContext.request;
        AgentStatusResponse response = new AgentStatusResponse();

        try {
            String email = req.params.get('email');

            if (String.isBlank(email)) {
                response.isSuccess = false;
                response.message = 'Email parameter is required.';
                return response;
            }

            Agency_Employee__c agent = [SELECT Id, Name, Email__c,Signatory_Email__c, Status__c
                              FROM Agency_Employee__c
                              WHERE Signatory_Email__c = :email
                              LIMIT 1];

            response.isSuccess = true;
            response.message = 'Agent found';
            response.agentStatus = agent.Status__c;

        } catch (QueryException qe) {
            response.isSuccess = false;
            response.message = 'Invalid Email: No agent found with this email.';
        } catch (Exception e) {
            response.isSuccess = false;
            response.message = 'Error: ' + e.getMessage();
        }

        return response;
    }

    global class AgentStatusResponse {
        public Boolean isSuccess;
        public String message;
        public String agentStatus;
    }
}