public class BankTransactionTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) {}

    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id, SObject> newMap) {
        BankTransactionTriggerHelper.handleAfterInsert((List<Bank_Transaction__c>) newList);
    }

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    public void executeBeforeDeleteTrigger(Map<Id, SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id, SObject> oldMap) {}
}