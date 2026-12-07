trigger DDSTrigger on DDS__c (after insert, after update) {
    TriggerDispatcher.run(new DDSTriggerHandler(), 'DDS__c');
}