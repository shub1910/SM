public class TransactionTriggerHelper {
    // Added By Akshay - Bypass flag and map to prevent 'Too many queueable jobs' limits during FT Case Closure
    public static Boolean bypassQueueable = false;
    public static Map<String, List<SObject>> pendingIntegrationRecords = new Map<String, List<SObject>>();
    
    public static void syncToOracle(Map<Id, Transaction__c> newMap, Map<Id, Transaction__c> oldMap){
        List<Transaction__c> RecApplyLst = new List<Transaction__c>();
        List<Transaction__c> RecUnapplyLst = new List<Transaction__c>();
        List<Transaction__c> CmApplyLst = new List<Transaction__c>();
        List<Transaction__c> CmUnapplyLst = new List<Transaction__c>();
        
        for(Transaction__c obj : newMap.values()){
            
            if(obj.Receipt__c != null && !obj.IsMigrated__c && (obj.Invoice_Item__c != null  || obj.Debit_Memo__c != null)){
                if((oldMap == null && obj.Sync_Transaction_to_Oracle__c == true ) || 
                   (oldMap != null && obj.Sync_Transaction_to_Oracle__c == true && oldMap.get(obj.Id).Sync_Transaction_to_Oracle__c==false )){
                       
                       if(obj.Amount_Number__c>=0 ){ // Apply
                           RecApplyLst.add(obj);
                       }
                       else if(obj.Amount_Number__c<0 ){ // UnApply
                           RecUnapplyLst.add(obj);
                       }
                   }
            }
            if(obj.Credit_Memo__c != null && !obj.IsMigrated__c && (obj.Invoice_Item__c != null  || obj.Debit_Memo__c != null)){
                if((oldMap == null && obj.Sync_Transaction_to_Oracle__c == true ) || 
                   (oldMap != null && obj.Sync_Transaction_to_Oracle__c == true && oldMap.get(obj.Id).Sync_Transaction_to_Oracle__c==false )){
                       
                       if(obj.Amount_Number__c>=0 ){ // Apply
                           CmApplyLst.add(obj);
                       }
                       else if(obj.Amount_Number__c<0 ){ // UnApply
                           CmUnapplyLst.add(obj);
                       }
                   }
            }
            
        }
        Map<String, List<SObject>> integrationTypeToRecords = new Map<String, List<SObject>>();
        
        if(!RecApplyLst.isEmpty()){          
            integrationTypeToRecords.put('ReceiptApplySync_2Oracle',RecApplyLst);
        }
        if(!RecUnapplyLst.isEmpty() ){
            integrationTypeToRecords.put('ReceiptUnapplySync_2Oracle',RecUnapplyLst);
        }
        if(!CmApplyLst.isEmpty()){
            integrationTypeToRecords.put('CreditApplySync_2Oracle',CmApplyLst);
        }
        if(!CmUnapplyLst.isEmpty() ){
            integrationTypeToRecords.put('CreditUnapplySync_2Oracle',CmUnapplyLst);
        }
        
        if(integrationTypeToRecords!=null && integrationTypeToRecords.size()>0){
            // Added By Akshay - Accumulate records for later enqueueing to avoid Queueable limits
            if (bypassQueueable) {
                for (String key : integrationTypeToRecords.keySet()) {
                    if (!pendingIntegrationRecords.containsKey(key)) {
                        pendingIntegrationRecords.put(key, new List<SObject>());
                    }
                    pendingIntegrationRecords.get(key).addAll(integrationTypeToRecords.get(key));
                }
            } else {
                System.enqueueJob(new IntegrationHandlerBulkRecursive(integrationTypeToRecords)); 
            }
        }
        
    }
    
    /*public static void checkValidGLDateForTransaction(List<Transaction__c> newList){
List<GL_Period_Master__c> glPeriodMasters = new List<GL_Period_Master__c>();
Datetime glPeriodStartDate;
Datetime glPeriodEndDate; 
Boolean isGLPeriodOpen = false;
glPeriodMasters = [SELECT Id, Name, Module__c, PeriodStartDate__c, PeriodEndDate__c, Status__c FROM GL_Period_Master__c WHERE Module__c = 'GL' and Status__c = 'Open' LIMIT 1];
if(!glPeriodMasters.isEmpty()){
glPeriodStartDate = glPeriodMasters[0].PeriodStartDate__c;
glPeriodEndDate = glPeriodMasters[0].PeriodEndDate__c;
isGLPeriodOpen = true;
}
for(Transaction__c transactionRec : newList){
if(transactionRec.GL_Date__c != null ){
if(!isGLPeriodOpen){
transactionRec.addError('GL Period is not Open for given GL Date.');
}else if(isGLPeriodOpen && glPeriodStartDate != null && glPeriodEndDate != null && (transactionRec.GL_Date__c < glPeriodStartDate || transactionRec.GL_Date__c > glPeriodEndDate) ){
transactionRec.addError('GL Date of transaction does not lie between GL Period start-end Date.');
}
}

}
}*/
}