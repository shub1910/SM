trigger FurniturePackageTrigger on Furniture_Package__c (before insert, before update, after insert, after update) {
    if (FurniturePackageHandler.byPassFPtrigger) {
        return;
    }
    
    if (Trigger.isBefore) {
        if (Trigger.isInsert || Trigger.isUpdate) {
            FurniturePackageHandler.handleDefaultDP(Trigger.new, Trigger.isUpdate ? Trigger.oldMap : null);
        }
    }

    if (Trigger.isAfter) {
        if (Trigger.isInsert || Trigger.isUpdate) {
            //FurniturePackageHandler.handleDefaultDP(Trigger.new);
        }
    }
}