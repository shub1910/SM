trigger APInvoiceTrigger on AP_Invoice__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    Boolean disabled =  FeatureManagement.checkPermission('BypassTrigger');
    if(disabled){
        return;
    }else{
        APInvoiceTriggerHandler handler = new APInvoiceTriggerHandler(trigger.new, trigger.old, trigger.newMap, trigger.oldMap, trigger.isInsert, 
                                                                              trigger.isUpdate, trigger.isDelete, trigger.isUndelete);
        /*if(trigger.isBefore){
            if(trigger.isInsert){
                handler.BeforeInsertEvent();
            }else if(trigger.isUpdate){
                handler.BeforeUpdateEvent();
            }else if(trigger.isDelete){
                handler.BeforeDeleteEvent();
            }
        }*/
		if(trigger.isAfter){
            if(trigger.isInsert){
                handler.AfterInsertEvent();
            }else if(trigger.isUpdate){
                handler.AfterUpdateEvent();
            }
            /*else if(trigger.isDelete){
                handler.AfterDeleteEvent();
            }else if(trigger.isUndelete){
                handler.AfterUndeleteEvent();
            }*/
        }
    }
}