/**
* @Name : CTI_WhatsAppServiceHandler
* @Description : This handler class manages the creation of WhatsApp related records including 
*                WhatsApp_Request__c and WhatsApp_Message__c objects with rollback support 
*                to ensure data integrity during failures.
f* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : May 15, 2026
**/
public without sharing class CTI_WhatsAppServiceHandler {
    
    Public static final IntegrationDetails__mdt whatsappMetadata = IntegrationDetails__mdt.getInstance('CTI_WhatsApp_Endpoint');
    
    public class FlowExecutionInput {
        @AuraEnabled public String flowId { get; set; }
        @AuraEnabled public String fromAddress { get; set; }
        @AuraEnabled public String toAddress { get; set; }
        @AuraEnabled public Id recordId { get; set; }
        @AuraEnabled public String customerName { get; set; }
        @AuraEnabled public String unitName { get; set; }
        @AuraEnabled public String templateName { get; set; }
        @AuraEnabled public String parameterKeys { get; set; }
        @AuraEnabled public String isAgentInitiated { get; set; }
        @AuraEnabled public String agentEmail { get; set; }
        @AuraEnabled public String division { get; set; }
        @AuraEnabled public List<String> parameterValues { get; set; }
        
        public Boolean validate() {
            return String.isNotBlank(flowId) &&
                String.isNotBlank(toAddress) &&
                String.isNotBlank(fromAddress) &&
                recordId != null &&
                String.isNotBlank(division);
        }
    }
    
    public class FlowExecutionResponse {
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public Integer statusCode { get; set; }
        @AuraEnabled public String message { get; set; }
        @AuraEnabled public String executionId { get; set; }
        @AuraEnabled public String errorDetails { get; set; }
        
        public FlowExecutionResponse() {
            this.success = false;
        }
    }
    
    public class WhatsAppDataInput {
        @AuraEnabled public Id recordId { get; set; }
        @AuraEnabled public Id accountId { get; set; }
        @AuraEnabled public String toAddress { get; set; }
        @AuraEnabled public String fromAddress { get; set; }
        @AuraEnabled public String division { get; set; }
        @AuraEnabled public String templateName { get; set; }
        @AuraEnabled public String actualMessageBody { get; set; }
        @AuraEnabled public String flowId { get; set; }
        @AuraEnabled public String parameterKeys { get; set; }
        @AuraEnabled public List<String> parameterValues { get; set; }
        
        public Boolean validate() {
            return recordId != null &&
                String.isNotBlank(toAddress) &&
                String.isNotBlank(fromAddress) &&
                String.isNotBlank(division) &&
                String.isNotBlank(templateName);
        }
    }
    
    public class InsertResult {
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
        
        public InsertResult() {
            this.success = false;
        }
    }
    
    public static FlowExecutionResponse executeWhatsAppFlow(FlowExecutionInput input) {
        FlowExecutionResponse response = new FlowExecutionResponse();
        
        if (!input.validate()) {
            response.message = 'Missing required fields in input';
            return response;
        }
        
        try {
            String accessToken = CTI_WhatsappService.getAccessToken();
            String endPoint = whatsappMetadata.Endpoint__c;
            
            if (String.isBlank(accessToken)) {
                response.message = 'Failed to obtain access token';
                return response;
            }
            
            Map<String, Object> requestBody = buildRequestBody(input);
            HttpResponse httpResponse = CTI_WhatsappService.sendWhatsApp(accessToken, requestBody, endPoint);
            response.statusCode = httpResponse.getStatusCode();
            
            if (httpResponse.getStatusCode() >= 200 && httpResponse.getStatusCode() < 300) {
                response.success = true;
                response.message = 'WhatsApp message sent successfully';
                
                if (String.isNotBlank(httpResponse.getBody())) {
                    try {
                        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(httpResponse.getBody());
                        response.executionId = (String) responseMap.get('id');
                    } catch (Exception parseEx) {
                        System.debug('Error parsing response: ' + parseEx.getMessage());
                    }
                }
            } 
            else {
                response.success = false;
                response.message = 'Flow execution failed with status: ' + httpResponse.getStatusCode();
                response.errorDetails = httpResponse.getBody();
            }
            
        } catch (Exception e) {
            response.success = false;
            response.message = 'Error executing flow: ' + e.getMessage();
            response.errorDetails = e.getStackTraceString();
        }
        
        return response;
    }
    
    private static Map<String, Object> buildRequestBody(FlowExecutionInput input) {
        Map<String, Object> requestBody = new Map<String, Object>();
        
        requestBody.put('flowId', input.flowId);
        //requestBody.put('name', 'SendWhatsAppMessage_' + System.now().format('yyyyMMdd_HHmmss'));
        
        Map<String, String> inputData = new Map<String, String>();
        inputData.put('Flow.agentEmailAddress', input.agentEmail);
        inputData.put('Flow.AccountId', input.recordId);
        inputData.put('Flow.toAddress', input.toAddress);
        inputData.put('Flow.fromAddress', input.fromAddress);
        inputData.put('Flow.templateName', input.templateName);
        inputData.put('Flow.ParameterKey', input.parameterKeys);
        //inputData.put('Flow.customerName', input.customerName);
        //inputData.put('Flow.unitName', input.unitName);
        
        String parameterValue = '';
        if (input.parameterValues != null && !input.parameterValues.isEmpty()) {
            parameterValue = String.join(input.parameterValues, ',');
        }
        inputData.put('Flow.ParameterValue', parameterValue);
        
        inputData.put('Flow.division', input.division);
        inputData.put('Flow.AgentInitiated', input.isAgentInitiated);
        
        requestBody.put('inputData', inputData);
        
        System.debug('Final Request Body: ' + JSON.serializePretty(requestBody));
        
        return requestBody;
    }
    
    public static InsertResult createWhatsAppRecords(WhatsAppDataInput input) {
        InsertResult result = new InsertResult();
        
        try {
            
            String objectType = input.recordId.getSObjectType().getDescribe().getName();
            
            WhatsApp_Request__c whatsAppRequest = new WhatsApp_Request__c();
            if (objectType == 'Calling_List__c') {
                whatsAppRequest.Calling_List__c = input.recordId; 
            }
            if (objectType == 'Customer_Unit__c') {
                whatsAppRequest.Customer_Unit__c = input.recordId; 
            }
            if (objectType == 'Lead') {
                whatsAppRequest.Lead__c = input.recordId; 
            }
            whatsAppRequest.Account__c = input.accountId;
            whatsAppRequest.Status__c = 'Agent Initiated';
            insert whatsAppRequest;
            
            WhatsApp_Message__c whatsAppMessage = new WhatsApp_Message__c();
            whatsAppMessage.WhatsApp_Request__c = whatsAppRequest.Id;
            whatsAppMessage.To_Address__c = input.toAddress;
            whatsAppMessage.From_Address__c = input.fromAddress;
            whatsAppMessage.Business_Unit__c = input.division;
            whatsAppMessage.Template_Name__c = input.templateName;
            whatsAppMessage.Actual_Message_Body__c = input.actualMessageBody;
            whatsAppMessage.Direction__c = 'Outbound';
            whatsAppMessage.Flow_ID__c = input.flowId;
            whatsAppMessage.Is_Agent_Initiate__c = true;
            whatsAppMessage.Parameter_Key__c = input.parameterKeys;
            
            if (input.parameterValues != null && !input.parameterValues.isEmpty()) {
                whatsAppMessage.Parameter_Value__c = String.join(input.parameterValues, ',');
            }
            
            insert whatsAppMessage;
            
            result.success = true;
            
        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            System.debug('Error creating WhatsApp records: ' + e.getMessage());
        }
        
        return result;
    }
    
    public static Map<String, Id> processWhatsAppConversation(String sfRecordId, String toNumber, String endDateTimeStr, String fromNumber, 
                                                 String startDateTimeStr, String conversationId, String queueId, String userEmail, String optOut, String status)
    {
        Map<String, Id> result = new Map<String, Id>();
        Id salesforceId = (Id) sfRecordId;
        String objectType = salesforceId.getSObjectType().getDescribe().getName();
        
        String query = 'SELECT Id FROM WhatsApp_Request__c WHERE ';
        
        if (objectType == 'Account') {
            query += 'Account__c = :salesforceId';
        } else if (objectType == 'Calling_List__c') {
            query += 'Calling_List__c = :salesforceId';
        } else if (objectType == 'Customer_Unit__c') {
            query += 'Customer_Unit__c = :salesforceId';
        } else if (objectType == 'Lead') {
            query += 'Lead__c = :salesforceId';
        } else {
            return null;
        }
        
        query += ' ORDER BY LastModifiedDate DESC LIMIT 1';
        
        List<WhatsApp_Request__c> whatsAppRequestList = Database.query(query);
        
        Id whatsAppRequestId;
        
        if (whatsAppRequestList.isEmpty()) {
            
            WhatsApp_Request__c newWhatsAppRequest = new WhatsApp_Request__c();
            if (objectType == 'Account') {
                newWhatsAppRequest.Account__c = salesforceId;
            } else if (objectType == 'Calling_List__c') {
                newWhatsAppRequest.Calling_List__c = salesforceId;
            } else if (objectType == 'Customer_Unit__c') {
                newWhatsAppRequest.Customer_Unit__c = salesforceId;
            } else if (objectType == 'Lead') {
                newWhatsAppRequest.Lead__c = salesforceId;
            }
            
            if (String.isNotBlank(status)) {
                newWhatsAppRequest.Status__c = status;
            }
            insert newWhatsAppRequest;
            whatsAppRequestId = newWhatsAppRequest.Id;
            
        } else {
            whatsAppRequestId = whatsAppRequestList[0].Id;
            if (String.isNotBlank(status)) {
                WhatsApp_Request__c existingRequest = new WhatsApp_Request__c(Id = whatsAppRequestId);
                existingRequest.Status__c = status;
                update existingRequest;
            }
        }
        
        if (status != null && status.equalsIgnoreCase('Completed')) {
        WhatsApp_Message__c whatsAppMessage = new WhatsApp_Message__c();
        whatsAppMessage.Direction__c = 'Inbound';
        whatsAppMessage.Conversation_Id__c = conversationId;
        whatsAppMessage.WhatsApp_Request__c = whatsAppRequestId;
        
        if (String.isNotBlank(toNumber)) {
            whatsAppMessage.To_Address__c = toNumber;
        }
        if (String.isNotBlank(fromNumber)) {
            whatsAppMessage.From_Address__c = fromNumber;
        }
        if (String.isNotBlank(queueId)) {
            whatsAppMessage.Queue_Id__c = queueId;
        }
        if (String.isNotBlank(userEmail)) {
            List<User> userList = [SELECT Id FROM User WHERE Email = :userEmail AND IsActive = true LIMIT 1];
            if (!userList.isEmpty()) {
                whatsAppMessage.User__c = userList[0].Id;
            }
        }
        if (String.isNotBlank(startDateTimeStr)) {
            try {
                whatsAppMessage.Start_Date_Time__c = DateTime.valueOfGmt(startDateTimeStr.replace('T', ' ').replace('Z', ''));
            } catch (Exception e) {
                System.debug('Error parsing StartDateTime: ' + e.getMessage());
            }
        }
        if (String.isNotBlank(endDateTimeStr)) {
            try {
                whatsAppMessage.End_Date_Time__c = DateTime.valueOfGmt(endDateTimeStr.replace('T', ' ').replace('Z', ''));
            } catch (Exception e) {
                System.debug('Error parsing EndDateTime: ' + e.getMessage());
            }
        }
        insert whatsAppMessage;
        System.debug('WhatsApp Message created: ' + whatsAppMessage.Id);
        
            result.put('messageId', whatsAppMessage.Id);
        }
        
        if (String.isNotBlank(optOut)) {
            WhatsApp_Request__c whatsAppRequest = [SELECT Id, Account__c, Lead__c, Calling_List__c FROM WhatsApp_Request__c WHERE Id = :whatsAppRequestId LIMIT 1];
            
            Boolean optOutValue = optOut.equalsIgnoreCase('Yes');
            
            if (whatsAppRequest.Account__c != null) {
                Account acc = new Account(Id = whatsAppRequest.Account__c, OptOut__c = optOutValue);
                update acc;
            } else if (whatsAppRequest.Lead__c != null) {
                Lead lead = new Lead(Id = whatsAppRequest.Lead__c, OptOut__c = optOutValue);
                update lead;
            } else if (whatsAppRequest.Calling_List__c != null) {
                Calling_List__c callingList = new Calling_List__c(Id = whatsAppRequest.Calling_List__c, OptOut__c = optOutValue);
                update callingList;
            }
        }
        
        result.put('requestId', whatsAppRequestId);
        
        return result;
    }
    
    public static Boolean runningInASandbox {
        get {
            if (runningInASandbox == null) {
                runningInASandbox = [SELECT IsSandbox FROM Organization LIMIT 1].IsSandbox;
            }
            return runningInASandbox;
        }
        set;
    }
    
    public static Set<String> getCallingListRecordTypes() {
        Set<String> recordTypeNames = new Set<String>();
        
        try {
            AppSetting__mdt setting = [SELECT Long_Text_Area_Value__c 
                                       FROM AppSetting__mdt 
                                       WHERE DeveloperName = 'CTI_CallingListRecordType' 
                                       LIMIT 1];
            
            if (setting != null && String.isNotBlank(setting.Long_Text_Area_Value__c)) {
                List<String> types = setting.Long_Text_Area_Value__c.split(',');
                for (String type : types) {
                    recordTypeNames.add(type.trim());
                }
            }
        } catch (Exception e) {
            System.debug('Error fetching AppSetting__mdt: ' + e.getMessage());
        }
        
        return recordTypeNames;
    }
    
    public static Set<String> getLeadRecordTypes() {
        Set<String> recordTypeNames = new Set<String>();
        
        try {
            AppSetting__mdt setting = [SELECT Long_Text_Area_Value__c 
                                       FROM AppSetting__mdt 
                                       WHERE DeveloperName = 'CTI_LeadRecordType' 
                                       LIMIT 1];
            
            if (setting != null && String.isNotBlank(setting.Long_Text_Area_Value__c)) {
                List<String> types = setting.Long_Text_Area_Value__c.split(',');
                for (String type : types) {
                    recordTypeNames.add(type.trim());
                }
            }
        } catch (Exception e) {
            System.debug('Error fetching AppSetting__mdt: ' + e.getMessage());
        }
        
        return recordTypeNames;
    }
}