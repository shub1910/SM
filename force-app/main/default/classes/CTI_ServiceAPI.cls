/**
* @Name : CTI_ServiceAPI
* @Description : Handles CTI requests to retrieve Account Statement (SOA) or Receipt data.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 9, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 9, 2026 | Prajwal Tijare  | Initial Version
**/
@RestResource(urlMapping='/samanaSFDC/sendEmail/*')
global without sharing class CTI_ServiceAPI {
    public static List<Exception__c> LogList = new List<Exception__c>();
    
    @HttpPost
    global static void handlePostRequest() {
        RestRequest req = RestContext.request;
        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');
        
        try {
            String requestBody = req.requestBody.toString();
            Map<String, Object> requestParams = (Map<String, Object>)JSON.deserializeUntyped(requestBody);
            
            String accountId = (String)requestParams.get('accountId');
            String unitId = (String)requestParams.get('unitId');
            String objId = (String)requestParams.get('callinglistId');
            String whatsAppTemplateId = (String)requestParams.get('whatsAppTemplateId');
            
            String requestURI = req.requestURI;
            String basePath = '/samanaSFDC/sendEmail/';
            String purpose = '';
            
            if (requestURI.startsWith(basePath)) {
                purpose = requestURI.substring(basePath.length()).toUpperCase();
                if (purpose.contains('/')) {
                    purpose = purpose.substring(0, purpose.indexOf('/'));
                }
            }
            
            system.debug('purpose:: '+purpose);
            
            if ((purpose == 'SENDSOA' || purpose == 'SENDRECEIPT') && String.isBlank(unitId)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(new CTI_DataService.CTI_ResponseWrapper(400, 'UnitId is a required parameter')));
                return;
            }
            
            if ((purpose == 'SENDSOA' || purpose == 'SENDRECEIPT') && String.isBlank(accountId)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(new CTI_DataService.CTI_ResponseWrapper(400, 'AccountId is a required parameter')));
                return;
            }
            
            if (purpose == 'SENDCAMPAIGNEMAIL' && String.isBlank(objId)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(new CTI_DataService.CTI_ResponseWrapper(400, 'AccountId is a required parameter')));
                return;
            }
            
            if (String.isBlank(purpose) || (!purpose.equals('SENDSOA') && !purpose.equals('SENDRECEIPT') && !purpose.equals('SENDCAMPAIGNEMAIL') && !purpose.equals('SENDWHATSAPP'))) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(new CTI_DataService.CTI_ResponseWrapper(400, 'Invalid URL path. Use /samanaSFDC/sendEmail/SendSOA or /samanaSFDC/sendEmail/SendReceipt or /samanaSFDC/sendEmail/SENDCAMPAIGNEMAIL or /samanaSFDC/sendEmail/SENDWHATSAPP')));
                return;
            }
            
            CTI_DataService.CTI_ResponseWrapper responseWrapper;
            
            if (purpose == 'SENDSOA') {
                responseWrapper = CTI_DataService.fetchSOAData(unitId, accountId);
            } else if (purpose == 'SENDRECEIPT') {
                responseWrapper = CTI_DataService.fetchReceiptsData(unitId, accountId);
            } else if (purpose == 'SENDCAMPAIGNEMAIL') {
                responseWrapper = CTI_DataService.sendCampaignEmail(objId);
            } else if (purpose == 'SENDWHATSAPP') {
                responseWrapper = CTI_DataService.sendWhatsAppMessage(objId, whatsAppTemplateId);
            }
            
            resp.statusCode = responseWrapper.status_code;
            resp.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            
            LogList.add(Logger.createIntegrationLog('INTEGRATION',
                                                    'POST Request - accountId=' + accountId + '&unitId=' + unitId + '&purpose=' + purpose,
                                                    JSON.serialize(responseWrapper),
                                                    'CTI Integration Inbound',
                                                    null,
                                                    'CTI_ServiceAPI',
                                                    'handlePostRequest',
                                                    'Success',
                                                    false));
            
        } catch (Exception e) {
            resp.statusCode = 500;
            resp.responseBody = Blob.valueOf(JSON.serialize(new CTI_DataService.CTI_ResponseWrapper(500, 'Internal Server Error: ' + e.getMessage())));
            LogList.add(Logger.createIntegrationExceptionLog('Exception', null, e.getMessage(), null, 'CTI_ServiceAPI', 'handlePostRequest'));
            
        } finally {           
            if (!LogList.isEmpty()) {
                insert LogList;
            }
        }
    }
}