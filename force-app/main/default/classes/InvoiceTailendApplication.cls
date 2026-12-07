/**
* @Name : InvoiceTailendApplication
* @Description : Automate DP, Early Settlement & Accelerated Invoice Generation on Resale Fund Transfer Closure
* @Author : Akshay Khairnar
* @Last Modified By :
* @Last Modified On : 11 May, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | | Akshay Khairnar | Initial Version
**/
public class InvoiceTailendApplication {

    public static void applyPayments(List<Invoice__c> invoices, List<Receipt__c> receipts, List<Credit_Memo__c> creditMemos) {
        
        List<InvoiceWrapper> sortedInvoices = new List<InvoiceWrapper>();
        Map<Id,List<Invoice_Item__c>> invIdToInvoiceItemMap = new Map<Id,List<Invoice_Item__c>>();
        Map<ID,Decimal> invoiceItemIdBalanceToPay = new Map<Id,Decimal>();
        
        Set<Id> invoiceIds = new Set<Id>();
        for(Invoice__c inv : invoices) {
            invoiceIds.add(inv.Id);
        }
        
        // Re-query Invoices to ensure we have all required fields and related Invoice_Items__r
        List<Invoice__c> queriedInvoices = [
            SELECT Id, Name, Customer_Unit__c, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, 
            Invoice_Due_Date__c, GL_Date__c, Amount_Paid__c, Due_Amount_Inclusive_VAT__c,
            Payment_Term__r.Installment__c, Additional_Charge_Line_Item__c,
            Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,
            Invoice_Description__c, Transaction_Type__r.Oracle_Transaction_Type_Name__c, 
            Adjusted_Amount__c, Invoice_Status__c, Invoice_Category__c, Is_Migrated__c,
            Transaction_Type__c,
            (SELECT Id, Name, BalanceToPay__c, Paid_Amount__c, Due_Amount_Number__c FROM Invoice_Items__r)
            FROM Invoice__c WHERE Id IN :invoiceIds
        ];
        
        if (queriedInvoices.size() > 0) {
            for (Invoice__c inv : queriedInvoices) {
                // Wrap each invoice for descending date sort (newest Invoice_Due_Date__c first)
                sortedInvoices.add(new InvoiceWrapper(inv, inv.Invoice_Due_Date__c));
                
                if (inv.Invoice_Items__r.size() > 0) {
                    invIdToInvoiceItemMap.put(inv.Id, inv.Invoice_Items__r);
                    invoiceItemIdBalanceToPay.put(inv.Invoice_Items__r[0].id, inv.Invoice_Items__r[0].BalanceToPay__c);
                }
            }
            // Sort Invoices DESCENDING — newest Invoice_Due_Date__c is paid first
            sortedInvoices.sort();
        }
        
        List<ReversePaymentWrapper> paymentWrappers = new List<ReversePaymentWrapper>();
        
        // Put provided records into Maps to track and modify applying amounts
        Map<Id, Receipt__c> receiptMap = new Map<Id, Receipt__c>();
        if (receipts != null && receipts.size() > 0) {
            for (Receipt__c r : receipts) {
                receiptMap.put(r.Id, r);
                paymentWrappers.add(new ReversePaymentWrapper(r, r.Receipt_Date__c));
            }
        }
        
        Map<Id, Credit_Memo__c> cmMap = new Map<Id, Credit_Memo__c>();
        if (creditMemos != null && creditMemos.size() > 0) {
            for (Credit_Memo__c c : creditMemos) {
                cmMap.put(c.Id, c);
                paymentWrappers.add(new ReversePaymentWrapper(c, c.Credit_Memo_Date__c));
            }
        }
        
        // Sort Receipts/Credit Memos ASCENDING — oldest date is applied first
        paymentWrappers.sort();
        
        List<Transaction__c> insertTransations = new List<Transaction__c>();
        Map<Id, Receipt__c> recToUpdateMap = new Map<Id, Receipt__c>();
        Map<Id, Credit_Memo__c> cmToUpdateMap = new Map<Id, Credit_Memo__c>();
        Map<ID, Invoice_Item__c> updateInvoiceItems = new Map<Id, Invoice_Item__c>();
        Set<String> processedCombinations = new Set<String>();
        
        // Extract the sorted Invoice__c objects from the wrappers and categorize them
        List<Invoice__c> adminFeeInvoices = new List<Invoice__c>();
        List<Invoice__c> oqudFeesInvoices = new List<Invoice__c>();
        List<Invoice__c> DPInvoices = new List<Invoice__c>();
        List<Invoice__c> otherInvoices = new List<Invoice__c>();

        if (sortedInvoices.size() > 0) {
            for (InvoiceWrapper iw : sortedInvoices) {
                Invoice__c inv = iw.invoice;
                if((inv.Transaction_Type__c != Null && inv.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Admin fee Invoice') || (inv.Invoice_Description__c != Null && inv.Invoice_Description__c.containsIgnoreCase('Admin'))) {
                    adminFeeInvoices.add(inv);
                } else if((inv.Transaction_Type__c != Null && inv.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Oqood Invoice') || (inv.Invoice_Description__c != Null && (inv.Invoice_Description__c.containsIgnoreCase('Oqood') || inv.Invoice_Description__c.containsIgnoreCase('Registration')))) {
                    oqudFeesInvoices.add(inv);
                } else if(inv.Invoice_Description__c != Null && (inv.Invoice_Description__c == 'DP' || inv.Invoice_Description__c.containsIgnoreCase('Down'))) {
                    DPInvoices.add(inv);
                } else {
                    otherInvoices.add(inv);
                }
            }
        }
        
        // Apply payments — oldest Receipt/CM first, against newest Invoice first (within categories)
        for (ReversePaymentWrapper wrapperPayment : paymentWrappers) {
            Decimal paymentAmount = (Decimal) wrapperPayment.payment.get('Unapplied_Amount__c');
            Receipt__c rec = receiptMap.get(wrapperPayment.payment.Id);
            Credit_Memo__c cm = cmMap.get(wrapperPayment.payment.Id);
            
            if (sortedInvoices.size() > 0 && paymentAmount > 0) {
                if (oqudFeesInvoices.size() > 0 && paymentAmount > 0) {
                    paymentAmount = processInvoiceCategory(oqudFeesInvoices, paymentAmount, invIdToInvoiceItemMap, invoiceItemIdBalanceToPay, wrapperPayment, updateInvoiceItems, insertTransations, processedCombinations, cm, rec, recToUpdateMap, cmToUpdateMap);
                }
                if (adminFeeInvoices.size() > 0 && paymentAmount > 0) {
                    paymentAmount = processInvoiceCategory(adminFeeInvoices, paymentAmount, invIdToInvoiceItemMap, invoiceItemIdBalanceToPay, wrapperPayment, updateInvoiceItems, insertTransations, processedCombinations, cm, rec, recToUpdateMap, cmToUpdateMap);
                }
                if (DPInvoices.size() > 0 && paymentAmount > 0) {
                    paymentAmount = processInvoiceCategory(DPInvoices, paymentAmount, invIdToInvoiceItemMap, invoiceItemIdBalanceToPay, wrapperPayment, updateInvoiceItems, insertTransations, processedCombinations, cm, rec, recToUpdateMap, cmToUpdateMap);
                }
                if (otherInvoices.size() > 0 && paymentAmount > 0) {
                    paymentAmount = processInvoiceCategory(otherInvoices, paymentAmount, invIdToInvoiceItemMap, invoiceItemIdBalanceToPay, wrapperPayment, updateInvoiceItems, insertTransations, processedCombinations, cm, rec, recToUpdateMap, cmToUpdateMap);
                }
            }
        }
        
        // Push DML updates
        try {
            if (insertTransations.size() > 0) insert insertTransations;
        } catch (Exception e) { throw new IllegalArgumentException(' ERROR INSERTING TRANSACTIONS: ' + e.getMessage()); }
        
        try {
            if (recToUpdateMap.size() > 0) update recToUpdateMap.values();
        } catch (Exception e) { throw new IllegalArgumentException(' ERROR UPDATING RECEIPTS: ' + e.getMessage()); }
        
        try {
            if (cmToUpdateMap.size() > 0) update cmToUpdateMap.values();
        } catch (Exception e) { throw new IllegalArgumentException(' ERROR UPDATING CREDIT MEMOS: ' + e.getMessage()); }
        
        try {
            if (updateInvoiceItems.size() > 0) update updateInvoiceItems.values();
        } catch (Exception e) { throw new IllegalArgumentException(' ERROR UPDATING INVOICE ITEMS: ' + e.getMessage()); }
            
        // Update payment plan on unit - Requerying just like the Batch class to get fresh rollup summaries
        Set<Id> customerUnitIds = new Set<Id>();
        for (Invoice__c inv : queriedInvoices) {
            if (inv.Customer_Unit__c != null) {
                customerUnitIds.add(inv.Customer_Unit__c);
            }
        }
        
        if (customerUnitIds.size() > 0) {
            List<Invoice__c> invToUpdate = [
                SELECT Id, Invoice_Description__c, Due_Amount_Inclusive_VAT__c, Payment_Term__c, 
                       Payment_Term__r.Paid_Amount__c, Payment_Term__r.Paid_Amount_Number__c, 
                       Adjusted_Amount__c, Amount_Paid__c, Invoice_Status__c, Invoice_Category__c, Is_Migrated__c 
                FROM Invoice__c 
                WHERE Customer_Unit__c IN :customerUnitIds
                AND Invoice_Category__c != 'Proforma'
                AND Invoice_Status__c IN ('Open','Paid','Partially Paid') 
                AND Payment_Term__c != null 
                AND Reversal_Invoice__c = false
            ];
            
            // Pre-validate: only update Payment Line Items that actually exist in the DB
            // Prevents INVALID_CROSS_REFERENCE_KEY when Invoice.Payment_Term__c points to a deleted record
            Set<Id> allPtIds = new Set<Id>();
            for (Invoice__c inv : invToUpdate) {
                if (inv.Payment_Term__c != null) allPtIds.add(inv.Payment_Term__c);
            }
            Map<Id, Payment_Line_Item__c> existingPtMap = new Map<Id, Payment_Line_Item__c>([
                SELECT Id FROM Payment_Line_Item__c WHERE Id IN :allPtIds
            ]);

            List<Payment_Line_Item__c> ptToUpdate = new List<Payment_Line_Item__c>();
            List<Id> ptIdUniq = new List<Id>();
            
            for (Invoice__c inv : invToUpdate) {
                // Skip if Payment Line Item was deleted (orphaned reference on Invoice)
                if (!existingPtMap.containsKey(inv.Payment_Term__c)) continue;

                if (!ptIdUniq.contains(inv.Payment_Term__c)) {
                    ptIdUniq.add(inv.Payment_Term__c);
                    Decimal newAmt = inv.Amount_Paid__c != null ? inv.Amount_Paid__c : 0;
                    if (inv.Adjusted_Amount__c != null)
                        newAmt += inv.Adjusted_Amount__c;
                    Payment_Line_Item__c tempPt = new Payment_Line_Item__c();
                    tempPt.Id = inv.Payment_Term__c;
                    tempPt.Paid_Amount__c = newAmt;
                    tempPt.Paid_Amount_Number__c = newAmt;
                    ptToUpdate.add(tempPt);
                }
            }
            
            try {
                if (ptToUpdate.size() > 0) update ptToUpdate;
            } catch (Exception e) { throw new IllegalArgumentException(' ERROR UPDATING PAYMENT LINE ITEMS: ' + e.getMessage()); }
        }
    }
    
    // Extracted processing pattern directly from the batch class into a helper method to keep code DRY
    private static Decimal processInvoiceCategory(List<Invoice__c> invoices, Decimal paymentAmount, Map<Id,List<Invoice_Item__c>> invIdToInvoiceItemMap, Map<ID,Decimal> invoiceItemIdBalanceToPay, ReversePaymentWrapper wrapperPayment, Map<ID,Invoice_Item__c> updateInvoiceItems, List<Transaction__c> insertTransations, Set<String> processedCombinations, Credit_Memo__c cm, Receipt__c rec, Map<Id, Receipt__c> recToUpdateMap, Map<Id, Credit_Memo__c> cmToUpdateMap) {
        
        for (Invoice__c inv : invoices) {
            if (invIdToInvoiceItemMap.containsKey(inv.Id)) {
                for (Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)) {
                    if (paymentAmount > 0) {
                        Wrapper wrp = applyAmountOnInvoice(paymentAmount, invoiceItemIdBalanceToPay, invItem, wrapperPayment, updateInvoiceItems);
                        paymentAmount = wrp.UnappliedAmount;
                        
                        if (wrp.recordId != null) {
                            Transaction__c tr = new Transaction__c();
                            
                            // check if cm or rec
                            if (getObjectTypeById(wrp.recordId)) {
                                tr.Credit_Memo__c = wrp.recordId;
                                cm.Applied_Amount_Number__c = (cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c : 0) + wrp.appliedAmount; 
                                cmToUpdateMap.put(cm.Id, cm);
                            } else {
                                tr.Receipt__c = wrp.recordId;
                                rec.Applied_Amount_Number__c = (rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c : 0) + wrp.appliedAmount;
                                recToUpdateMap.put(rec.Id, rec);
                            }
                            
                            tr.Invoice_Item__c = invItem.Id;
                            tr.Amount_Number__c = wrp.appliedAmount;
                            tr.Sync_Transaction_to_Oracle__c = true;
                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                            tr.GL_Date__c = System.today();
                            
                            String uniqueKey = wrp.recordId + '-' + invItem.Id;
                            if (!processedCombinations.contains(uniqueKey)) {
                                processedCombinations.add(uniqueKey);
                                insertTransations.add(tr);
                            }
                        }
                    }
                }
            }
        }
        return paymentAmount;
    }
    
    public static Wrapper applyAmountOnInvoice(Decimal UnappliedAmount, Map<ID,Decimal> invoiceItemIdBalanceToPay, Invoice_Item__c invItem, ReversePaymentWrapper wrapperPayment, Map<ID,Invoice_Item__c> updateInvoiceItems) {
        Decimal appliedAmount = 0;
        Decimal balanceToPay = invoiceItemIdBalanceToPay.get(invItem.Id);
        Wrapper wrp = new Wrapper();
        wrp.appliedAmount = 0;
        
        if (UnappliedAmount > balanceToPay && balanceToPay != 0 && balanceToPay != null) {
            invItem.Paid_Amount__c = (invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c : 0) + balanceToPay;
            wrp.appliedAmount = balanceToPay;
            wrp.UnappliedAmount = UnappliedAmount - balanceToPay;
            invoiceItemIdBalanceToPay.put(invItem.Id, 0);
        } else if (UnappliedAmount > 0 && balanceToPay >= UnappliedAmount) {
            invItem.Paid_Amount__c = (invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c : 0) + UnappliedAmount;
            wrp.appliedAmount = UnappliedAmount;
            invoiceItemIdBalanceToPay.put(invItem.Id, balanceToPay - UnappliedAmount);
            wrp.UnappliedAmount = 0;
        } else {
            wrp.UnappliedAmount = UnappliedAmount;
        }
        
        if (wrp.appliedAmount > 0) {
            wrp.recordId = wrapperPayment.payment.Id;
            updateInvoiceItems.put(invItem.Id, invItem);
        }
        
        return wrp;
    }
    
    public static Boolean getObjectTypeById(Id recordId) {
        if (recordId != null && recordId.getSObjectType() == Credit_Memo__c.SObjectType)
            return true;
        else
            return false;
    }
    
    public class Wrapper {
        public Id recordId { get; set; }
        public Decimal appliedAmount { get; set; }
        public Decimal UnappliedAmount { get; set; }
    }
    
    // Wrapper for Receipts & Credit Memos — sorts ASCENDING (oldest date applied first)
    public class ReversePaymentWrapper implements Comparable {
        public SObject payment;
        public Date customDate;
        
        public ReversePaymentWrapper(SObject payment, Date customDate) {
            this.payment = payment;
            this.customDate = customDate;
        }
        
        public Integer compareTo(Object obj) {
            ReversePaymentWrapper other = (ReversePaymentWrapper)obj;
            if(this.customDate == null && other.customDate == null) return 0;
            if(this.customDate == null) return 1;
            if(other.customDate == null) return -1;
            if (this.customDate == other.customDate) return 0;
            return this.customDate < other.customDate ? -1 : 1; // ASCENDING — oldest first
        }
    }
    
    // Wrapper for Invoices — sorts DESCENDING (newest Invoice_Due_Date__c paid first)
    public class InvoiceWrapper implements Comparable {
        public Invoice__c invoice;
        public Date invoiceDate;
        
        public InvoiceWrapper(Invoice__c invoice, Date invoiceDate) {
            this.invoice = invoice;
            this.invoiceDate = invoiceDate;
        }
        
        public Integer compareTo(Object obj) {
            InvoiceWrapper other = (InvoiceWrapper)obj;
            if(this.invoiceDate == null && other.invoiceDate == null) return 0;
            if(this.invoiceDate == null) return 1;
            if(other.invoiceDate == null) return -1;
            if (this.invoiceDate == other.invoiceDate) return 0;
            return this.invoiceDate > other.invoiceDate ? -1 : 1; // DESCENDING — newest first
        }
    }
}