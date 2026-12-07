global class SyncInvoiceToOracleBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    global void execute(SchedulableContext SC) {
        Database.executeBatch(new SyncInvoiceToOracleBatch(), 1);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Define the query to get the invoices to sync
        return Database.getQueryLocator([
            SELECT Id FROM Invoice__c 
            WHERE OIC_Paas_Id__c = null 
            and Invoice_Category__c ='Actual' 
            and Is_Migrated__c = false 
            and Transaction_Type__c != null 
            and Customer_Unit__r.Account__r.Account_Number__c !=null
        ]);
    }

    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        List<Invoice__c> invoices = (List<Invoice__c>)scope;
        List<Id> invoiceId = new List<Id>();

        for (Invoice__c invoice : invoices) {
            invoiceId.add(invoice.Id);
        }

        try 
        {
          OracleCalloutController.GLInvoiceCalloutSync(invoiceId);            
        }catch (Exception e) {
            System.debug('Error syncing invoice: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext BC) {
        // Optionally send a notification or log the result
        System.debug('SyncInvoiceToOracleBatch has completed.');
    }
}