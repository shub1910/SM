public class APCreditMemoTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) {}

    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id, SObject> newMap) {
        syncToOracle((List<AP_Credit_Memo__c>) newList, null);
    }

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        syncToOracle((List<AP_Credit_Memo__c>) newList, (Map<Id, AP_Credit_Memo__c>)oldMap);
    }
    public void executeBeforeDeleteTrigger(Map<Id, SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id, SObject> oldMap) {}
    
    public static void syncToOracle(List<AP_Credit_Memo__c> newList, Map<Id, AP_Credit_Memo__c> oldMap) {
        List<String> apCreditMemoIdList = new List<String>();
    
        for(AP_Credit_Memo__c apcm : newList) {
            if(oldMap == null) {
                if(apcm.Sync_AP_Credit_Memo_to_Oracle__c && apcm.AP_Invoice__c != null) {
                    apCreditMemoIdList.add(apcm.Id);
                }
    
            } else {
                AP_Credit_Memo__c oldRec = oldMap.get(apcm.Id);
    
                if(apcm.Sync_AP_Credit_Memo_to_Oracle__c == true && oldRec.Sync_AP_Credit_Memo_to_Oracle__c != true && apcm.Oracle_AP_CM_Id__c == null && apcm.AP_Invoice__c != null) {
                    apCreditMemoIdList.add(apcm.Id);
                }
            }
        }
    
        if(!apCreditMemoIdList.isEmpty()) {
            InvoiceCreationOutbound.apCMCalloutFromFGRdetails(apCreditMemoIdList);
        }
    }
}