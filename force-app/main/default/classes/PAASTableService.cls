/**
* @File Name : PAASTableService.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : December 30, 2024
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | December 30, 2024 |   | Initial Version
**/

public class PAASTableService {
	static  String MDT_FUSION_TOKEN_SETTING='FusionBasicAuthToken';
    static  String MDT_GL_PDC_CALLOUT_SETTING='fusionPAASTableCreation';

	public static void PDCCallout(List<Id> objIdList){
        List<PAASTableHelper.PAASTableWrapper> payloadRecordList;
        PAASTableHelper.ResOutboundStatusData resWrap;
        List<Exception__c> LogList= new List<Exception__c>();
        Map<id,sObject> RetrivedMap;
        
            RetrivedMap = QueryHelper.getPDCRecords(objIdList); 
        
        system.debug('RetrivedMap>>'+RetrivedMap);
        string paylaod;
        String responseStr;

        if(RetrivedMap!=null && RetrivedMap.size()>0){
                payloadRecordList = PAASTableHelper.PDCCalloutData((List<PDC__c>)RetrivedMap.values());
            
            paylaod = JSON.serialize(payloadRecordList);
            system.debug('PAASTableService PDCCallout paylaod>>'+paylaod);

            if(payloadRecordList!=null && payloadRecordList.size()>0){
                try{
                    String authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);
                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
                    httpResponse response = Utility.OutboundAuthBearerPost(MDT_GL_PDC_CALLOUT_SETTING,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    if(response.getStatusCode() == 200){
                        system.debug('PAASTableService PDCCallout response body>> '+response.getBody());

                        resWrap = (PAASTableHelper.ResOutboundStatusData)Json.deserialize(response.getBody(), PAASTableHelper.ResOutboundStatusData.class);
                        system.debug('response resWrap>> '+resWrap);
                   
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', payloadRecordList[0].recordId,  'PAASTableService', 'PDCCallout','Success', false));
                      
                    }
                    else{
                        system.debug('PAASTableService Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].recordId,  'PAASTableService', 'PDCCallout','Failure', false));
                        
                    }

                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                    
                }
            
            }
        }
    }
}