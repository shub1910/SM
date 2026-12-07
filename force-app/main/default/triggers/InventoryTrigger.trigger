/********************************************************************************
 * Class Name   : InventoryTrigger
 * Created date : 
 * Created by   : 
 * Description  : Trigger for Inventory__c object
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 15-10-2025    | Adarsh Puthalath | Added for Field History Tracking
 *************************************************************************************/
trigger InventoryTrigger on Inventory__c (before Insert, after Insert ,before Update, after Update) {
    
    if(InventoryTriggerHandler.byPassInventoryTrigger) {
        return;
    }

    if(Trigger.isInsert && Trigger.isAfter) {
        InventoryTriggerHandler.handleInventorySyncToPropertyMaster(); 
        FieldTrackingHandler.logChanges(Trigger.New, Trigger.oldMap); //v1.1
    }

    if(Trigger.isUpdate && Trigger.isBefore) {
        InventoryTriggerHandler.validateInvetory(Trigger.new, Trigger.oldMap);
        InventoryTriggerHandler.getApprovalCommentOnUpdate(Trigger.new, Trigger.oldMap);
        InventoryTriggerHandler.checkUnvoidedSBStatus(Trigger.oldMap, Trigger.new, Trigger.newMap);
    }
    
    if(Trigger.isUpdate && Trigger.isAfter) {
        InventoryTriggerHandler.sendApproverEmail(Trigger.new, Trigger.oldMap);
        InventorySharingHandler.handleInventorySharing(Trigger.new, Trigger.oldMap);
        InventoryTriggerHandler.handleInventorySyncToPropertyMaster();
        FieldTrackingHandler.logChanges(Trigger.new, Trigger.oldMap); //v1.1
        InventoryTriggerHandler.handleRejectionReset(Trigger.new, Trigger.oldMap);

    }
}