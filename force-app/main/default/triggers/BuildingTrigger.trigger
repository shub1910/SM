trigger BuildingTrigger on Building__c (before update, after update) {
    BuildingTriggerHandler handler = new BuildingTriggerHandler();
    if (Trigger.isBefore && Trigger.isUpdate) {
        handler.onBeforeUpdate(Trigger.new, Trigger.oldMap);
    } else if (Trigger.isAfter && Trigger.isUpdate) {
        handler.onAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}