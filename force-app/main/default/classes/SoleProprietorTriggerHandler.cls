public class SoleProprietorTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) {
        validateOverlappingDates((List<Sole_Proprietor__c>)newList);
    }

    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id, SObject> newMap) {}

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        validateOverlappingDates((List<Sole_Proprietor__c>)newList);
    }
    
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {}
    public void executeBeforeDeleteTrigger(Map<Id, SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id, SObject> oldMap) {}
    
    public static void validateOverlappingDates(List<Sole_Proprietor__c> newList) {
        Set<Id> accountIds = new Set<Id>();
        
        for(Sole_Proprietor__c sp : newList) {
            if(sp.Is_Active__c && sp.Account__c != null) {
                accountIds.add(sp.Account__c);
            }
        }
        
        if(accountIds.isEmpty()) {
            return;
        }
        
        List<Sole_Proprietor__c> existingRecords = [
            SELECT Id, Account__c, Effective_From_Date__c, Effective_To_Date__c 
            FROM Sole_Proprietor__c 
            WHERE Account__c IN :accountIds 
              AND Is_Active__c = true
        ];
        
        Map<Id, List<Sole_Proprietor__c>> accountToRecordsMap = new Map<Id, List<Sole_Proprietor__c>>();
        
        for (Sole_Proprietor__c existing : existingRecords) {
            if (!accountToRecordsMap.containsKey(existing.Account__c)) {
                accountToRecordsMap.put(existing.Account__c, new List<Sole_Proprietor__c>());
            }
            accountToRecordsMap.get(existing.Account__c).add(existing);
        }
        
        for(Sole_Proprietor__c sp : newList) {
            
            if(!sp.Is_Active__c || sp.Account__c == null || sp.Effective_From_Date__c == null) {
                continue;
            }
            
            List<Sole_Proprietor__c> recordsToCompare = accountToRecordsMap.get(sp.Account__c);
            if (recordsToCompare == null) {
                recordsToCompare = new List<Sole_Proprietor__c>();
                accountToRecordsMap.put(sp.Account__c, recordsToCompare);
            }
            
            Boolean hasOverlap = false;
            
            for(Sole_Proprietor__c compareTo : recordsToCompare) {
                if(sp.Id != null && sp.Id == compareTo.Id) {
                    continue;
                }
                
                Boolean startsBeforeOtherEnds = (compareTo.Effective_To_Date__c == null || sp.Effective_From_Date__c <= compareTo.Effective_To_Date__c);
                Boolean endsAfterOtherStarts  = (sp.Effective_To_Date__c == null || sp.Effective_To_Date__c >= compareTo.Effective_From_Date__c);
                
                if (startsBeforeOtherEnds && endsAfterOtherStarts) {
                    sp.addError('An active Sole Proprietor record already exists for this date range. Adjust the effective dates or deactivate the existing record.');
                    hasOverlap = true;
                    break;
                }
            }
             
            if (!hasOverlap) {
                recordsToCompare.add(sp);
            }
        }
    }
}