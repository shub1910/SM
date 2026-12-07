global class ReceiptOracleResyncBatch implements Database.Batchable<SObject>, Database.AllowsCallouts {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        
        return Database.getQueryLocator([
            SELECT Id, Cheque_Type__c, Is_Migrated__c,
                   Sync_Receipt_to_Oracle__c, Sync_Unidentified_Receipt_to_Oracle__c,
                   Unidentified__c, Customer_KYC_Due__c,
                   OIC_Paas_Id__c, UnIdentifed_OIC_Paas_Id__c
            FROM Receipt__c
            WHERE (Cheque_Type__c = NULL OR Cheque_Type__c != 'PDC')
            AND Is_Migrated__c = false
            AND (
                Sync_Receipt_to_Oracle__c = true
                OR Sync_Unidentified_Receipt_to_Oracle__c = true
            )
            AND (
                (
                    OIC_Paas_Id__c = NULL
                    AND Unidentified__c = false
                    AND Customer_KYC_Due__c = false
                )
                OR
                (
                    UnIdentifed_OIC_Paas_Id__c = NULL
                    AND (
                        Unidentified__c = true
                        OR Customer_KYC_Due__c = true
                    )
                )
            )
        ]);
    }

    global void execute(Database.BatchableContext bc, List<Receipt__c> scope) {
        
        List<Receipt__c> identifiedReceipts = new List<Receipt__c>();
        List<Receipt__c> unIdentifiedReceipts = new List<Receipt__c>();

        for(Receipt__c rec : scope){
            if(rec.Cheque_Type__c != 'PDC' && rec.Is_Migrated__c == false){
                
                if(rec.Unidentified__c == true || rec.Customer_KYC_Due__c == true){
                    unIdentifiedReceipts.add(rec);
                }
                else if(rec.Unidentified__c == false){
                    identifiedReceipts.add(rec);
                }
            }
        }

        ReceiptTriggerHelper.handleReceiptOracleSync(identifiedReceipts, unIdentifiedReceipts);
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('Receipt Oracle Resync Batch Completed');
    }
}