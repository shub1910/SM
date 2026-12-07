trigger DealExceptionRequestTrigger on Deal_Exception_Request__c (after update, before insert, before update) {
    if (Trigger.isAfter && Trigger.isUpdate) {
        DERTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
    }
    
    // MS - V 1.1
    if (Trigger.isBefore) {

        if (Trigger.isInsert) {
            DERTriggerHandler.handleBeforeInsert(Trigger.new);
        }

        if (Trigger.isUpdate) {
            DERTriggerHandler.HandleBeforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }

}