public class TelesalesDeletionJob implements Queueable, Database.AllowsCallouts {

    private static final String DELETE_LEAD_PATH = '/ws/rest/GenesysAPI/DeleteTelesalesContact/';
    
    private Map<Id, Map<String, String>> requestDataMap;

    public TelesalesDeletionJob(Map<Id, Map<String, String>> requestDataMap) {
        this.requestDataMap = requestDataMap;
    }

    public void execute(QueueableContext context) {
        List<Exception__c> logList = new List<Exception__c>();
        String namedCredential = runningInASandbox ? 'Boomi_SB' : 'Boomi_Prod';

        for (Id leadId : requestDataMap.keySet()) {
            Map<String, String> requestData = requestDataMap.get(leadId);
            String contactListId = requestData.get('contactListId');
            String contactId  = leadId;

            String requestBody    = null;
            HttpResponse response  = null;
            Boolean isSuccess      = false;
            Integer statusCode     = 0;

            try {
                HttpRequest request = new HttpRequest();
                request.setEndpoint('callout:' + namedCredential + DELETE_LEAD_PATH);
                request.setMethod('DELETE');
                request.setHeader('Content-Type', 'application/json');
                request.setHeader('Accept', 'application/json');
                request.setTimeout(30000);

                DeleteLeadRequest deleteRequest = new DeleteLeadRequest(
                    contactListId,
                    contactId
                );
                request.setBody(JSON.serialize(deleteRequest));
                requestBody = request.getBody();

                response = new Http().send(request);
                statusCode = response.getStatusCode();
                system.debug('requestBody '+requestBody);
                system.debug('response '+response);
                isSuccess = (statusCode == 200);

                logList.add(Logger.createIntegrationLog(
                    'INTEGRATION',
                    requestBody,
                    String.valueOf(response),
                    'LeadId: ' + leadId + ' | ContactListId: ' + contactListId,
                    leadId,
                    'LeadDeleteJob',
                    'execute',
                    statusCode == 200 ? 'Success - Status Code: ' + statusCode
                                      : 'Failure - Status Code: ' + statusCode,
                    false
                ));

            } catch (Exception e) {

                logList.add(Logger.createIntegrationExceptionLog(
                    'Exception',
                    e,
                    'LeadId: ' + leadId + ' | ContactListId: ' + contactListId,
                    leadId,
                    requestBody,
                    String.valueOf(response)
                ));
            }
        }

        if (!logList.isEmpty()) {
            insert logList;
        }
    }

    private class DeleteLeadRequest {
        public String contactListId;
        public String contactId;

        public DeleteLeadRequest(String contactListId, Id contactId) {
            this.contactListId = contactListId;
            this.contactId = String.valueOf(contactId);
        }
    }

    @TestVisible
    private static Boolean runningInASandbox {
        get {
            if (runningInASandbox == null) {
                runningInASandbox = System.URL.getOrgDomainUrl().toExternalForm().containsIgnoreCase('.sandbox.');
            }
            return runningInASandbox;
        }
        set;
    }
}