trigger FGRTrigger on Fixed_Guaranteed_Returns__c (after insert, before update, after update) {
    if(Trigger.isBefore && Trigger.isUpdate) {
        FGRTriggerHandler.handleBeforerUpdate(Trigger.new, Trigger.oldMap);
        FGRTriggerHandler.checkValidations(Trigger.new, Trigger.oldMap);
    }	
    
}