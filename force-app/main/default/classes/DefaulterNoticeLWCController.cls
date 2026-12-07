public class DefaulterNoticeLWCController {
    
    public DefaulterNoticeLWCController() {
        
    }
    
    @AuraEnabled(cacheable=true)
    public static String getCustomerUnitsAndGenerateNotice(String callingListId){
        System.debug('callingListId ::::: '+callingListId);
        String result = 'error';
        Map<Id,Calling_List__c> callingUnitMap;
        try {
            callingUnitMap = new Map<Id,Calling_List__c>([SELECT Id,Customer_Unit__c, Customer_Unit__r.Project__r.Project_Code__c FROM Calling_List__c WHERE Id = :callingListId]);
            system.debug('callingUnitMap ::::: '+ callingUnitMap);
            if(!callingUnitMap.isEmpty()){
                
                string sessionId = userInfo.getSessionId(); //getSessionId(username,password);
                System.debug('sessionId '+sessionId);

                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = sessionId;
                
                    lm.requests.add(new Loop.loopMessage.loopMessageRequest( callingUnitMap.values()[0].Customer_Unit__c, 'a0pdx000000CUojAAG', new Map<string, string> { 'deploy' => 'a0ndx000000R4U9AAK' } ));
                
                //Exception__c excSucc = Logger.createSObjectLog('DEBUG',null,json.serialize(lm),'LM Data', null,'','',true);
                // SEND ALL DDP RUN REQUESTS IN A SINGLE CALL OUT
                lm.sendAllRequests();
                //CreateDrawloopDoc.createDoc(callingUnitMap.keySet(), callingUnitMap.values()[0].Customer_Unit__r.Project__r.Project_Code__c, null,null,'Defaulter Notice');
            }
            
            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static String getCustomerUnitsAndGenerateNoticeDLD(String CaseId){
        System.debug('CaseId ::::: '+CaseId);
        String result = 'error';
        Map<Id,Case> callingUnitMap;
        try {
            callingUnitMap = new Map<Id,Case>([SELECT Id,Existing_Customer_Unit__c, Existing_Customer_Unit__r.Project__r.Project_Code__c FROM Case WHERE Id = :CaseId]);
            system.debug('callingUnitMap ::::: '+ callingUnitMap);
            if(!callingUnitMap.isEmpty()){
                
                string sessionId = userInfo.getSessionId(); //getSessionId(username,password);
                System.debug('sessionId '+sessionId);

                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = sessionId;
                
                    lm.requests.add(new Loop.loopMessage.loopMessageRequest( callingUnitMap.values()[0].Existing_Customer_Unit__c, 'a0pdx000000CEf7AAG', new Map<string, string> { 'deploy' => 'a0ndx000000Qd49AAC' } ));
                
                
                lm.sendAllRequests();
               
            }
            
            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
}