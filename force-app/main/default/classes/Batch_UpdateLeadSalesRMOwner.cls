global class Batch_UpdateLeadSalesRMOwner implements Database.Batchable<SObject>, Database.Stateful {

    global Database.QueryLocator start(Database.BatchableContext bc) {
		
        Dynamic_SOQL_config__mdt getSOQLconfig = [SELECT Id, DeveloperName, Used_for__c, Query__c, Additional_ParamValues__c, Bypass_process__c FROM Dynamic_SOQL_config__mdt WHERE DeveloperName = 'Batch_UpdateLeadSalesRMOwnerData'];
        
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
        
         system.debug('***Lead query ' + query);
         return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<Lead> lstLead) {
        
      	Map<Id, Lead> leadMap = new Map<Id, Lead>();
        for (Lead lead : lstLead) {
            leadMap.put(lead.Id, lead);
        }
        
        system.debug('***Lead  :' + lstLead);
      	LeadTriggerHandler.performLoadBalancedAndRRAssignment(lstLead, leadMap);
        system.debug('***Lead Size ()' + lstLead.size());
    }

    global void finish(Database.BatchableContext bc) {
    }
}