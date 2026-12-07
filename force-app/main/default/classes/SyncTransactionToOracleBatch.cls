global class SyncTransactionToOracleBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    global void execute(SchedulableContext SC) {
        Database.executeBatch(new SyncTransactionToOracleBatch());
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Define the query to get the invoices to sync
        String query = Label.TransactionSyncBatchQuery;
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        List<Transaction__c> transList = (List<Transaction__c>)scope;
        List<Id> syncObjIdLst1 = new List<Id>();
        List<Id> syncObjIdLst2 = new List<Id>();
        List<Id> syncObjIdLstforCMApp = new List<Id>();
        List<Id> syncObjIdLstforCMUnApp = new List<Id>();

        for (Transaction__c tr : transList) {
            if(tr.Receipt__c!= null && (tr.Invoice_Item__c != null  || tr.Debit_Memo__c != null)){
                if(tr.Amount_Number__c>=0){
                    syncObjIdLst1.add(tr.id);
                }
                else if(tr.Amount_Number__c<0 ){
                    syncObjIdLst2.add(tr.id);
                }
            }
            if(tr.Credit_Memo__c!= null && (tr.Invoice_Item__c != null  || tr.Debit_Memo__c != null)){
                if(tr.Amount_Number__c>=0){
                    syncObjIdLstforCMApp.add(tr.id);
                }
                else if(tr.Amount_Number__c<0 ){
                    syncObjIdLstforCMUnApp.add(tr.id);
                }
            }
        }

        try 
        {
            if(syncObjIdLst1.size() > 0)
                JLPaymentCalloutService.RecieptCallout(syncObjIdLst1,'Application');

            if(syncObjIdLst2.size() > 0)
                JLPaymentCalloutService.RecieptCallout(syncObjIdLst2,'Unapplication'); 
            
            if(syncObjIdLstforCMApp.size() > 0)
                JLPaymentCalloutService.CreditMemoCallout(syncObjIdLstforCMApp,'Application');

            if(syncObjIdLstforCMUnApp.size() > 0)
                JLPaymentCalloutService.CreditMemoCallout(syncObjIdLstforCMUnApp,'Unapplication');

        }catch (Exception e) {
            System.debug('Error syncing invoice: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext BC) {
        // Optionally send a notification or log the result
        System.debug('SyncCMToOracleBatch has completed.');
    }
}