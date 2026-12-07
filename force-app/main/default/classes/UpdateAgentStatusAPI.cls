@RestResource(urlMapping='/api/UpdateAgentStatus/*')
global with sharing class UpdateAgentStatusAPI {

    @HttpPost
    global static AgentStatusUpdateResponse updateAgentStatus() {
        RestRequest req = RestContext.request;
        AgentStatusUpdateResponse response = new AgentStatusUpdateResponse();

        try {
            String requestBody = req.requestBody.toString();
            AgentStatusUpdateRequest input = (AgentStatusUpdateRequest)JSON.deserialize(requestBody, AgentStatusUpdateRequest.class);

            if (String.isBlank(input.email) || String.isBlank(input.status)) {
                response.isSuccess = false;
                response.message = 'Email and Status fields are required.';
                return response;
            }

            Agency_Employee__c agent = [SELECT Id, Status__c,Signatory_Email__c  FROM Agency_Employee__c WHERE Signatory_Email__c = :input.email LIMIT 1];

            if (input.status == 'Inactive') {
                agent.Status__c = 'Inactive';
                update agent;

                response.isSuccess = true;
                response.message = 'Agent status updated to Inactive.';
            } else {
                response.isSuccess = false;
                response.message = 'Only status Inactive is allowed in this API.';
            }

        } catch (QueryException qe) {
            response.isSuccess = false;
            response.message = 'Agent not found with this email.';
        } catch (Exception e) {
            response.isSuccess = false;
            response.message = 'Error: ' + e.getMessage();
        }

        return response;
    }

    global class AgentStatusUpdateRequest {
        public String email;
        public String status;
    }

    global class AgentStatusUpdateResponse {
        public Boolean isSuccess;
        public String message;
    }
}