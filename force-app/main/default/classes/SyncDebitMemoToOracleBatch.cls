global class SyncDebitMemoToOracleBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    global void execute(SchedulableContext SC) {
        Database.executeBatch(new SyncDebitMemoToOracleBatch(), 1);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Define the query to get the invoices to sync
        String query = Label.DebitMemoSyncBatchQuery;
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        List<Debit_Memo__c> dmList = (List<Debit_Memo__c>)scope;
        List<Id> dmId = new List<Id>();

        for (Debit_Memo__c dm : dmList) {
            dmId.add(dm.Id);
        }

        try 
        {
          JLPaymentCalloutService.DebitMemoCallout(dmId);        
        }catch (Exception e) {
            System.debug('Error syncing invoice: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext BC) {
        // Optionally send a notification or log the result
        System.debug('SyncCMToOracleBatch has completed.');
    }
}