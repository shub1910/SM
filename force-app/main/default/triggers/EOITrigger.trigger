trigger EOITrigger on EOI__c (before update, before insert, after update) {

    if(trigger.isUpdate) {
        if(trigger.isBefore) {
            EOITriggerHandler.checkNeedforInfo(trigger.new, trigger.oldMap);
        } 
        
        // else if(trigger.isAfter) {
        //     EOITriggerHandler.createReceiptRecords(trigger.new, trigger.oldMap);
        // }
    }
    
    if (trigger.isInsert) {
        if(trigger.isBefore) {
            EOITriggerHandler.updateManagers(trigger.new);
            EOITriggerHandler.calculateTAT(trigger.new);
        }
    }

}