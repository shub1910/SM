/*
Trigger Name: TaskTrigger
Trigger Description: Trigger on Task object
Author: Karishma
Created Date: 06/12/2023
*/
trigger TaskTrigger on Task(before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    Boolean disabled =  FeatureManagement.checkPermission('BypassTrigger');
    if(disabled){
        return;
    }
    TaskTriggerHandler handler = new TaskTriggerHandler(trigger.new, trigger.old, trigger.newMap, trigger.oldMap, trigger.isInsert, 
                                                        trigger.isUpdate, trigger.isDelete, trigger.isUndelete);
    CollectionTaskTriggerHandler Collectionhandler = new CollectionTaskTriggerHandler();
    
    
    if(trigger.isBefore){
        if(trigger.isInsert){
            handler.BeforeInsertEvent();
            TaskHandler.updateDuedateOnTask(Trigger.new);
        }else if(trigger.isUpdate){
            Collectionhandler.validateTaskCompletion(Trigger.new, Trigger.oldMap);
            TaskHandler.getValidData(Trigger.new, Trigger.oldMap, Trigger.newMap);
            handler.BeforeUpdateEvent();
        }else if(trigger.isDelete){
            handler.BeforeDeleteEvent();
        }
    }else if(trigger.isAfter){
        if(trigger.isInsert){
            handler.AfterInsertEvent();
        }else if(trigger.isUpdate){//Added by vikas 08/04 to stop recursion
            Collectionhandler.createNextSequenceTask(Trigger.new, Trigger.oldMap);
            handler.AfterUpdateEvent();
            /*  }else if(trigger.isDelete){
handler.AfterDeleteEvent();
}else if(trigger.isUndelete){
handler.AfterUndeleteEvent();	*/
        } 
    }
}