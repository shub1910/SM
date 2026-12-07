public class RevenueRecognitionService {
    static  String MDT_FUSION_TOKEN_SETTING='OIC_Authorization';
    static  String MDT_PM_REVENUE_RECOGNITION_DETAILS ='PM_RevenueRecognition';
    
    @future(callout=true)
    public static void sendCustomerUnitToFusionFutureCall(Set<Id> custUnitIds){
        sendCustomerUnitToFusion(custUnitIds);
    }
    
    public static void sendCustomerUnitToFusion(Set<Id> custUnitIds){
        List<Exception__c> LogList= new List<Exception__c>();
        String responseStr;
        String payloadString;
         
        try{
            List<RevenueRecognitionHelper.RevenueRecognitionWrpr> payload = RevenueRecognitionHelper.getPayloadForCustomerUnit(custUnitIds);
            
            if(payload != null){
                //system.debug('payload[0].lines[0].propertyId>> '+payload[0].lines[0].propertyId);
                payloadString = JSON.serialize(payload);
                payloadString = payloadString.replaceAll('null', '""');
                String authToken = Utility.getBasicAuthToken(MDT_FUSION_TOKEN_SETTING);
                system.debug('payloadString>>'+payloadString);           
                httpResponse response = Utility.OutboundAuthBearerPost(MDT_PM_REVENUE_RECOGNITION_DETAILS, payloadString, authToken);
                responseStr=Utility.getResponseString(response);
                if(response.getStatusCode() == 200){
                    system.debug('response body>> '+response.getBody());
                    LogList.add(Logger.createIntegrationLog('INTEGRATION', payloadString, responseStr,'Integration Callout', payload[0].recordId,  'RevenueRecognitionService', 'postData','Success', false));
                }
                else{
                    system.debug('PM_REV_RECOG Response>>'+response);
                    LogList.add(Logger.createIntegrationLog('INTEGRATION', payloadString, responseStr,'Integration Callout Exception', payload[0].recordId,  'RevenueRecognitionService', 'postData','Failure', false));
                }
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