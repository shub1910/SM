public class WhatsAppService {
    private static final String ENDPOINT = 'https://rcmapi.instaalerts.zone/services/rcm/sendMessage';
    @TestVisible
    private static Boolean byPassWhatsappIntVal = System.Label.Bypass_Whatsapp_SMS_Integration == 'true' ? true : false;
    
    public static WhatsappResponseWrapper sendWhatsAppMessage(WhatsAppMessageRequest request) {
        
        String BEARER_TOKEN = System.Label.WhtasAppAccessToken;//'SM6wDsZpuPU0Kf9vkZNjog==';
        
        String jsonString = '{"message":{' +
            '"channel":"'+request.channel+'",' +
            '"content":{' +
            '"preview_url":false,' +
            '"shorten_url":false,' +
            '"type":"MEDIA_TEMPLATE",' +
            '"mediaTemplate":{' +
            '"templateId":"'+request.templateId+'",' +
            '"bodyParameterValues":' +
            
            JSON.serialize(request.parameterValues) +
            
            
            '}' +
            '},' +
            '"recipient":{' +
            '"to":"'+request.recipient+'",' +
            '"recipient_type":"individual"' +
            '},' +
            '"sender":{' +
            '"from":"'+request.senderNumber+'"' +
            '},' +
            '"preferences":{' +
            '"webHookDNId":"'+request.webHookDNId+'"' +
            '}' +
            '},' +
            '"metaData":{}' +
            '}';
        
        
        // Make the API call
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setEndpoint(ENDPOINT);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authentication', 'Bearer '+BEARER_TOKEN );//+ BEARER_TOKEN
        //req.setBody(JSON.serialize(requestBody));
        req.setBody(jsonString);
        System.debug('JSON.serialize(requestBody)=='+jsonString);//JSON.serialize(requestBody)
        HttpResponse res = http.send(req);
        
        // Parse the response
        WhatsappResponseWrapper response  = new WhatsappResponseWrapper();
        if (res.getStatusCode() == 200) {
            response = (WhatsappResponseWrapper)JSON.deserialize(res.getBody(), WhatsappResponseWrapper.class);// WhatsappResponseWrapper.parseResponse(res.getBody());
            
        } else {
            
        }
        return response;
    }
    
    @InvocableMethod (label = 'Lead WhatsApp Service' description = 'send Lead details to apex to make WhatsApp Service')
    public static List<WhatsApp_Message__c> callWhatsAppService(List<String> jsonData) {
        system.debug(jsonData);
        
        Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(jsonData[0]);
        String mid;
        List<WhatsApp_Message__c> wmRecordList = new List<WhatsApp_Message__c>();
        String metadataTemplateRef = (String) dataMap.get('metadataTemplateRef');
        String id = (String) dataMap.get('id');
        String countryCode = (String) dataMap.get('countryCode');
        String code = countryCode.substringAfter(': ').trim();
        String mobile = (String) dataMap.get('mobile');
        String twoParams = (String) dataMap.get('twoParams');
        string recipient = code+mobile;
        Map<String,String> parameterValues = new Map<String,String>();
        try {
            if(!byPassWhatsappIntVal){
                Lead leadRec = [SELECT Id, Name, Arabic_First_Name__c, Arabic_Last_Name__c FROM Lead WHERE Id =: id];
                List<WhtasAppAPIDetail__mdt> apiDetails = [SELECT Id, DeveloperName, templateId__c, from__c,webHookDNId__c,channel__c, SMS_Body__c
                                                           FROM WhtasAppAPIDetail__mdt
                                                           WHERE templateId__c =: metadataTemplateRef];
                String message = '';
                if(apiDetails.size() > 0){
                    WhtasAppAPIDetail__mdt apiDetail = apiDetails[0];
                    message = apiDetail.SMS_Body__c;
                }
                String arabicFirstName = leadRec.Arabic_First_Name__c == null ? '' : leadRec.Arabic_First_Name__c;
                String arabicLastName = leadRec.Arabic_Last_Name__c == null ? '' : leadRec.Arabic_Last_Name__c;
                
                String arabicName = arabicFirstName+' '+arabicLastName;
                
                message = message.contains('[Customer Name]') ? message.replace('[Customer Name]', leadRec.Name) : message;
                message = message.contains('[اسم العميل]') ? message.replace('[اسم العميل]', arabicName) : message;
                
                parameterValues.put('0',leadRec.Name);
                parameterValues.put('1',arabicName);
                if(!Test.isRunningTest()){
                    SendMessage(metadataTemplateRef,parameterValues,recipient, twoParams, leadRec.Id);
                    SMSSender.sendSMS(recipient, message);
                }
                
                WhatsappResponseWrapper wpResponse = new WhatsappResponseWrapper();
                WhatsApp_Message__c wm = new WhatsApp_Message__c();
                wmRecordList.add(wm);
                // mid = wpResponse.statusCode == 200 ? wpResponse.mid : null;
            }
        }
        catch(Exception e){
            system.debug((e.getmessage()));
        }
        return wmRecordList;
    }
    
    @future(callout=true)
    public static void SendMessage(String metadataTemplateRef, Map<String, String> parameterValues, String recipient, String twoParams, Id recId) {
        List<WhtasAppAPIDetail__mdt> apiDetails = [SELECT Id, DeveloperName, templateId__c, from__c, webHookDNId__c, channel__c, SMS_Body__c
                                                   FROM WhtasAppAPIDetail__mdt
                                                   WHERE templateId__c =: metadataTemplateRef];
        
        WhtasAppAPIDetail__mdt apiDetail = apiDetails[0];
        
        WhatsAppMessageRequest request = new WhatsAppMessageRequest();
        request.channel = apiDetail.channel__c;
        request.templateId = apiDetail.templateId__c;
        if (twoParams != 'False') {
            request.parameterValues = parameterValues;
        }
        request.recipient = recipient;
        request.senderNumber = apiDetail.from__c;
        request.webHookDNId = apiDetail.webHookDNId__c;
        
        // Call sendWhatsAppMessage
        WhatsappResponseWrapper response = sendWhatsAppMessage(request);
        
        // Serialize the response and enqueue the Queueable for processing
        String serializedResponse = JSON.serialize(response);
        System.enqueueJob(new WhatsAppStoreResponseQueueable(serializedResponse, recId));
    }
    
    
    
    
    public class WhatsAppMessageRequest {
        public String channel;
        public String templateId;
        public Map<String, String> parameterValues;
        public String recipient;
        public String senderNumber;
        public String webHookDNId;
        public String custRef;
        public String conversationId;
    }
    
    public class WhatsappResponseWrapper {
        // Define variables to match the JSON fields
        public String statusCode;
        public String statusDesc;
        public String mid;
    }
    
    public class SendWhatsAppMessageResponse {
        public Boolean isSuccess;
        public String errorMessage;
    }
}