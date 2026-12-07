/**
 * Auto Generated and Deployed by the MoEngage Sync Tool Package (moengage)
**/
trigger moengage_LeadTrigger on Lead (before insert, before update, after insert, after update) {
    Boolean runSync = Boolean.valueOf(System.Label.MoEngage_Sync_Enable_Lead);
    if(runSync){
       moengage.SyncHandler.triggerHandler();
    }
}