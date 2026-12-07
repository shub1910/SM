/**
* @Name : CTI_GenesysWhatsappAPI
* @Description : REST API for WhatsApp operations. Handles GETAGENT to retrieve agent info from calling list 
*                and CHATLOG to process inbound conversations, create message records, and manage opt-out updates.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Mar 4, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Mar 4, 2026 | Prajwal Tijare  | Initial Version
**/
@RestResource(urlMapping='/samanaSFDC/whatsapp/*')
global without sharing class CTI_GenesysWhatsappAPI {
    
    @HttpPost
    global static ResponseWrapper handleRequest() {
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;
        ResponseWrapper responseWrapper = new ResponseWrapper();
        
        try {
            String action = extractActionFromUrl(request.requestURI);
            
            Map<String, Object> params = (Map<String, Object>) JSON.deserializeUntyped(request.requestBody.toString());
            
            if (action != null && action.equalsIgnoreCase('GETAGENT')) {
                return handleGetAgent(params, response, responseWrapper);
            } 
            else if (action != null && action.equalsIgnoreCase('CHATLOG')) {
                return handleChatLog(params, response, responseWrapper);
            } 
            else {
                response.statusCode = 400;
                responseWrapper.status = 'Error';
                responseWrapper.statusCode = '400';
                responseWrapper.errorMessage = 'Invalid action. Supported actions: GETAGENT, CHATLOG';
                response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
                return responseWrapper;
            }
            
        } catch (Exception e) {
            System.debug('Error in WhatsApp API: ' + e.getMessage() + ' - ' + e.getStackTraceString());
            
            response.statusCode = 500;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '500';
            responseWrapper.errorMessage = 'Error processing request: ' + e.getMessage();
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
    }
    
    private static ResponseWrapper handleGetAgent(Map<String, Object> params, RestResponse response, ResponseWrapper responseWrapper) {
        String contactNo = (String) params.get('contactNo');
        String buName = (String) params.get('BUName');
        
        if (String.isBlank(buName)) {
            response.statusCode = 405;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '405';
            responseWrapper.errorMessage = 'BUName cannot be blank';
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
        
        if (String.isBlank(contactNo)) {
            response.statusCode = 402;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '402';
            responseWrapper.errorMessage = 'ContactNo cannot be blank';
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
        
        String searchContactNo = '%' + contactNo + '%';
        
        if (buName == 'Collection') {
            
            Set<String> recordTypeNames = CTI_WhatsAppServiceHandler.getCallingListRecordTypes();
            
            List<Calling_List__c> callingList = [SELECT Id, Owner.Email, Account__r.Name
                                                 FROM Calling_List__c
                                                 WHERE Primary_Mobile_Number__c LIKE :searchContactNo
                                                 AND CreatedDate = THIS_MONTH
                                                 AND RecordType.Name IN :recordTypeNames
                                                 ORDER BY CreatedDate DESC
                                                 LIMIT 1];
            
            if (callingList != null && callingList.size() > 0) {
                responseWrapper.creEmail = callingList[0].Owner.Email;
                responseWrapper.recordId = callingList[0].Id;
                responseWrapper.customerName = callingList[0].Account__r.Name;
            } else {
                response.statusCode = 401;
                responseWrapper.status = 'Error';
                responseWrapper.statusCode = '401';
                responseWrapper.errorMessage = 'No calling list found';
                response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
                return responseWrapper;
            }
            
        } else if(buName == 'TeleSales') {
            
            Set<String> recordTypeNames = CTI_WhatsAppServiceHandler.getLeadRecordTypes();
            
            List<Lead> leadList = [SELECT Id, Owner.Email, Name 
                                   FROM Lead
                                   WHERE (Alternate_Mobile_1__c LIKE :searchContactNo
                                   OR Alternate_Mobile_2__c LIKE :searchContactNo  
                                   OR Alternate_Mobile_3__c LIKE :searchContactNo
                                   OR Primary_Mobile_Number__c LIKE :searchContactNo)
                                   AND Duplicate_Lead__c = false
                                   AND RecordType.Name IN :recordTypeNames
                                   ORDER BY CreatedDate DESC
                                   LIMIT 1];
            
            if (leadList != null && leadList.size() > 0) {
                responseWrapper.creEmail = leadList[0].Owner.Email;
                responseWrapper.recordId = leadList[0].Id;
                responseWrapper.customerName = leadList[0].Name;
            } else {
                response.statusCode = 401;
                responseWrapper.status = 'Error';
                responseWrapper.statusCode = '401';
                responseWrapper.errorMessage = 'No lead found';
                response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
                return responseWrapper;
            }
            
        } else {
            response.statusCode = 404;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '404';
            responseWrapper.errorMessage = 'Please enter valid BUName';
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
        
        response.statusCode = 200;
        responseWrapper.status = 'Success';
        responseWrapper.statusCode = '200';
        response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
        return responseWrapper;
    }
    
    private static ResponseWrapper handleChatLog(Map<String, Object> params, RestResponse response, ResponseWrapper responseWrapper) {
        
        String sfRecordId = (String) params.get('SFRecordId');
        String toNumber = (String) params.get('ToNumber');
        String endDateTimeStr = (String) params.get('EndDateTime');
        String fromNumber = (String) params.get('FromNumber');
        String startDateTimeStr = (String) params.get('StartDateTime');
        String conversationId = (String) params.get('ConversationId');
        String queueId = (String) params.get('QueueId');
        String userEmail = (String) params.get('UserEmail');
        String optOut = (String) params.get('OptOut');
        String status = (String) params.get('Status');
        
        if (String.isBlank(sfRecordId)) {
            response.statusCode = 400;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '400';
            responseWrapper.errorMessage = 'SFRecordId is required';
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
        
        try {
            Id salesforceId = (Id) sfRecordId;
        } catch (Exception e) {
            response.statusCode = 400;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '400';
            responseWrapper.errorMessage = 'Invalid SFRecordId format';
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
        
        Map<String, Id> whatsappResult = CTI_WhatsAppServiceHandler.processWhatsAppConversation(sfRecordId, toNumber, endDateTimeStr, fromNumber, 
                                                                                      startDateTimeStr, conversationId, queueId, userEmail, optOut, status);
        
        if (whatsappResult == null){
            response.statusCode = 404;
            responseWrapper.status = 'Error';
            responseWrapper.statusCode = '404';
            responseWrapper.errorMessage = 'No WhatsApp Request found for the given SFRecordId or unsupported object type';
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return responseWrapper;
        }
        
        response.statusCode = 200;
        responseWrapper.status = 'Success';
        responseWrapper.statusCode = '200';
        responseWrapper.messageId = whatsappResult.get('messageId');
        responseWrapper.requestId = whatsappResult.get('requestId');
        responseWrapper.message = 'WhatsApp conversation processed successfully';
        response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
        
        return responseWrapper;
    }
    
    private static String extractActionFromUrl(String requestURI) {
        if (String.isBlank(requestURI)) {
            return '';
        }
        
        String action = requestURI.substringAfter('/samanaSFDC/whatsapp/');
        if (action.contains('/')) {
            action = action.substring(0, action.indexOf('/'));
        }
        
        return cleanActionString(action);
    }
    
    private static String cleanActionString(String input) {
        if (String.isBlank(input)) {
            return '';
        }
        
        String cleaned = input.replace('%0A', '')
            .replace('%20', '')
            .replace('%0D', '')
            .replace('+', ' ') 
            .trim();
        
        cleaned = cleaned.replace('\n', '')
            .replace('\r', '')
            .replace(' ', '')
            .trim();
        
        return cleaned.toUpperCase();
    }
    
    global class ResponseWrapper {
        global String status { get; set; }
        global String statusCode { get; set; }
        global String errorMessage { get; set; }
        global String creEmail { get; set; }
        global String customerName { get; set; }
        global String recordId { get; set; }
        global String messageId { get; set; }
        global String requestId { get; set; }
        global String message { get; set; }
        
        global ResponseWrapper() {
            this.status = '';
            this.statusCode = '';
            this.errorMessage = '';
            this.creEmail = '';
            this.customerName = '';
            this.recordId = '';
            this.messageId = '';
            this.requestId = '';
            this.message = '';
        }
    }
}