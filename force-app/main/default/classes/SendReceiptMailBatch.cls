public without sharing class SendReceiptMailBatch implements Database.Batchable<SObject>  {

    public Database.QueryLocator start(Database.BatchableContext BC) {
        String query = System.Label.ReceiptMail_Query;
        System.debug('Query ==>'+ query);
        // return Database.getQueryLocator([SELECT id,Subject, Receipt__r.Approved_By_Finance__c, Receipt__r.Mode_of_Payment__c, Receipt__r.Bank_Transaction__c, Receipt__c FROM case where RecordType.DeveloperName = 'POP' AND Receipt__r.Oracle_Receipt_Status__c = 'Cleared' AND STATUS NOT IN  ('Pending for Finance Approval','Rejected','Pending with Legal Team') AND ((Receipt__r.Bank_Transaction__c = null AND Receipt__r.Approved_By_Finance__c = true) OR Receipt__r.Bank_Transaction__c != null)]);

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<SObject> scope) {
        Set<Id> receiptIds = new Set<Id>();
        for (Case c : (List<Case>)scope) {
            if (c.Receipt__c != null) {
                receiptIds.add(c.Receipt__c);
            }
        }

        for (Id recId : receiptIds) {
            try {
                GenerateReceiptAndSendMail.sendPDFEmailAttachment(recId);
            } catch (Exception e) {
                System.debug('Error for record: ' + recId + ' - ' + e.getMessage());
            }
        }
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Batch job completed');
    }
}