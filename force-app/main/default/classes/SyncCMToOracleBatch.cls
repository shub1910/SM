global class SyncCMToOracleBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    global void execute(SchedulableContext SC) {
        Database.executeBatch(new SyncCMToOracleBatch(), 1);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Define the query to get the invoices to sync
        String query = Label.CreditMemoSyncBatchQuery;
        return Database.getQueryLocator(query);
        
    }

    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        List<Credit_Memo__c> cmList = (List<Credit_Memo__c>)scope;
        List<Id> cmId = new List<Id>();

        for (Credit_Memo__c cm : cmList) {
            cmId.add(cm.Id);
        }

        try 
        {
          JLPaymentCalloutService.CreditMemoCallout(cmId,'');          
        }catch (Exception e) {
            System.debug('Error syncing invoice: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext BC) {
        // Optionally send a notification or log the result
        System.debug('SyncCMToOracleBatch has completed.');
    }
}