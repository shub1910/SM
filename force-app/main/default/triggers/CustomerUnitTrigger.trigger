trigger CustomerUnitTrigger on Customer_Unit__c (before insert, after insert, before update, after update, before delete, after delete) {
    TriggerDispatcher.run(new customerUnitTriggerHandler(), 'Customer_Unit__c');
}