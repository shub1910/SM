trigger BankTransactionTrigger on Bank_Transaction__c (before insert, after insert, before update, after update, before delete, after delete) {
    TriggerDispatcher.run(new BankTransactionTriggerHandler(), 'Bank_Transaction__c'); 
}