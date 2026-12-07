global class ReceiptEmailBatch implements Database.Batchable<Id>, Database.Stateful {

    global List<Id> receiptIds;
    global List<Id> processedReceiptIds = new List<Id>();
    global Map<Id, Id> receiptToContentVerId = new Map<Id, Id>(); // Only serializable

    global ReceiptEmailBatch(List<Id> receiptIds) {
        this.receiptIds = receiptIds;
    }

    global Iterable<Id> start(Database.BatchableContext bc) {
        return receiptIds != null ? receiptIds : new List<Id>();
    }

    global void execute(Database.BatchableContext bc, List<Id> scope) {
        if (scope == null || scope.isEmpty()) return;
        List<Receipt__c> receipts = ReceiptEmailHelper.queryReceipts(scope);
        Map<Id, Id> scopeAttachments = ReceiptEmailHelper.generateAndLinkDocuments(receipts);
        receiptToContentVerId.putAll(scopeAttachments);
        processedReceiptIds.addAll(scope);
    }

    global void finish(Database.BatchableContext bc) {
        if (!processedReceiptIds.isEmpty()) {
            List<Receipt__c> receipts = ReceiptEmailHelper.queryReceipts(processedReceiptIds);
            ReceiptEmailHelper.sendEmails(receipts, receiptToContentVerId);
        }

        processedReceiptIds.clear();
        receiptIds.clear();
        receiptToContentVerId.clear();
        System.debug('Batch finished and state cleared.');
    }
}