/******************************************************************************************************************************
* Classname        : LeadTrigger
* TestClasses      : 
* Author           : arundhati.bhure@dxfuturetech.com
* ==================================================================================================================
* ver      Date            Author              Description
* 1.0      02-Sep-2024     Arundhati           Class Creation and Added the logic for duplicate identification
*******************************************************************************************************************************/
trigger LeadTrigger on Lead (before insert, before update, after insert, after Update) {
    
    if(LeadTriggerHandler.bypassTrigger){
        return;
    }
    Boolean isPhoneMaskingBypassed = System.Label.Bypass_Phone_Masking == 'true';
    //v1.0 Changes starts here
    if(trigger.isBefore && trigger.isInsert){
        LeadTriggerHandler.setDefaultValues(trigger.new); // Needs Review - Comment By Deepak
        LeadTriggerHandler.setInitiatedPV(trigger.new);
        LeadDuplicateCheck.findDuplicateLead(trigger.new); 
    }
    //v1.0 Changes ends here 
    
    if(trigger.isafter && trigger.isInsert) {
        LeadTriggerHandler.sendLeadsToRR(trigger.new,null ,false);
        if(!isPhoneMaskingBypassed) {
            LeadTriggerHandler.maskPhoneNumbersOnInsert(trigger.new);
        }
        CountryTimezoneHelper.updateTimezoneForRecords(trigger.new);
    }
    if(trigger.isBefore && trigger.isUpdate){
        LeadTriggerHandler.setDefaultValuesBeforeUpdate(trigger.new,trigger.oldMap); 
    }
    
    if(trigger.isAfter && trigger.isUpdate){
        LeadTriggerHandler.sendLeadsToRR(trigger.new,trigger.oldMap ,true);
        LeadTriggerHandler.createSalesLeadFromTeleSales(trigger.new,trigger.oldMap);
        LeadTriggerHandler.retainOldOwnerReadAccess(trigger.new,trigger.oldMap);
        FieldTrackingHandler.logChanges(Trigger.new, Trigger.oldMap);
        if(!isPhoneMaskingBypassed) {
            LeadTriggerHandler.maskPhoneNumbersOnUpdate(trigger.new,trigger.oldMap);
        }
        LeadTriggerHandler.handleLeadOwnerChanged(trigger.new,trigger.oldMap);
        LeadTriggerHandler.handleCallbackDateChanged(trigger.new,trigger.oldMap);
    }
    
}