public with sharing class ReceiptValidationHelper {
    private static final Decimal AML_THRESHOLD =  Integer.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
    private static final Integer AML_RECEIPT_COUNT_THRESHOLD =  Integer.valueOf(AppSetting__mdt.getInstance('AML_RECEIPT_COUNT_THRESHOLD').TextValue__c);
    
    // 1. CALCULATE THRESHOLD WHENEVER THIRD PARTY IS SELECTED AS YES
    public static void enforceThresholdtBlock(List<Receipt__c> newReceipts, Map<Id, Receipt__c> oldMap) {
        Set<Id> customerUnitIds = new Set<Id>();
        List<Receipt__c> receiptsToCheck = new List<Receipt__c>();
        
        for (Receipt__c rec : newReceipts) {
            if (oldMap != null && rec.Third_Party__c != oldMap.get(rec.Id).Third_Party__c &&
                rec.Third_Party__c == 'Yes') {             
                    customerUnitIds.add(rec.Customer_Unit__c);
                    receiptsToCheck.add(rec);
            }
        }
        
        if (customerUnitIds.isEmpty()) return;
        
        PendingTotals totals = getPendingTotals(customerUnitIds,true);
        
        for (Receipt__c rec : receiptsToCheck) {
            if (checkAndIterateThreshold(rec, totals)) {
                rec.Unidentified__c = true;
                rec.Is_Converted_To_Identified__c = false;
                rec.Sync_Receipt_to_Oracle__c = false;
                rec.Is_Receipt_Not_Realized__c = true;
            }
            else {
                rec.Unidentified__c = false;
                rec.Is_Converted_To_Identified__c = true;
                rec.Sync_Receipt_to_Oracle__c = true;
            }
        }
    }
    
    // 2. CALCULATE TRIGGER ON CASE CLOSE
    public static void processAutoQueueOnCaseClosure(Set<Id> customerUnitIds) {
        if (customerUnitIds == null || customerUnitIds.isEmpty()) return;
        
        PendingTotals totals = getPendingTotals(customerUnitIds,false);
        
        List<Receipt__c> queuedReceipts = [
            SELECT Id, Customer_Unit__c, Receipt_Amount_Project_Currency__c
            FROM Receipt__c
            WHERE Customer_Unit__c IN :customerUnitIds
            AND Unidentified__c = true
            AND AML_Case_Status__c IN ('In-Progress','Rejected')
            AND Third_Party__c = 'Yes'
            AND Is_Receipt_Reversed__c = false
            ORDER BY CreatedDate ASC
        ];
        
        if (queuedReceipts.isEmpty()) return;
        
        List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();
        
        for (Receipt__c rec : queuedReceipts) {
            // Returns false if it safely fits in budget (we want to identify it)
            if (!checkAndIterateThreshold(rec, totals)) {
                rec.Unidentified__c = false;
                rec.Is_Converted_To_Identified__c = true;
                rec.Sync_Receipt_to_Oracle__c = true;
                rec.Is_Receipt_Not_Realized__c = false;
                receiptsToUpdate.add(rec);
            }
        }
        
        if (!receiptsToUpdate.isEmpty()) {
            update receiptsToUpdate;
        }
    }
    

    // SHARED REUSABLE HELPER METHODS
    // Checks if threshold is exceeded and updates the running totals
    private static Boolean checkAndIterateThreshold(Receipt__c rec, PendingTotals totals) {
        Integer count = totals.countMap.containsKey(rec.Customer_Unit__c) ? totals.countMap.get(rec.Customer_Unit__c) : 0;
        Decimal amount = totals.amountMap.containsKey(rec.Customer_Unit__c) ? totals.amountMap.get(rec.Customer_Unit__c) : 0;
        
        count++;
        amount += (rec.Receipt_Amount_Project_Currency__c == null ? 0 : rec.Receipt_Amount_Project_Currency__c);

        Boolean isExceeded = (count > AML_RECEIPT_COUNT_THRESHOLD || amount > AML_THRESHOLD);
        
        //if (!isExceeded) {
        totals.countMap.put(rec.Customer_Unit__c, count);
        totals.amountMap.put(rec.Customer_Unit__c, amount);
        //}
        return isExceeded;
    }
    
      private static PendingTotals getPendingTotals(Set<Id> customerUnitIds, Boolean includeQueued) {
        PendingTotals totals = new PendingTotals();
        List<AggregateResult> rows;

        if (includeQueued) {
            // Intake baseline: identified AND queued receipts both occupy the budget.
            rows = [
                SELECT Customer_Unit__c customerUnit,
                       COUNT(Id) receiptCount,
                       SUM(Receipt_Amount_Project_Currency__c) totalAmount
                FROM Receipt__c
                WHERE Customer_Unit__c IN :customerUnitIds
                  AND Third_Party__c = 'Yes'
                  AND AML_Case_Status__c IN ('In-Progress','Rejected')
                  AND Is_Receipt_Reversed__c = false
                GROUP BY Customer_Unit__c
            ];
        } else {
            // Release baseline: identified receipts only — the queue is what gets evaluated.
            rows = [
                SELECT Customer_Unit__c customerUnit,
                       COUNT(Id) receiptCount,
                       SUM(Receipt_Amount_Project_Currency__c) totalAmount
                FROM Receipt__c
                WHERE Customer_Unit__c IN :customerUnitIds
                  AND Third_Party__c = 'Yes'
                  AND AML_Case_Status__c IN ('In-Progress','Rejected')
                  AND Unidentified__c = false
                  AND Is_Receipt_Reversed__c = false
                GROUP BY Customer_Unit__c
            ];
        }

        for (AggregateResult ar : rows) {
            totals.countMap.put((Id) ar.get('customerUnit'), Integer.valueOf(ar.get('receiptCount')));
            Decimal totalAmount = (Decimal) ar.get('totalAmount');
            totals.amountMap.put((Id) ar.get('customerUnit'), totalAmount == null ? 0 : totalAmount);
        }
        return totals;
    }
    
    // Wrapper class to hold the two Maps
    private class PendingTotals {
        public Map<Id, Integer> countMap;
        public Map<Id, Decimal> amountMap;
        
        public PendingTotals() {
            countMap = new Map<Id, Integer>();
            amountMap = new Map<Id, Decimal>();
        }
    }
}