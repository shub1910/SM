/**
* @Name : CTI_WhatsappService
* @Description : This service class handles outbound WhatsApp message integration with PureCloud 
*                (Genesys) API. It manages OAuth token generation and whatsApp execution requests.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 23, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 23, 2026 | Prajwal Tijare | Initial Version
**/
public class CTI_WhatsappService {
    
    public static String getAccessToken() {
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        
        try {
            String namedCredential = CTI_WhatsAppServiceHandler.runningInASandbox ? 'CTI_WhatsApp_Token_Generation' : 'CTI_WhatsApp_Token_Generation_Prod';
            req.setEndpoint('callout:' + namedCredential + '/oauth/token');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            req.setBody('grant_type=client_credentials');
            req.setTimeout(120000);
            
            HttpResponse res = http.send(req);
            
            if (res.getStatusCode() == 200) {
                Map<String, Object> results = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                system.debug('Access Token : '+(String) results.get('access_token'));
                return (String) results.get('access_token');
            } else {
                System.debug('Token API Error: ' + res.getStatusCode() + ' - ' + res.getBody());
                return null;
            }
            
        } catch (Exception e) {
            System.debug('Exception in getAccessToken: ' + e.getMessage());
            throw e;
        }
    }
    
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    public static HttpResponse sendWhatsApp(String accessToken, Map<String, Object> requestBody, String endPoint) {
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        
        try {
            String jsonBody = JSON.serialize(requestBody);
            
            req.setEndpoint(endPoint);
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setHeader('Accept', 'application/json');
            req.setHeader('Authorization', 'Bearer ' + accessToken);
            req.setBody(jsonBody);
            req.setTimeout(120000);
            
            HttpResponse res = http.send(req);
            
            System.debug('Response Status: ' + res.getStatusCode());
            System.debug('Response Body: ' + res.getBody());
            
            return res;
            
        } catch (Exception e) {
            System.debug('Exception in executeFlow: ' + e.getMessage());
            throw e;
        }
    }    
}