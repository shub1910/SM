trigger BuyerTrigger on Buyer__c (before insert, before update, after insert, after update) {
    TriggerDispatcher.run(new BuyerTriggerHandler(), 'Buyer__c');
}