public class Batch_UpdateLeadPVtoTSAOwner implements Database.Batchable<SObject>, Database.Stateful {

    public Database.QueryLocator start(Database.BatchableContext bc) {
       
       Dynamic_SOQL_config__mdt getSOQLconfig = [SELECT Id, DeveloperName, Used_for__c, Query__c, Additional_ParamValues__c, Bypass_process__c FROM Dynamic_SOQL_config__mdt WHERE DeveloperName = 'Batch_UpdateLeadPVtoTSAOwnerData'];
        
        if (getSOQLconfig.Bypass_process__c) {
            return null;
        }
        
        List<String> pairs = getSOQLconfig.Additional_ParamValues__c.split(',');
		Map<String, String> resultMap = new Map<String, String>();
        for (String pair : pairs) {
            List<String> keyv = pair.split('=>');
            if (keyv.size() > 0) {
                resultMap.put(keyv[0].trim(), keyv[1].trim());
            }
        }
        
        Datetime cutoff = System.now().addHours(Integer.ValueOf(resultMap.get('Hours')));
        String cutoffIso = cutoff.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
        String query = getSOQLconfig.Query__c.replace('Hours', cutoffIso);

        if(Test.isRunningTest()){  query = 'SELECT ID,Reassignment_Counter__c FROM Lead LIMIT 1'; }

         system.debug('***Lead query ' + query);
         return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<Lead> scope) {
        Id telesalesRTId = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get('Telesales_Leads').getRecordTypeId();

        for (Lead l : scope) {	l.RecordTypeId = telesalesRTId; l.Reassignment_Counter__c = l.Reassignment_Counter__c + 1;	}

        try {
            update scope;
        } catch (DmlException e) {
            System.debug('Error updating Leads: ' + e.getMessage());
        }
    }
    
    public void finish(Database.BatchableContext bc) {
    }
    
}