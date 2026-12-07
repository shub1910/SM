public without sharing class Utility {
    
    static  String MDT_TOKEN_INTEGRATION_SETTING='PartialCopyOauth2Token_Oracle';
    
    public static String getBasicAuthToken(String APIDevleloperName){
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails(APIDevleloperName);
        
        String userName =objIntDetail.Usename__c;
        String password =objIntDetail.password__c;
        String endpoint =objIntDetail.Endpoint__c;
        String scopeStr =objIntDetail.Scope__c;
        String auth = username + ':' + password;
        // Encode the credentials in Base64
        String encodedAuth = EncodingUtil.base64Encode(Blob.valueOf(auth));
        
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setHeader('Authorization', 'Basic ' + encodedAuth);
        request.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        request.setEndpoint(endpoint);
        request.setMethod('POST');
        request.setTimeout(120000); // Timeout in milliseconds (120 seconds)
        String body = 'grant_type=client_credentials';
        
        if(scopeStr!=null)
            body= body+'&scope='+scopeStr;
        system.debug('body>>'+body);

        request.setBody(body);        
        system.debug('request.getBody>>'+request.getBody());

        HttpResponse response = http.send(request);
        system.debug('response>>'+response);
        if (response.getStatusCode() == 200) {
            Map<String, Object> results = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            
            system.debug('results>>'+results);
            String token = (String)results.get('access_token');
            system.debug('token>>'+token);
            return token;
        }else{
            throw new CalloutException('FAILED TO GET TOKEN:'+response.getStatusCode());
        }
        
    }
    
    public static String getOAuth2Token(String APIDevleloperName){
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails(MDT_TOKEN_INTEGRATION_SETTING);
        String clientId =objIntDetail.ClientID__c;
        String clientSecret =objIntDetail.ClientSecret__c;
        String userName =objIntDetail.Usename__c;
        String password =objIntDetail.password__c;
        String endpoint =objIntDetail.Endpoint__c;
        
        String body = 'grant_type=password&client_id='+clientId+'&client_secret='+clientSecret+'&username='+userName+'&password='+password;
        system.debug('body>>'+body);
        
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(endpoint);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        request.setBody(body);
        request.setTimeout(120000); // Timeout in milliseconds (120 seconds)
        HttpResponse response = http.send(request);
        Map<String, Object> results = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
        system.debug('results>>'+results);
        if(response.getStatusCode() == 200){
            return (String)results.get('access_token');
        }else{
            throw new CalloutException('FAILED TO GET TOKEN');
        }
    }
    
    // outbound call with bearer token API
    public static httpResponse OutboundAuthBearerPostForAP(String MDT_SETTING, String paylaod,String AUTHORIZATION_TOKEN){
        
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails(MDT_SETTING);
        String endpoint =objIntDetail.Endpoint__c;
        system.debug('endpoint>>'+endpoint);
        system.debug('paylaod>>'+paylaod);
        //paylaod = paylaod.replaceAll('null', '""');
        // paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
        system.debug('2paylaod>>'+paylaod);
        
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + AUTHORIZATION_TOKEN);
        req.setMethod(Constants.METHOD_POST);
        req.setBody(paylaod);
        req.setEndpoint(endpoint);
        req.setTimeout(120000); // Timeout in milliseconds (120 seconds)
        
        system.debug('auth req>>'+req.getBody());
        HttpResponse response = http.send(req);
        system.debug('response>>'+response.getBody());
        return response;
    }
    
    
    // outbound call with bearer token API
    public static httpResponse OutboundAuthBearerPost(String MDT_SETTING, String paylaod,String AUTHORIZATION_TOKEN){
        
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails(MDT_SETTING);
        String endpoint =objIntDetail.Endpoint__c;
        system.debug('endpoint>>'+endpoint);
        system.debug('paylaod>>'+paylaod);
        paylaod = paylaod.replaceAll('null', '""');
        paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
        system.debug('2paylaod>>'+paylaod);
        
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + AUTHORIZATION_TOKEN);
        req.setMethod(Constants.METHOD_POST);
        req.setBody(paylaod);
        req.setEndpoint(endpoint);
        req.setTimeout(120000); // Timeout in milliseconds (120 seconds)
        
        system.debug('auth req>>'+req.getBody());
        HttpResponse response = http.send(req);
        system.debug('response>>'+response.getBody());
        return response;
    }
    
    //Added by Ghouse
    public static String getAPI_Oracle_Token(String APIDevleloperName) {
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails(APIDevleloperName);
        String clientId = objIntDetail.ClientID__c;
        String clientSecret = objIntDetail.ClientSecret__c;
        String scope = objIntDetail.Scope__c;
        String endpoint = objIntDetail.Endpoint__c;
        String userName =objIntDetail.Usename__c;
        String password =objIntDetail.password__c;
        
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        
        request.setEndpoint(endpoint);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        String body = 'grant_type=client_credentials&client_id=' + clientId + '&client_secret=' + clientSecret + '&scope=' + EncodingUtil.urlEncode(scope, 'UTF-8');
        request.setBody(body);
        request.setTimeout(120000); // Timeout in milliseconds (120 seconds)
        
        HttpResponse response = http.send(request);
        if (response.getStatusCode() == 200) {
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            return (String) responseMap.get('access_token');
        } else {
            throw new CalloutException('Failed to retrieve token: ' + response.getStatusCode() + ' ' + response.getBody());
        }
    }
    
    public static httpResponse OutboundAuthBearerPostForOracleFusion(String MDT_SETTING, String paylaod, String AUTHORIZATION_TOKEN) {
        MetadataService objMetadataService = MetadataService.getInstance();
        IntegrationDetails__mdt objIntDetail = objMetadataService.getIntegrationDetails(MDT_SETTING);
        String endpoint = objIntDetail.Endpoint__c;
        
        system.debug('Final Payload: ' + paylaod);
        
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + AUTHORIZATION_TOKEN);
        req.setMethod(Constants.METHOD_POST);
        req.setBody(paylaod);
        req.setEndpoint(endpoint);
        req.setTimeout(120000); // Timeout in milliseconds (120 seconds)
        system.debug('Request Details: ' + req.getBody());
        
        HttpResponse response = http.send(req);
        
        system.debug('Response: ' + response.getBody());
        
        return response;
    }
    
    public static DateTime getDateTime(String dateTimeStr){
        //        String dateTimeStr = '10/14/2011 11:46:12 PM';
        String[] arrDT = dateTimeStr.split('[/ :]');
        Integer year = Integer.valueOf(arrDt[2]);
        Integer month = Integer.valueOf(arrDt[0]);
        Integer day = Integer.valueOf(arrDt[1]);
        Integer hour = Integer.valueOf(arrDt[3]) + ( arrDt[6] == 'PM' ? 12 : 0 );
        Integer minute = Integer.valueOf(arrDt[4]);
        Integer second = Integer.valueOf(arrDt[5]);
        DateTime dt = DateTime.newInstanceGMT(year, month, day, hour, minute, second);
        System.debug(dt);
        return dt;
    }
    
    public static String getMonthName(Integer month){
        String monthName;
        switch on month{
            when 1 { monthName = 'Jan';}
            when 2 { monthName = 'Feb';}
            when 3 { monthName = 'Mar';}
            when 4 { monthName = 'Apr';}
            when 5 { monthName = 'May';}
            when 6 { monthName = 'Jun';}
            when 7 { monthName = 'Jul';}
            when 8 { monthName = 'Aug';}
            when 9 { monthName = 'Sep';}
            when 10 { monthName = 'Oct';}
            when 11 { monthName = 'Nov';}
            when 12 { monthName = 'Dec';}
            when else { monthName = null;}
        }
        return monthName;
    }
    
    
    public static string getResponseString(HttpResponse response){
        HttpResponseWrap wrap = new HttpResponseWrap();
        wrap.statusCode = String.valueOf(response.getStatusCode()); // Status Code
        wrap.status = response.getStatus(); // Status message
        wrap.responseBody = response.getBody(); // Body of the response
        wrap.contentLength = String.valueOf(response.getBody().length());
        
        return JSON.serialize(wrap);
    }
    
    public static void checkValidGLDateForSObjects(String sObjectName, List<SObject> recordsToCheckGLDate){
        
        List<GL_Period_Master__c> glPeriodMasters = new List<GL_Period_Master__c>();
        glPeriodMasters= [SELECT Id, Name, Module__c, Status__c, PeriodStartDate__c, PeriodEndDate__c FROM GL_Period_Master__c WHERE Status__c='Open' AND Module__c='GL' ORDER BY createdDate DESC];
        if(!glPeriodMasters.isEmpty()){
            if(sobjectName == 'Invoice__c'){
                for(Invoice__c objRecord : (List<Invoice__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        System.debug(glPeriodMasters);
                        Boolean isValid = isValidGLDate(glPeriodMasters, objRecord.GL_Date__c);
                        System.debug(isValid);
                        if(isValid == false){
                            System.Debug('Inside valid false Invoice');
                            objRecord.addError('GL Date does not lie between GL Period start-end Date.');
                        }
                    }
                }
            }else if(sobjectName == 'Receipt__c'){
                for(Receipt__c objRecord : (List<Receipt__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        Boolean isValid = isValidGLDate(glPeriodMasters, objRecord.GL_Date__c);
                        if(isValid == false){
                            System.Debug('Inside valid false Receipt');
                            objRecord.addError('GL Date does not lie between GL Period start-end Date.');
                        }
                    }
                }
            }else if(sobjectName == 'Credit_Memo__c'){
                for(Credit_Memo__c objRecord : (List<Credit_Memo__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        Boolean isValid = isValidGLDate(glPeriodMasters, objRecord.GL_Date__c);
                        if(isValid == false){
                            System.Debug('Inside valid false CM');
                            objRecord.addError('GL Date does not lie between GL Period start-end Date.');
                        }
                    }
                }
            } if(sobjectName == 'Debit_Memo__c'){
                for(Debit_Memo__c objRecord : (List<Debit_Memo__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        Boolean isValid = isValidGLDate(glPeriodMasters, objRecord.GL_Date__c);
                        if(isValid == false){
                            System.Debug('Inside valid false DM');
                            objRecord.addError('GL Date does not lie between GL Period start-end Date.');
                        }
                    }
                }
            }
        }else{
            if(sobjectName == 'Invoice__c'){
                for(Invoice__c objRecord : (List<Invoice__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        objRecord.addError('GL Period is not Open for given GL Date.');
                    }
                }
            }else if(sobjectName == 'Receipt__c'){
                for(Receipt__c objRecord : (List<Receipt__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        objRecord.addError('GL Period is not Open for given GL Date.');
                    }
                }
            }else if(sobjectName == 'Credit_Memo__c'){
                for(Credit_Memo__c objRecord : (List<Credit_Memo__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        objRecord.addError('GL Period is not Open for given GL Date.');
                    }
                }
            }else if(sobjectName == 'Debit_Memo__c'){
                for(Debit_Memo__c objRecord : (List<Debit_Memo__c>)recordsToCheckGLDate){
                    if(objRecord.GL_Date__c != null ){
                        objRecord.addError('GL Period is not Open for given GL Date.');
                    }
                }
            }
        }
        
    }
    
    public static Boolean isValidGLDate(List<GL_Period_Master__c> glPeriodMasters, Date glDate){
        Boolean isValid = false;
        if(glDate != null ){
            for(GL_Period_Master__c glPeriodMaster : glPeriodMasters){
                Datetime glPeriodStartDate = glPeriodMaster.PeriodStartDate__c;
                Datetime glPeriodEndDate = glPeriodMaster.PeriodEndDate__c;
                if(glPeriodStartDate != null && glPeriodEndDate != null && (glDate >= glPeriodStartDate && glDate <= glPeriodEndDate) ){
                    isValid = true;
                    break;
                }else{
                    isValid = false;
                    continue;
                }
            }
        }
        return isValid;
    }
    
    public class HttpResponseWrap{
        String StatusCode;
        String Status;
        String ResponseBody;
        String contentLength;
    }
}