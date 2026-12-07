trigger TerminationNoticeTrigger on Termination_Notices__c (after insert, before update, after update) {

     if (Trigger.isAfter && Trigger.isInsert) {
        TerminationNoticeTriggerHandler.handleAfterInsert(Trigger.new);
    }
    
    if (Trigger.isBefore && Trigger.isUpdate) {
       
        TerminationNoticeTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.OldMap);
    }
    
    if (Trigger.isAfter && Trigger.isUpdate) {
       
        TerminationNoticeTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.OldMap);
    }
}