/**
 * Auto Generated and Deployed by the MoEngage Sync Tool Package (moengage)
**/
trigger moengage_Customer_UnitTrigger on Customer_Unit__c (before insert, before update, after insert, after update) {
    moengage.SyncHandler.triggerHandler();
}