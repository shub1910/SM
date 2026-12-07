trigger MerchantSettlementTrigger on Merchant_Settlement__c (after insert, after update,before insert,before update) {
    TriggerDispatcher.run(new MerchantSettlementTriggerHandler(), 'Merchant_Settlement__c'); 
}