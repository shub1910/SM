public class CallingListDeleteContactsJob implements Queueable, Database.AllowsCallouts {
    
    private static final String DELETE_CAMPAIGN_PATH = '/ws/rest/GenesysAPI/DeleteContacts/';
    
    private Map<String, Map<String, String>> requestDataMap;
    
    public CallingListDeleteContactsJob(Map<String, Map<String, String>> requestDataMap) {
        this.requestDataMap = requestDataMap;
    }
    
    public void execute(QueueableContext context) {
        List<Exception__c> logList = new List<Exception__c>();
        String namedCredential = runningInASandbox ? 'Boomi_SB' : 'Boomi_Prod';
        
        Map<Id, Set<String>> callingListIdToTypes = new Map<Id, Set<String>>();
        
        for (String key : requestDataMap.keySet()) {
            Map<String, String> requestData = requestDataMap.get(key);
            String callingListId = requestData.get('callingListId');
            String contactListId = requestData.get('contactListId');
            String campaignName  = requestData.get('campaignName');
            String campaignType  = requestData.get('campaignType');
            
            String requestBody   = null;
            HttpResponse response = null;
            Boolean isSuccess    = false;
            Integer statusCode   = 0;
            
            try {
                HttpRequest request = new HttpRequest();
                request.setEndpoint('callout:' + namedCredential + DELETE_CAMPAIGN_PATH);
                request.setMethod('DELETE');
                request.setHeader('Content-Type', 'application/json');
                request.setHeader('Accept', 'application/json');
                request.setTimeout(30000);
                
                DeleteContactsRequest deleteRequest = new DeleteContactsRequest(
                    contactListId,
                    Id.valueOf(callingListId),
                    campaignName
                );
                request.setBody(JSON.serialize(deleteRequest));
                requestBody = request.getBody();
                
                response = new Http().send(request);
                statusCode = response.getStatusCode();
                isSuccess = (statusCode == 200);
                
                logList.add(Logger.createIntegrationLog(
                    'INTEGRATION',
                    requestBody,
                    String.valueOf(response),
                    'CallQueueId: ' + callingListId + ' | ContactListId: ' + contactListId
                    + ' | CampaignName: ' + campaignName + ' | Type: ' + campaignType,
                    Id.valueOf(callingListId),
                    'CallingListDeleteContactsJob',
                    'execute',
                    statusCode == 200 ? 'Success - Status Code: ' + statusCode
                    : 'Failure - Status Code: ' + statusCode,
                    false
                ));
                
            } catch (Exception e) {
                
                logList.add(Logger.createIntegrationExceptionLog(
                    'Exception',
                    e,
                    'CallQueueId: ' + callingListId + ' | ContactListId: ' + contactListId
                    + ' | CampaignName: ' + campaignName + ' | Type: ' + campaignType,
                    Id.valueOf(callingListId),
                    requestBody,
                    String.valueOf(response)
                ));
            }
            
            if (isSuccess) {
                Id callingListIdObj = Id.valueOf(callingListId);
                if (!callingListIdToTypes.containsKey(callingListIdObj)) {
                    callingListIdToTypes.put(callingListIdObj, new Set<String>());
                }
                callingListIdToTypes.get(callingListIdObj).add(campaignType);
            }
        }
        
        if (!logList.isEmpty()) {
            insert logList;
        }
    }
    
    private class DeleteContactsRequest {
        public String contactListId;
        public String contactId;
        public String optype;
        
        public DeleteContactsRequest(String contactListId, Id contactId, String optype) {
            this.contactListId = contactListId;
            this.contactId = String.valueOf(contactId);
            this.optype = optype;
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