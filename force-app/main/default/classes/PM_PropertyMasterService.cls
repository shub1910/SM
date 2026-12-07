/*
* @Author : Jayprakash Bharti
* @CreatedDate : 19th June 2025
* @Description : 
* @TestClass : PM_PropertyMasterServiceTest
*/

/*****************************************************************************************************
* Version       Author      Date            Comment       
* 1.0           Jayprakash  JUN2025        	First Draft
*****************************************************************************************************/
public class PM_PropertyMasterService {

    static  String MDT_FUSION_TOKEN_SETTING='fusionPAASTableCreation';
    static  String MDT_PM_PropertyMaster ='PM_PropertyMaster';
    
    public static void postData(Set<Id> invIds){
        List<Exception__c> LogList= new List<Exception__c>();
        String responseStr;
        String payloadString;
        List<ResponseBodyWrap> resWrapLst;
        List<Inventory__c> updateInventoryLst = new  List<Inventory__c>();
        
        try{
            List<PM_PropertyMasterServiceHelper.PropertyMasteWrprNew> payload = PM_PropertyMasterServiceHelper.getPayloadByInventories(invIds);
            
            if(payload != null){
                
                payloadString = JSON.serialize(payload);
                payloadString = payloadString.replaceAll('null', '""');
                system.debug('payloadString>> '+payloadString);
                
                String authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);                              
                httpResponse response = Utility.OutboundAuthBearerPost(MDT_PM_PropertyMaster, payloadString, authToken);
                responseStr=Utility.getResponseString(response);
                if(response.getStatusCode() == 200){
                    system.debug('response body>> '+response.getBody());

                        Map<String, Object> meta = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        String jsonResp = meta.get('P_JSON_RESPONSE') != null ? JSON.serialize(meta.get('P_JSON_RESPONSE')) : '';

                        if(jsonResp != '' && jsonResp != null){
                            resWrapLst = (List<ResponseBodyWrap>)Json.deserialize(jsonResp, List<ResponseBodyWrap>.class);
                            system.debug('resWrapLst>> '+resWrapLst);
                            if(!resWrapLst.isEmpty()){
                                for(ResponseBodyWrap respWrap1 :resWrapLst){
                                    system.Debug('RN respWrap1 ==>'+respWrap1);
                                    system.Debug('RN respWrap1.sf_id ==>'+respWrap1.sf_id);
                                    if(respWrap1.status_code=='200' ){
                                        Inventory__c inv = new Inventory__c();
                                        inv.id = respWrap1.sf_id;
                                        inv.OIC_Paas_Id__c=respWrap1.paas_id;
                                        updateInventoryLst.add(inv);
                                    }
                                    LogList.add(Logger.createIntegrationLog('INTEGRATION', payloadString, responseStr,'Integration Callout', respWrap1.sf_id,  'PM_PropertyMasterService1', 'postData','Success', false));
                                }
                            }
                            
                        }
                }else{
                    system.debug('PM_REV_RECOG Response>>'+response);
                    LogList.add(Logger.createIntegrationLog('INTEGRATION', payloadString, responseStr,'Integration Callout Exception', payload[0].RecordId,  'PM_PropertyMasterService2', 'postData','Failure', false));
                }
            }
            
        }catch(exception ex){
            system.debug('ex>>'+ex.getmessage());
             LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        }finally {
            system.debug('LogList>>'+LogList);
            system.debug('updateInventoryLst>>'+updateInventoryLst);
            
            if(LogList!=null && LogList.size()>0)
            insert LogList;
            if(updateInventoryLst!=null && updateInventoryLst.size()>0)
                update updateInventoryLst;
        }
    }

    public class ResponseBodyWrap {
		Public String paas_id;	
        Public String sf_id;
		Public String message;
		Public String status_code;
    }
}