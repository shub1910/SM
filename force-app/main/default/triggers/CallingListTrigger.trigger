trigger CallingListTrigger on Calling_List__c (before insert, after insert, before update, after update) {
    Collection_CallingListTriggerHandler handler = new Collection_CallingListTriggerHandler();
    
    if(Trigger.isBefore) {
        if(Trigger.isInsert || Trigger.isUpdate) {
            handler.validateCallOutcome(Trigger.new,Trigger.oldMap);
        }
    }
    
    if(Trigger.isAfter && Trigger.isInsert) {
        handler.maskPhoneNumbersOnInsert(Trigger.new);
    }
    
    if(Trigger.isAfter && Trigger.isUpdate) {
        handler.handleCallOutcomeUpdate(Trigger.new, Trigger.oldMap);
        handler.maskPhoneNumbersOnUpdate(trigger.new,trigger.oldMap);
        handler.handleDueAmountZeroedOut(Trigger.new, Trigger.oldMap);
    }
}