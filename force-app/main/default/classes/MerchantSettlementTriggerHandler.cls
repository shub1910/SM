public class MerchantSettlementTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) {}

    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id, SObject> newMap) {
        doCalloutForMSBankCharges((List<Merchant_Settlement__c>) newList, null);
    }

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        doCalloutForMSBankCharges((List<Merchant_Settlement__c>) newList, (Map<Id, Merchant_Settlement__c>) oldMap);
    }
    public void executeBeforeDeleteTrigger(Map<Id, SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id, SObject> oldMap) {}
    
    public void doCalloutForMSBankCharges(List<Merchant_Settlement__c> newList, Map<Id, Merchant_Settlement__c> oldMap) {
        List<Merchant_Settlement__c > merchantSettlemtIdList = new List<Merchant_Settlement__c >();
        for (Merchant_Settlement__c ms : newList) {
                if((ms.Sync_to_Oracle__c == true && oldMap == null) || 
                (oldMap != null && ms.Sync_to_Oracle__c == true && 
                oldMap.get(ms.Id).Sync_to_Oracle__c ==false)) {
                merchantSettlemtIdList.add(ms);
            }
        }
        
        if(!merchantSettlemtIdList.isEmpty() ) {
           IntegrationService.handleIntegrations('MerchantSettlementSync_2Oracle', merchantSettlemtIdList);               
        }
    }
}