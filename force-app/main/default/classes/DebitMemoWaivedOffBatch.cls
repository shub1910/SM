global class DebitMemoWaivedOffBatch implements Database.Batchable<sObject>, Schedulable {

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new DebitMemoWaivedOffBatch(), 50);
    }

    public Date waivedOffDate = Date.valueOf(AppSetting__mdt.getInstance('Debit_Memo_Waived_Off_Date').TextValue__c);

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
                                            SELECT 
                                                Id, 
                                                Paid_Date__c
                                            FROM Invoice__c 
                                            WHERE Is_Penalty_Under_Threshold__c = true
                                            AND Paid_Date__c = NULL
                                            AND Cancelled__c = FALSE 
                                            AND Reversal_Invoice__c = FALSE
                                            AND Invoice_Category__c = 'Actual' 
                                            AND Transaction_Type__r.Oracle_Transaction_Type_Name__c IN ('Payment plan Invoices')
                                            AND Payment_Term__c != NULL
                                            AND Customer_Unit__r.Unit_Active__c = 'Yes'
                                            AND Invoice_Due_Date__c >= :waivedOffDate
                                        ]);
    }
    
    global void execute(Database.BatchableContext bc, List<Invoice__c> invoicesList) {
        Map<Id, Invoice__c> idVsInvoiceMap = new Map<Id, Invoice__c>(invoicesList);
        List<Transaction__c> transactions = getTransactionsByInvoiceIdSet(idVsInvoiceMap.keySet());
        
        Map<Id, List<Transaction__c>> invoiceIdVsTransactionList = new Map<Id, List<Transaction__c>>();
        for (Transaction__c tx : transactions) {
            Id invId = tx.Invoice_Item__r.Invoice__c;
            if (!invoiceIdVsTransactionList.containsKey(invId)) {
                invoiceIdVsTransactionList.put(invId, new List<Transaction__c>());
            }
            invoiceIdVsTransactionList.get(invId).add(tx);
        }
        
        List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
        for (Id invId : invoiceIdVsTransactionList.keySet()) {
            Date selectedDate;
            Boolean skippedFirst = false;
            List<Transaction__c> transactionList = invoiceIdVsTransactionList.get(invId);
            
            for (Transaction__c tx : transactionList) {
                Date glDate = tx.Receipt__c != null && tx.Receipt__r.Value_Date__c != null ? tx.Receipt__r.Value_Date__c : tx.Credit_Memo__r.Value_Date__c;

                if (glDate == null) continue;
        
                if(!skippedFirst && tx.Amount_Number__c < 500) {
                    skippedFirst = true;
                    continue;
                }
                selectedDate = glDate;
                break;
            }
            
            if (selectedDate != null) {
                invoicesToUpdate.add(new Invoice__c(Id = invId, Paid_Date__c = selectedDate));
            }
        }
        
        if(!invoicesToUpdate.isEmpty()) {
            update invoicesToUpdate;
        }
        
        List<Invoice__c> updatedInvoiceList = [SELECT Id, Paid_Date__c, (SELECT Id, Waived_Off__c, Debit_Memo_Date__c FROM Debit_Memos__r WHERE Debit_Memo_Type__c LIKE '%Penalty%' AND Debit_Memo_Category__c = 'Proforma') 
                                            FROM Invoice__c WHERE Id IN:idVsInvoiceMap.keySet()];
        
        List<Debit_Memo__c> dmToUpdate = new List<Debit_Memo__c>();
        for(Invoice__c inv: updatedInvoiceList) {
            for(Debit_Memo__c dm: inv.Debit_Memos__r){
                if(dm.Debit_Memo_Date__c >= inv.Paid_Date__c) {
                    dm.Waived_Off__c = true;
                } /*else {
                    dm.Waived_Off__c = false;
                }*/
                dmToUpdate.add(dm);
            }
        }
        if(!dmToUpdate.isEmpty()) {
            update dmToUpdate;
        }
    }
    
    global void finish(Database.BatchableContext BC) {
    }
    
    private static List<Transaction__c> getTransactionsByInvoiceIdSet(Set<Id> invoiceIdSet) {
        return [
                    SELECT 
                    Invoice_Item__r.Invoice__c,
                    Credit_Memo__r.Value_Date__c,
                    Receipt__r.Value_Date__c,
                    Amount_Number__c
                    FROM Transaction__c
                    WHERE Invoice_Item__r.Invoice__c IN :invoiceIdSet
                    AND Amount_Number__c >= 0
                    AND isUnapplied__c = FALSE
                    ORDER BY Invoice_Item__r.Invoice__c, 
                    Credit_Memo__r.Value_Date__c DESC, 
                    Receipt__r.Value_Date__c DESC
                ];
    }
}