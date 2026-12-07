trigger RecordTriggerEventTrigger on Record_Trigger_Event__e (after insert) {

    List<Record_Trigger_Event__e> rejectionResetEvents = new List<Record_Trigger_Event__e>();

    for (Record_Trigger_Event__e evt : Trigger.new) {
        if (evt.Type__c == 'INVENTORY_REJECTION_RESET') {
            rejectionResetEvents.add(evt);
        }
    }


    if (!rejectionResetEvents.isEmpty()) {
         InventoryTriggerHandler.handlePriceRejectEvnet(rejectionResetEvents);
    }
}