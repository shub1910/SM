trigger APCreditMemoTrigger on AP_Credit_Memo__c (before insert, after insert, before update, after Update, before delete, after delete) {
	TriggerDispatcher.run(new APCreditMemoTriggerHandler(), 'AP_Credit_Memo__c'); 
}