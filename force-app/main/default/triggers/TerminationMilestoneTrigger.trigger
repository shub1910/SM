trigger TerminationMilestoneTrigger on Termination_Milestone__c (before update,after update) {
   
    // --- Add this check to prevent recursion from the batch ---
    if (TriggerContext.isRunningBatchProcess) {
        return; // Exit the trigger immediately if called from the batch
    }
    
   
    if (Trigger.isBefore && Trigger.isUpdate) {
        TerminationMilestoneTriggerHandler.validateAttachments(Trigger.new, Trigger.oldMap);
    }
    
    if (Trigger.isAfter && Trigger.isUpdate) {
        system.debug('status changes');
        TerminationMilestoneTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}