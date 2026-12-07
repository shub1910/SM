trigger AgentOnboardingTrigger on Agency_Onboarding__c (before insert, after update, after insert) {
    
    if (Trigger.isAfter && Trigger.isInsert) {
        AgentOnboardingTriggerHandler.afterInsert(Trigger.new, Trigger.oldMap);
    }
    
    if (Trigger.isAfter && Trigger.isUpdate) {
        AgentOnboardingTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
    }
}