trigger CaseTrigger on Case (before insert, before update, after insert, after update, before delete, after Delete) {
    CaseTriggerHandler handler = new CaseTriggerHandler(trigger.new, trigger.old, trigger.newMap, trigger.oldMap, trigger.isInsert, 
                                                                                    trigger.isUpdate, trigger.isDelete, trigger.isUndelete);
    Boolean disabled =  FeatureManagement.checkPermission('BypassTrigger');
    if(disabled){
        return;
    }else{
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
                //FieldTrackingHandler.logChanges(Trigger.new, Trigger.oldMap);

            }else if(trigger.isUpdate){
                handler.AfterUpdateEvent();
                //CaseTriggerHelper.processRefundAmount(trigger.new, trigger.oldMap);
                CaseTriggerHelperToUpdateSPA.updateSPASignedOnCase(trigger.new, trigger.oldMap);
                //FieldTrackingHandler.logChanges(Trigger.new, Trigger.oldMap);
                UpdatePDCData.processApprovedCases(Trigger.new, Trigger.oldMap);
                CaseTriggerHelper.createCMAndDMForFGRFundTransfer(Trigger.new, Trigger.oldMap);
            }else if(trigger.isDelete){
                handler.AfterDeleteEvent();
            }else if(trigger.isUndelete){
                handler.AfterUndeleteEvent();
            }
        }
    }            
}