public without sharing class UnapplyTransactions {
    
    // Custom exception for better error handling
    public class UnapplyTransactionException extends Exception {}
    
    @AuraEnabled
    public static List<Transaction__c> getPositiveTransactionsForInvoices(List<Invoice__c> invoices) {
        if (invoices == null || invoices.isEmpty()) {
            return new List<Transaction__c>();
        }
        Set<Id> invoiceIds = new Set<Id>();
        for (Invoice__c invoice : invoices) {
            if (invoice.Id != null) {
                invoiceIds.add(invoice.Id);
            }
        }
        if (invoiceIds.isEmpty()) {
            return new List<Transaction__c>();
        }
        List<Transaction__c> positiveTransactions = [
            SELECT Id, Name, Amount_Number__c, Invoice_Item__c, Receipt__c, Advance__c, 
            Credit_Memo__c, Debit_Memo__c, Applied_Transaction__c, isUnapplied__c,
            GL_Date__c, Synch_UnApply_Transaction_to_Oracle__c,
            Invoice_Item__r.Invoice__c, Invoice_Item__r.Name, Invoice_Item__r.Invoice__r.Name,
            Invoice_Item__r.Invoice__r.Payment_Term__c,Invoice_Item__r.Invoice__r.Payment_Term__r.Paid_Amount_Number__c,
            Credit_Memo__r.Applied_Amount_Number__c, Debit_Memo__r.Applied_Amount_Number__c,
            Receipt__r.Applied_Amount_Number__c, Invoice_Item__r.Paid_Amount__c,
            Receipt__r.Fund_Transfer_Amount__c,Receipt__r.Refund_Amount__c,
            Credit_Memo__r.Refund_Amount__c,Credit_Memo__r.Fund_Transfer_Amount__c,Type__c
            FROM Transaction__c 
            WHERE Invoice_Item__r.Invoice__c IN :invoiceIds
            AND Amount_Number__c > 0 AND isUnapplied__c = false 
            ORDER BY Invoice_Item__r.Invoice__c, Invoice_Item__c, CreatedDate
        ];
        return positiveTransactions;
    }
    
    
     @AuraEnabled
    public static List<Transaction__c> getPositiveTransactionsForReceipts(List<Receipt__c> objs) {
        if (objs == null || objs.isEmpty()) {
            return new List<Transaction__c>();
        }
        Set<Id> objIds = new Set<Id>();
        for (Receipt__c obj : objs) {
            if (obj.Id != null) {
                objIds.add(obj.Id);
            }
        }
        if (objIds.isEmpty()) {
            return new List<Transaction__c>();
        }
        List<Transaction__c> positiveTransactions = [
            SELECT Id, Name, Amount_Number__c, Invoice_Item__c, Receipt__c, Advance__c, 
            Credit_Memo__c, Debit_Memo__c, Applied_Transaction__c, isUnapplied__c,
            GL_Date__c, Synch_UnApply_Transaction_to_Oracle__c,
            Invoice_Item__r.Invoice__c, Invoice_Item__r.Name, Invoice_Item__r.Invoice__r.Name,
            Invoice_Item__r.Invoice__r.Payment_Term__c,Invoice_Item__r.Invoice__r.Payment_Term__r.Paid_Amount_Number__c,
            Credit_Memo__r.Applied_Amount_Number__c, Debit_Memo__r.Applied_Amount_Number__c,
            Receipt__r.Applied_Amount_Number__c, Invoice_Item__r.Paid_Amount__c,
            Receipt__r.Fund_Transfer_Amount__c,Receipt__r.Refund_Amount__c,
            Credit_Memo__r.Refund_Amount__c,Credit_Memo__r.Fund_Transfer_Amount__c,Type__c
            FROM Transaction__c 
            WHERE Receipt__c IN :objIds
            AND Amount_Number__c > 0 AND isUnapplied__c = false 
            ORDER BY Receipt__r.id, CreatedDate
        ];
        return positiveTransactions;
    }
    
     @AuraEnabled
    public static List<Transaction__c> getPositiveTransactionsForCMs(List<Credit_Memo__c> objs) {
        if (objs == null || objs.isEmpty()) {
            return new List<Transaction__c>();
        }
        Set<Id> objIds = new Set<Id>();
        for (Credit_Memo__c obj : objs) {
            if (obj.Id != null) {
                objIds.add(obj.Id);
            }
        }
        if (objIds.isEmpty()) {
            return new List<Transaction__c>();
        }
        List<Transaction__c> positiveTransactions = [
            SELECT Id, Name, Amount_Number__c, Invoice_Item__c, Receipt__c, Advance__c, 
            Credit_Memo__c, Debit_Memo__c, Applied_Transaction__c, isUnapplied__c,
            GL_Date__c, Synch_UnApply_Transaction_to_Oracle__c,
            Invoice_Item__r.Invoice__c, Invoice_Item__r.Name, Invoice_Item__r.Invoice__r.Name,
            Invoice_Item__r.Invoice__r.Payment_Term__c,Invoice_Item__r.Invoice__r.Payment_Term__r.Paid_Amount_Number__c,
            Credit_Memo__r.Applied_Amount_Number__c, Debit_Memo__r.Applied_Amount_Number__c,
            Receipt__r.Applied_Amount_Number__c, Invoice_Item__r.Paid_Amount__c,
            Receipt__r.Fund_Transfer_Amount__c,Receipt__r.Refund_Amount__c,
            Credit_Memo__r.Refund_Amount__c,Credit_Memo__r.Fund_Transfer_Amount__c,Type__c
            FROM Transaction__c 
            WHERE Credit_Memo__c IN :objIds
            AND Amount_Number__c > 0 AND isUnapplied__c = false 
            ORDER BY Receipt__r.id, CreatedDate
        ];
        return positiveTransactions;
    }
    
    @AuraEnabled
    public static List<Transaction__c> getPositiveTransactionsForDMs(List<Debit_Memo__c> objs) {
        if (objs == null || objs.isEmpty()) {
            return new List<Transaction__c>();
        }
        Set<Id> objIds = new Set<Id>();
        for (Debit_Memo__c obj : objs) {
            if (obj.Id != null) {
                objIds.add(obj.Id);
            }
        }
        if (objIds.isEmpty()) {
            return new List<Transaction__c>();
        }
        List<Transaction__c> positiveTransactions = [
            SELECT Id, Name, Amount_Number__c, Invoice_Item__c, Receipt__c, Advance__c, 
            Credit_Memo__c, Debit_Memo__c, Applied_Transaction__c, isUnapplied__c,
            GL_Date__c, Synch_UnApply_Transaction_to_Oracle__c,
            Invoice_Item__r.Invoice__c, Invoice_Item__r.Name, Invoice_Item__r.Invoice__r.Name,
            Invoice_Item__r.Invoice__r.Payment_Term__c,Invoice_Item__r.Invoice__r.Payment_Term__r.Paid_Amount_Number__c, 
            Credit_Memo__r.Applied_Amount_Number__c, Debit_Memo__r.Applied_Amount_Number__c,
            Receipt__r.Applied_Amount_Number__c, Invoice_Item__r.Paid_Amount__c,
            Receipt__r.Fund_Transfer_Amount__c,Receipt__r.Refund_Amount__c,Credit_Memo__r.Refund_Amount__c,
            Credit_Memo__r.Fund_Transfer_Amount__c,Type__c
            FROM Transaction__c 
            WHERE Debit_Memo__c IN :objIds
            AND Amount_Number__c > 0 AND isUnapplied__c = false 
            ORDER BY Receipt__r.id, CreatedDate
        ];
        return positiveTransactions;
    }

    @AuraEnabled
    public static List<Transaction__c> getPositiveTransactionsFromTransactionIds(List<Id> transactionIds) {
        if (transactionIds == null || transactionIds.isEmpty()) {
            return new List<Transaction__c>();
        }
        List<Transaction__c> positiveTransactions = [
            SELECT Id, Name, Amount_Number__c, Invoice_Item__c, Receipt__c, Advance__c, 
            Credit_Memo__c, Debit_Memo__c, Applied_Transaction__c, isUnapplied__c,
            GL_Date__c, Synch_UnApply_Transaction_to_Oracle__c,
            Invoice_Item__r.Invoice__c, Invoice_Item__r.Name, Invoice_Item__r.Invoice__r.Name,
            Invoice_Item__r.Invoice__r.Payment_Term__c,Invoice_Item__r.Invoice__r.Payment_Term__r.Paid_Amount_Number__c,
            Credit_Memo__r.Applied_Amount_Number__c, Debit_Memo__r.Applied_Amount_Number__c,
            Receipt__r.Applied_Amount_Number__c, Invoice_Item__r.Paid_Amount__c,
            Receipt__r.Fund_Transfer_Amount__c,Receipt__r.Refund_Amount__c,
            Credit_Memo__r.Refund_Amount__c,Credit_Memo__r.Fund_Transfer_Amount__c,Type__c
            FROM Transaction__c 
            WHERE Id IN: transactionIds
            AND Amount_Number__c > 0 AND isUnapplied__c = false 
            ORDER BY Id, CreatedDate
        ];
        return positiveTransactions;
    }
    
    
    @AuraEnabled
    public static void unapplyReceiptTransactions(List<Transaction__c> transactionsToUnapply) {
        unapplyTransactions(transactionsToUnapply);
    }
    
    @AuraEnabled
    public static void unapplyTransactions(List<Transaction__c> transactionsToUnapply) {
        if (transactionsToUnapply == null || transactionsToUnapply.isEmpty()) {
            return;
        }
        try {
            
            Map<Id, Decimal> receiptsMap = new Map<Id, Decimal>();
            Map<Id, Decimal> receiptsFTMap = new Map<Id, Decimal>();
            Map<Id, Decimal> receiptsRefundMap = new Map<Id, Decimal>();
            Map<Id, Decimal> creditMemosMap = new Map<Id, Decimal>();
            Map<Id, Decimal> creditMemosFTMap = new Map<Id, Decimal>();
            Map<Id, Decimal> creditMemosRefundMap = new Map<Id, Decimal>();
            Map<Id, Decimal> debitMemosMap = new Map<Id, Decimal>();
            Map<Id, Decimal> invoiceItemsMap = new Map<Id, Decimal>();
            Map<Id, Id> invoiceItemsToPaymentTermMap = new Map<Id, Id>();
            
       //  >>> transactionsToUnapply ==  transaction - get recet appied /cm Applied/Dm applied and invoice paid related to transaction 
            
            for(Transaction__c trn : transactionsToUnapply){
                Decimal transactionAmount = trn.Amount_Number__c != null ? trn.Amount_Number__c : 0;
                if(trn.Receipt__c != null) {
                    if(trn.Type__c == 'Fund Transfer') {
                        receiptsFTMap.put(trn.Receipt__c,trn.Receipt__r.Fund_Transfer_Amount__c);
                    }
                    else if( trn.Type__c == 'Refund') {
                        receiptsRefundMap.put(trn.Receipt__c,trn.Receipt__r.Refund_Amount__c);
                    }
                    else {
                        receiptsMap.put(trn.Receipt__c,trn.Receipt__r.Applied_Amount_Number__c);
                    }
                    
                }
                else if(trn.Credit_Memo__c != null) {
                    if(trn.Type__c == 'Fund Transfer') {
                        creditMemosFTMap.put(trn.Credit_Memo__c,trn.Credit_Memo__r.Fund_Transfer_Amount__c);
                    }
                    else if( trn.Type__c == 'Refund') {
                        creditMemosRefundMap.put(trn.Credit_Memo__c,trn.Credit_Memo__r.Refund_Amount__c);
                    }
                    else {
                        creditMemosMap.put(trn.Credit_Memo__c,trn.Credit_Memo__r.Applied_Amount_Number__c);
                    }
                }
                if(trn.Debit_Memo__c != null) {
                   // Decimal debitMemoAmount = debitMemosMap.containsKey(trn.Debit_Memo__c) ? debitMemosMap.get(trn.Debit_Memo__c) + trn.Debit_Memo__r.Applied_Amount_Number__c : trn.Debit_Memo__r.Applied_Amount_Number__c;
                    debitMemosMap.put(trn.Debit_Memo__c, trn.Debit_Memo__r.Applied_Amount_Number__c);
                    system.debug('debitMemosMap>>'+debitMemosMap);
                }
                else if(trn.Invoice_Item__c != null) {
                    //Decimal invoiceItemAmount = invoiceItemsMap.containsKey(trn.Invoice_Item__c) ? invoiceItemsMap.get(trn.Invoice_Item__c) + trn.Invoice_Item__r.Paid_Amount__c : trn.Invoice_Item__r.Paid_Amount__c;
                    invoiceItemsMap.put(trn.Invoice_Item__c, trn.Invoice_Item__r.Paid_Amount__c);
                    invoiceItemsToPaymentTermMap.put(trn.Invoice_Item__c,trn.Invoice_Item__r.Invoice__r.Payment_Term__c);
                }
            }
                       
            List<Transaction__c> transactionsList = new List<Transaction__c>();
           // List<Receipt__c> receiptsToBeUpdated = new List<Receipt__c>();
            List<Credit_Memo__c> creditMemosToBeUpdated = new List<Credit_Memo__c>();
            List<Debit_Memo__c> debitMemosToBeUpdated = new List<Debit_Memo__c>();
            List<Invoice_Item__c> invoiceItemsToBeUpdated = new List<Invoice_Item__c>();
            List<Payment_Line_Item__c> paymentLineItemsToBeUpdated = new List<Payment_Line_Item__c>();
            Date today = System.today();
            for(Transaction__c trn : transactionsToUnapply){
                Decimal transactionAmount = trn.Amount_Number__c != null ? trn.Amount_Number__c : 0;
                trn.isUnapplied__c = true;
                Transaction__c unapplyTrn = new Transaction__c(
                    Amount_Number__c = transactionAmount*(-1),
                    Invoice_Item__c = trn.Invoice_Item__c,
                    Receipt__c = trn.Receipt__c,
                    Credit_Memo__c = trn.Credit_Memo__c,
                    Debit_Memo__c = trn.Debit_Memo__c,
                    isUnapplied__c = true,
                    Type__c=trn.Type__c,
                    Applied_Transaction__c = trn.Id,
                    GL_Date__c = today
                );
                transactionsList.add(unapplyTrn);
                if(trn.Receipt__c != null) {
                    if(receiptsFTMap.containsKey(trn.Receipt__c) && trn.Type__c == 'Fund Transfer') {
                        system.debug(receiptsFTMap.get(trn.Receipt__c)+'------'+transactionAmount);
                        Decimal rcAmount = receiptsFTMap.get(trn.Receipt__c) - transactionAmount;
                        receiptsFTMap.put(trn.Receipt__c,rcAmount);
                    }
                    else if(receiptsRefundMap.containsKey(trn.Receipt__c) && trn.Type__c == 'Refund') {
                        Decimal rcAmount = receiptsRefundMap.get(trn.Receipt__c) - transactionAmount;
                        receiptsRefundMap.put(trn.Receipt__c,rcAmount);
                    }
                    else if(receiptsMap.containsKey(trn.Receipt__c)) {
                        Decimal rcAmount = receiptsMap.get(trn.Receipt__c) - transactionAmount;
                        receiptsMap.put(trn.Receipt__c,rcAmount);
                    }
                }

                if(trn.Debit_Memo__c != null && debitMemosMap.containsKey(trn.Debit_Memo__c)){
                    Decimal dmAppliedAmount = debitMemosMap.get(trn.Debit_Memo__c) - transactionAmount;
                    debitMemosMap.put(trn.Debit_Memo__c, dmAppliedAmount);
                }
                if(trn.Credit_Memo__c != null) {
                    if(creditMemosFTMap.containsKey(trn.Credit_Memo__c) && trn.Type__c == 'Fund Transfer') {
                        Decimal cmAmount = creditMemosFTMap.get(trn.Credit_Memo__c) - transactionAmount;
                        creditMemosFTMap.put(trn.Credit_Memo__c,cmAmount);
                    }
                    else if(creditMemosRefundMap.containsKey(trn.Credit_Memo__c) && trn.Type__c == 'Refund') {
                        Decimal cmAmount = creditMemosRefundMap.get(trn.Credit_Memo__c) - transactionAmount;
                        creditMemosRefundMap.put(trn.Credit_Memo__c,cmAmount);
                    }
                    else if(creditMemosMap.containsKey(trn.Credit_Memo__c)) {
                        Decimal cmAmount = creditMemosMap.get(trn.Credit_Memo__c) - transactionAmount;
                        creditMemosMap.put(trn.Credit_Memo__c,cmAmount);
                    }
                }
                if (trn.Invoice_Item__c != null && invoiceItemsMap.containsKey(trn.Invoice_Item__c)) {
                    Decimal invAppliedAmount = invoiceItemsMap.get(trn.Invoice_Item__c) - transactionAmount;
                    invoiceItemsMap.put(trn.Invoice_Item__c, invAppliedAmount);
                }
            }
            
            
            map<id,Receipt__c> receiptMapToBeUpdated = new Map<id,Receipt__c>();
            map<id,Credit_Memo__c> cmMapToBeUpdated = new Map<id,Credit_Memo__c>();
            
            for(Id receiptId : receiptsMap.keySet()){
                Receipt__c rc;
                if(receiptMapToBeUpdated.containsKey(receiptId)){
                    rc = receiptMapToBeUpdated.get(receiptId);
                    rc.Applied_Amount_Number__c = receiptsMap.get(receiptId);
                }else{
                    rc = new Receipt__c(
                        Id = receiptId,
                        Applied_Amount_Number__c = receiptsMap.get(receiptId)
                    );
                }
                //receiptsToBeUpdated.add(rc);
                receiptMapToBeUpdated.put(receiptId,rc);
            }
            for(Id receiptId : receiptsFTMap.keySet()){
                Receipt__c rc;
                if(receiptMapToBeUpdated.containsKey(receiptId)){
                    rc = receiptMapToBeUpdated.get(receiptId);
                    rc.Fund_Transfer_Amount__c  = receiptsFTMap.get(receiptId);
                }else{
                    rc = new Receipt__c(
                        Id = receiptId,
                        Fund_Transfer_Amount__c = receiptsFTMap.get(receiptId)
                    );
                }
                //receiptsToBeUpdated.add(rc);
                receiptMapToBeUpdated.put(receiptId,rc);
            }
             for(Id receiptId : receiptsRefundMap.keySet()){
                  Receipt__c rc;
                if(receiptMapToBeUpdated.containsKey(receiptId)){
                    rc = receiptMapToBeUpdated.get(receiptId);
                    rc.Refund_Amount__c=receiptsRefundMap.get(receiptId);
                }else{
                 rc = new Receipt__c(
                    Id = receiptId,
                    Refund_Amount__c = receiptsRefundMap.get(receiptId)
                );
                }
              //  receiptsToBeUpdated.add(rc);
              receiptMapToBeUpdated.put(receiptId,rc);
            }
            
            for(Id cmId : creditMemosMap.keySet()){
                Credit_Memo__c cm ;                
                if(cmMapToBeUpdated.containsKey(cmId)){
                    cm = cmMapToBeUpdated.get(cmId);
                    cm.Applied_Amount_Number__c=creditMemosMap.get(cmId);
                }else{
                    cm = new Credit_Memo__c(
                        Id = cmId,
                        Applied_Amount_Number__c = creditMemosMap.get(cmId)
                    );
                }
                cmMapToBeUpdated.put(cmId,cm);
            }
            
            for(Id cmId : creditMemosRefundMap.keySet()){
                Credit_Memo__c cm ;                
                if(cmMapToBeUpdated.containsKey(cmId)){
                    cm = cmMapToBeUpdated.get(cmId);
                    cm.Refund_Amount__c=creditMemosRefundMap.get(cmId);
                }else{
                    cm = new Credit_Memo__c(
                        Id = cmId,
                        Refund_Amount__c = creditMemosRefundMap.get(cmId)
                    );
                }
                cmMapToBeUpdated.put(cmId,cm);
            }
            
            for(Id cmId : creditMemosFTMap.keySet()){
                Credit_Memo__c cm ;                
                if(cmMapToBeUpdated.containsKey(cmId)){
                    cm = cmMapToBeUpdated.get(cmId);
                    cm.Fund_Transfer_Amount__c=creditMemosFTMap.get(cmId);
                }else{
                    cm = new Credit_Memo__c(
                        Id = cmId,
                        Fund_Transfer_Amount__c = creditMemosFTMap.get(cmId)
                    );
                }
                cmMapToBeUpdated.put(cmId,cm);
            }
            
            for(Id dmId : debitMemosMap.keySet()){
                Debit_Memo__c dm = new Debit_Memo__c(
                    Id = dmId,
                    Applied_Amount_Number__c = debitMemosMap.get(dmId)
                );
                debitMemosToBeUpdated.add(dm);
            }
            for(Id invItemId : invoiceItemsMap.keySet()){
                Invoice_Item__c invItem = new Invoice_Item__c(
                    Id = invItemId,
                    Paid_Amount__c = invoiceItemsMap.get(invItemId)
                );
                invoiceItemsToBeUpdated.add(invItem);
                if(!invoiceItemsToPaymentTermMap.isEmpty() && invoiceItemsToPaymentTermMap.containskey(invItemId) &&
                    invoiceItemsToPaymentTermMap.get(invItemId) != null ) {
                    Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
                        Id = invoiceItemsToPaymentTermMap.get(invItemId),
                        Paid_Amount__c = invoiceItemsMap.get(invItemId),
                        Paid_Amount_Number__c = invoiceItemsMap.get(invItemId)
                    );
                    paymentLineItemsToBeUpdated.add(paymentLineItem );
                }
            }
            if (!transactionsList.isEmpty()) {
                insert transactionsList;
            }
            if(!transactionsToUnapply.isEmpty()) {
                update transactionsToUnapply;
            }
            if (!receiptMapToBeUpdated.isEmpty()) {
                update receiptMapToBeUpdated.values();
            }
            if (!cmMapToBeUpdated.isEmpty()) {
                update cmMapToBeUpdated.values();
            }
            if (!debitMemosToBeUpdated.isEmpty()) {
                update debitMemosToBeUpdated;
            }
            if (!invoiceItemsToBeUpdated.isEmpty()) {
                update invoiceItemsToBeUpdated;
            }
            if(!paymentLineItemsToBeUpdated.isEmpty()) {
                update paymentLineItemsToBeUpdated;
            }
        } catch (Exception e) {
            system.debug('Error processing unapply transactions: ' + e.getMessage());
            return;
        }
    }
    
   
}