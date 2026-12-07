/**
 * @Name         : DDSTriggerHandler
 * @Description  : Dispatcher class for DDS__c trigger. Follows the existing TriggerDispatcher pattern
 *                 used by all other objects in the org (e.g., BankTransactionTriggerHandler).
 *                 On after insert, delegates to DDSTriggerHelper to create Receipt records.
 * @Author       : Akshay Khairnar
 * @Created On   : 28 May, 2026
 * @Modification Log :
 *==============================================================================
 * Ver | Date          | Author          | Modification
 *==============================================================================
 * 1.0 | 28 May, 2026  | Akshay Khairnar | Initial Version — Added by Akshay
 **/
// Added by Akshay — DDS Trigger Handler, mirrors BankTransactionTriggerHandler structure
public class DDSTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) {}

    // Added by Akshay — On DDS insert, trigger receipt creation via DDSTriggerHelper
    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id, SObject> newMap) {
        DDSTriggerHelper.handleAfterInsert((List<DDS__c>) newList);
    }

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        DDSTriggerHelper.handleAfterUpdate((List<DDS__c>) newList, (Map<Id, DDS__c>) oldMap);
    }
    public void executeBeforeDeleteTrigger(Map<Id, SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id, SObject> oldMap) {}
}