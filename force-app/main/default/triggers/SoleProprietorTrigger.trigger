trigger SoleProprietorTrigger on Sole_Proprietor__c (before insert, before update) {
	TriggerDispatcher.run(new SoleProprietorTriggerHandler(), 'Sole_Proprietor__c'); 
}