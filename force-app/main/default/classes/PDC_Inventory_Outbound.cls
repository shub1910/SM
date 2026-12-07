/**
* @File Name : PDC_Inventory_Outbound.cls
* @Description :
* @Author :Jayprakash
* @Last Modified By :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | December 30, 2024 |   | Initial Version
**/

public class PDC_Inventory_Outbound {
    static  String MDT_FUSION_TOKEN_SETTING='fusionPAASTableCreation';
    static  String MDT_GL_PDC_CALLOUT_SETTING='Fusion_PDC_Screen';
    
    public static void PDCCallout(List<Id> objIdList){
        List<PDC_Inventory_Helper.PDC_InventoryWrapper> payloadRecordList;
        PDC_Inventory_Helper.ResOutboundStatusData resWrap;
        List<Exception__c> LogList= new List<Exception__c>();
        Map<id,sObject> RetrivedMap;
        
        RetrivedMap = QueryHelper.getPDCRecords(objIdList); 
        
        system.debug('RetrivedMap>>'+RetrivedMap);
        string paylaod;
        String responseStr;
        List<ResponseBodyWrap> resWrapLst;
        List<PDC__c> pdcLstToUpdate = new list<PDC__c>();
        
        if(RetrivedMap!=null && RetrivedMap.size()>0){
            payloadRecordList = PDC_Inventory_Helper.PDCCalloutData((List<PDC__c>)RetrivedMap.values());
            
            paylaod = JSON.serialize(payloadRecordList);
           
            if(payloadRecordList!=null && payloadRecordList.size()>0){
                try{
                    String authToken='';
                    if(!Test.isRunningTest()){
                        authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);
                    }
                    paylaod = paylaod.replaceAll('null', '""');
                    paylaod = paylaod.replaceAll('CurrencyType', 'Currency');
                    system.debug('PDC_Inventory_Outbound PDCCallout paylaod>>'+paylaod);
                    
                    httpResponse response = Utility.OutboundAuthBearerPost(MDT_GL_PDC_CALLOUT_SETTING,paylaod,authToken);
                    responseStr=Utility.getResponseString(response);
                    system.debug('responseStr>>'+responseStr);
                    
                    if(response.getStatusCode() == 200){
                        system.debug('PDC_Inventory_Outbound PDCCallout response body>> '+response.getBody());
                        
                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';
                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<ResponseBodyWrap>)Json.deserialize(jsonResp, List<ResponseBodyWrap>.class);
                            for(ResponseBodyWrap resp: resWrapLst){
                                system.debug('resp body>> '+resp);                                
                                if(resp!=null && resp.status_code=='200' && (resp.header_id != null && resp.header_id != '-1')){
                                    system.debug('resp.header_id>>'+resp.header_id);
                                    PDC__c obj = new PDC__c();
                                    obj.Id = Id.valueOf(resp.record_id); 
                                    obj.OIC_Paas_Id__c = resp.header_id;
                                    pdcLstToUpdate.add(obj);
                                    
                                }
                                LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout', Id.valueOf(resp.record_id),  'PDC_Inventory_Outbound', 'PDCCallout','Success', false));
                            }
                            system.debug('resWrapLst>> '+resWrapLst);
                        }
                    }
                    else{
                        system.debug('PDC_Inventory_Outbound Response>>'+response);
                        LogList.add(Logger.createIntegrationLog('INTEGRATION', paylaod, responseStr,'Integration Callout Exception', payloadRecordList[0].recordId,  'PDC_Inventory_Outbound', 'PDCCallout','Failure', false));
                    }
                    
                }catch(exception ex){
                    system.debug('ex>>'+ex.getmessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
                }finally {
                    system.debug('LogList>>'+LogList);
                    insert LogList;
                }
                
            }
            
            if(pdcLstToUpdate!=null && pdcLstToUpdate.size()>0){
                system.debug('pdcLstToUpdate>>'+pdcLstToUpdate);
                update pdcLstToUpdate;
            }
            
        }
    }
    
    
    public class ResponseBodyWrap {
        Public String record_id;	
        Public String header_id;
        Public String lines;
        Public String message;
        Public String status_code;
    }
}