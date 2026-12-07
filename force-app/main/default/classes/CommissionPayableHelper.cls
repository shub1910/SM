public class CommissionPayableHelper {
	
	public static void commissionPayableSyncCallout(Map<Id, CommissionPayable__c> newMap, Map<Id, CommissionPayable__c> oldMap){
		List<CommissionPayable__c> commmPayablesToSynch = new List<CommissionPayable__c>();
		for(CommissionPayable__c obj : newMap.values()){
			if((oldMap == null && obj.Synch_to_Oracle__c == true ) || 
				(oldMap != null && obj.Synch_to_Oracle__c == true && oldMap.get(obj.Id).Synch_to_Oracle__c == false )){
				commmPayablesToSynch.add(obj);
				
			}
        }

		APCommissionHandler.CommissionPayableSyncCallout(commmPayablesToSynch);
	}
}