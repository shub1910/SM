/*
Trigger Name: PaymentLineItemTrigger
Trigger Description: Trigger on Payment_Line_Item__c object
Author: 
Created Date: 12/11/2024
*/
trigger PaymentLineItemTrigger on Payment_Line_Item__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    Boolean disabled =  FeatureManagement.checkPermission('BypassTrigger');
    if(disabled){
        return;
    }else{
        PaymentLineItemTriggerHandler handler = new PaymentLineItemTriggerHandler(trigger.new, trigger.old, trigger.newMap, trigger.oldMap, trigger.isInsert, 
                                                                              trigger.isUpdate, trigger.isDelete, trigger.isUndelete);
        if(trigger.isBefore){
            if(trigger.isInsert){
                handler.BeforeInsertEvent();
            }else if(trigger.isUpdate){
                handler.BeforeUpdateEvent();
            }else if(trigger.isDelete){
                handler.BeforeDeleteEvent();
            }
        }else if(trigger.isAfter){
            if(trigger.isInsert){
                handler.AfterInsertEvent();
            }else if(trigger.isUpdate){
                handler.AfterUpdateEvent();
            }else if(trigger.isDelete){
                handler.AfterDeleteEvent();
            }else if(trigger.isUndelete){
                handler.AfterUndeleteEvent();
            }
        }
    }
    
}