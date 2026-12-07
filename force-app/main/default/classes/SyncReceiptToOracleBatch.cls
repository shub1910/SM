global class SyncReceiptToOracleBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    global void execute(SchedulableContext SC) {
        Database.executeBatch(new SyncReceiptToOracleBatch(), 1);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Define the query to get the invoices to sync
        String query = Label.ReceiptSyncBatchQuery;
        return Database.getQueryLocator(query);
        
    }

    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        List<Receipt__c> recList = (List<Receipt__c>)scope;
        List<Id> recId = new List<Id>();

        for (Receipt__c rec : recList) {
            recId.add(rec.Id);
        }

        try 
        {
          JLPaymentCalloutService.RecieptCallout(recId,'Identified');            
        }catch (Exception e) {
            System.debug('Error syncing invoice: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext BC) {
        // Optionally send a notification or log the result
        System.debug('SyncInvoiceToOracleBatch has completed.');
    }
}