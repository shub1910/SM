public class TelesalesCallBackFlowJob implements Queueable, Database.AllowsCallouts {
    
    private static final String FLOW_ID = '77fff58a-a248-46c8-bb72-cd89395a007c';

    private Set<Id> leadIds;

    public TelesalesCallBackFlowJob(Set<Id> leadIds) {
        this.leadIds = leadIds;
    }

    public void execute(QueueableContext context) {
        List<Exception__c> logList = new List<Exception__c>();

        List<Lead> leads = [SELECT Id, Name, Primary_Mobile_Number__c, Call_Back_Date_Time__c, Owner.Email, OwnerId
                             FROM Lead
                             WHERE Id IN :leadIds];

        if (leads.isEmpty()) {
            return;
        }

        String accessToken;
        try {
            accessToken = CTI_WhatsappService.getAccessToken();
        } catch (Exception e) {
            System.debug('LeadCallbackFlowJob - Error obtaining access token: ' + e.getMessage());
            return;
        }

        if (String.isBlank(accessToken)) {
            System.debug('LeadCallbackFlowJob - Failed to obtain access token');
            return;
        }

        String endPoint = IntegrationDetails__mdt.getInstance('CTI_WhatsApp_Endpoint').Endpoint__c;
        String env = CTI_WhatsAppServiceHandler.runningInASandbox ? 'uat' : 'prod';

        for (Lead ld : leads) {
            String requestBody   = null;
            HttpResponse response = null;
            Boolean isSuccess     = false;
            Integer statusCode    = 0;

            try {
                Map<String, Object> body = buildRequestBody(ld, env);
                requestBody = JSON.serialize(body);

                response = CTI_WhatsappService.sendWhatsApp(accessToken, body, endPoint);
                statusCode = response.getStatusCode();
                isSuccess = (statusCode >= 200 && statusCode < 300);

                logList.add(Logger.createIntegrationLog(
                    'INTEGRATION',
                    requestBody,
                    String.valueOf(response),
                    'LeadId: ' + ld.Id + ' | CallbackNumber: ' + ld.Primary_Mobile_Number__c,
                    ld.Id,
                    'LeadCallbackFlowJob',
                    'execute',
                    isSuccess ? 'Success - Status Code: ' + statusCode
                              : 'Failure - Status Code: ' + statusCode,
                    false
                ));

            } catch (Exception e) {

                logList.add(Logger.createIntegrationExceptionLog(
                    'Exception',
                    e,
                    'LeadId: ' + ld.Id + ' | CallbackNumber: ' + ld.Primary_Mobile_Number__c,
                    ld.Id,
                    requestBody,
                    String.valueOf(response)
                ));
            }
        }

        if (!logList.isEmpty()) {
            insert logList;
        }
    }

    private Map<String, Object> buildRequestBody(Lead ld, String env) {
        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('flowId', FLOW_ID);

        Map<String, String> inputData = new Map<String, String>();
        inputData.put('Flow.agentEmailAddress', ld.Owner != null ? ld.Owner.Email : '');
        inputData.put('Flow.SF_ObjId', ld.Id);
        inputData.put('Flow.callbackNumber', ld.Primary_Mobile_Number__c);
        inputData.put('Flow.division', 'telesales');
        inputData.put('Flow.callbackScheduledTime', ld.Call_Back_Date_Time__c != null ? ld.Call_Back_Date_Time__c.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'') : '');
        inputData.put('Flow.CustomerName', ld.Name);
        inputData.put('Flow.SF_ObjType', 'Lead');
        inputData.put('Flow.env', env);

        requestBody.put('inputData', inputData);
        return requestBody;
    }
}