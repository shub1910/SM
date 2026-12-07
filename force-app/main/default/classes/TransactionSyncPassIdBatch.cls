global class TransactionSyncPassIdBatch implements Database.Batchable<SObject>, Database.AllowsCallouts {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        
        return Database.getQueryLocator([
            SELECT Id, Receipt__c, Credit_Memo__c, IsMigrated__c,
                   Invoice_Item__c, Debit_Memo__c,
                   Amount_Number__c, Sync_Transaction_to_Oracle__c,
                   OIC_Paas_Id__c
            FROM Transaction__c
            WHERE Sync_Transaction_to_Oracle__c = true
            AND OIC_Paas_Id__c = NULL
        ]);
    }

    global void execute(Database.BatchableContext bc, List<Transaction__c> scope) {
        
        List<Transaction__c> RecApplyLst = new List<Transaction__c>();
        List<Transaction__c> RecUnapplyLst = new List<Transaction__c>();
        List<Transaction__c> CmApplyLst = new List<Transaction__c>();
        List<Transaction__c> CmUnapplyLst = new List<Transaction__c>();

        for(Transaction__c obj : scope){

            // Receipt Logic
            if(obj.Receipt__c != null && !obj.IsMigrated__c &&
               (obj.Invoice_Item__c != null || obj.Debit_Memo__c != null)){

                if(obj.Amount_Number__c >= 0){
                    RecApplyLst.add(obj);
                }
                else if(obj.Amount_Number__c < 0){
                    RecUnapplyLst.add(obj);
                }
            }

            // Credit Memo Logic (Added)
            if(obj.Credit_Memo__c != null && !obj.IsMigrated__c &&
               (obj.Invoice_Item__c != null || obj.Debit_Memo__c != null)){

                if(obj.Amount_Number__c >= 0){
                    CmApplyLst.add(obj);
                }
                else if(obj.Amount_Number__c < 0){
                    CmUnapplyLst.add(obj);
                }
            }
        }

        Map<String, List<SObject>> integrationTypeToRecords = new Map<String, List<SObject>>();

        // Receipt
        if(!RecApplyLst.isEmpty()){
            integrationTypeToRecords.put('ReceiptApplySync_2Oracle', RecApplyLst);
        }
        if(!RecUnapplyLst.isEmpty()){
            integrationTypeToRecords.put('ReceiptUnapplySync_2Oracle', RecUnapplyLst);
        }

        // Credit Memo
        if(!CmApplyLst.isEmpty()){
            integrationTypeToRecords.put('CreditApplySync_2Oracle', CmApplyLst);
        }
        if(!CmUnapplyLst.isEmpty()){
            integrationTypeToRecords.put('CreditUnapplySync_2Oracle', CmUnapplyLst);
        }

        // Callout via Queueable
        if(!integrationTypeToRecords.isEmpty()){
            System.enqueueJob(new IntegrationHandlerBulkRecursive(integrationTypeToRecords));
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('Transaction Sync Batch Completed');
    }
}