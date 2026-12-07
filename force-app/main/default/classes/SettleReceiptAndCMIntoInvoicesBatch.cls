public without sharing class SettleReceiptAndCMIntoInvoicesBatch implements Database.Batchable<Id>{
        //List<Id> receiptIds = new List<Id>();
    List<Id> unitIds = new List<Id>();
    Map<Id,List<Receipt__c>> unitIdToReceipsMap = new Map<Id,List<Receipt__c>>();
    Map<Id,List<Invoice__c>> unitIdToInvoicesMap = new Map<Id,List<Invoice__c>>();
    Map<Id,List<Credit_Memo__c>> unitIdToCreditMemoMap = new Map<Id,List<Credit_Memo__c>>();
    
    public SettleReceiptAndCMIntoInvoicesBatch(List<Id> unitIds) {
        this.unitIds = unitIds;
		List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'}; //Receipt-Oracle_Number__c, invoice -Oracle_Invoice_Id__c
        this.unitIds = unitIds;
        if(unitIds.size() > 0){
            for(Customer_Unit__c unit : [SELECT Id, Name, (SELECT Id,Receipt_Date__c, Name, Unapplied_Amount__c,Customer_Unit__c, Applied_Amount_Number__c FROM Receipts__r WHERE (OIC_Paas_Id__c != null AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled' AND Oracle_Receipt_Status__c = 'CLEARED' AND Sync_Receipt_Reversal_to_Oracle__c = false) OR (is_migrated__c = true AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled' AND Sync_Receipt_Reversal_to_Oracle__c = false AND Oracle_Receipt_Status__c = 'CLEARED' ) order by Receipt_Date__c asc), 
                                        (SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,Invoice_Description__c FROM Invoices__r WHERE 
                                         (OIC_Paas_Id__c != null AND OIC_Paas_Id__c != '-1' AND BalanceToPay__c > 0 AND Invoice_Category__c IN:invoiceCategory  AND Invoice_Status__c IN:invoiceStatus) 
                                         OR (is_migrated__c = true AND BalanceToPay__c > 0 AND Invoice_Category__c IN:invoiceCategory AND Invoice_Status__c IN:invoiceStatus)
                                         ORDER BY Invoice_Due_Date__c ASC),
                                         (select id,Unapplied_Amount__c,Applied_Amount_Number__c,Credit_Memo_Date__c,Credit_Amount_Number__c from Credit_Memos__r where 
                                         (Credit_Memo_Type__c = 'Fund Transfer' 
                                         or Odoo_Description__c in ('Manual Receipt Adjustment','Discount Given') ) 
                                         and Status__c in ('Open','Partially Applied') 
                                         and (OIC_Paas_Id__c != null or Is_Migrated__c = true) order by Credit_Memo_Date__c asc)
                                        FROM Customer_Unit__c WHERE Id IN: unitIds and Unit_Active__c = 'Yes']){
                                            
                                            if(unit.Receipts__r.size() > 0){
                                                this.unitIdToReceipsMap.put(unit.Id, unit.Receipts__r);
                                            }
                                            
                                            if(unit.Invoices__r.size() > 0){
                                                this.unitIdToInvoicesMap.put(unit.Id, unit.Invoices__r);
                                            }

                                            if(unit.Credit_Memos__r.size() > 0)
                                                unitIdToCreditMemoMap.put(unit.Id, unit.Credit_Memos__r);
                
            }
        }
        System.debug(this.unitIdToReceipsMap);
        System.debug(this.unitIdToInvoicesMap);
    }
    
    public Iterable<Id> start(Database.BatchableContext bc){
        List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'};
        if(unitIds.size() > 0){
            for(Customer_Unit__c unit : [SELECT Id, Name, (SELECT Id,Receipt_Date__c, Name, Unapplied_Amount__c,Customer_Unit__c,Applied_Amount_Number__c FROM Receipts__r WHERE (OIC_Paas_Id__c != null AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled'  AND Sync_Receipt_Reversal_to_Oracle__c = false and Oracle_Receipt_Status__c = 'CLEARED') OR (is_migrated__c = true AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled'  AND Sync_Receipt_Reversal_to_Oracle__c = false AND Oracle_Receipt_Status__c = 'CLEARED') order by Receipt_Date__c asc), 
                                        (SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,Invoice_Description__c FROM Invoices__r 
                                        WHERE (OIC_Paas_Id__c != null AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) OR (is_migrated__c = true AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) ORDER BY Invoice_Due_Date__c ASC), 
                                        (select id,Unapplied_Amount__c,Applied_Amount_Number__c,Credit_Memo_Date__c,Credit_Amount_Number__c from Credit_Memos__r where 
                                         (Credit_Memo_Type__c = 'Fund Transfer' 
                                         or Odoo_Description__c in ('Manual Receipt Adjustment','Discount Given') ) 
                                         and Status__c in ('Open','Partially Applied')
                                         and (OIC_Paas_Id__c != null or Is_Migrated__c = true) order by Credit_Memo_Date__c asc)
                                        FROM Customer_Unit__c WHERE Id IN: unitIds and Unit_Active__c = 'Yes']){
                                            
                                            if(unit.Receipts__r.size() > 0){
                                                unitIdToReceipsMap.put(unit.Id, unit.Receipts__r);
                                            }
                                            
                                            if(unit.Invoices__r.size() > 0){
                                                unitIdToInvoicesMap.put(unit.Id, unit.Invoices__r);
                                            }

                                            if(unit.Credit_Memos__r.size() > 0)
                                                unitIdToCreditMemoMap.put(unit.Id, unit.Credit_Memos__r);
                
            }
        }
        
        
        return unitIdToReceipsMap.keySet();
    }
    
    public void execute(Database.BatchableContext bc, List<Id> units){
        createTransactionRecords(units);
        
        
    }
    
    public void finish(Database.BatchableContext bc){
        system.debug(unitIds.size());
        List<invoice__c> invToUpdate3  = [select id, Invoice_Description__c,Due_Amount_Inclusive_VAT__c, Payment_Term__c, Payment_Term__r.Paid_Amount__c, Payment_Term__r.Paid_Amount_Number__c, Adjusted_Amount__c,  Amount_Paid__c, Invoice_Status__c, Invoice_Category__c, Is_Migrated__c 
        from invoice__c  where Customer_Unit__c  in:unitIds
        and Invoice_Category__c !='Proforma'
        and invoice_status__c in ('Paid','Partially Paid') and Payment_Term__c !=null];

        List<Payment_Line_Item__c> ptToUpdate3 = new List<Payment_Line_Item__c>();
        List<Id> ptIdUniq = new List<Id>();

        for(invoice__c inv : invToUpdate3){
            if(!ptIdUniq.contains(inv.Payment_Term__c)){
                ptIdUniq.add(inv.Payment_Term__c);
                Decimal newAmt = inv.Amount_Paid__c;
                if(inv.Adjusted_Amount__c != null)
                    newAmt +=  inv.Adjusted_Amount__c;
                Payment_Line_Item__c tempPt = new Payment_Line_Item__c();
                tempPt.Id = inv.Payment_Term__c;
                tempPt.Paid_Amount__c = newAmt;
                tempPt.Paid_Amount_Number__c = newAmt;
                ptToUpdate3.add(tempPt);
                }
            }

        update ptToUpdate3;
    }
    
   	public Boolean createTransactionRecords(List<Id> units){
        System.debug('unitIdToReceipsMap >> ' +this.unitIdToReceipsMap);
        System.debug('unitIdToInvoicesMap >> ' +this.unitIdToInvoicesMap);
        Map<Id,List<Invoice_Item__c>> invIdToInvoiceItemMap = new Map<Id,List<Invoice_Item__c>>();
        Map<ID,Decimal> invoiceItemIdBalanceToPay = new Map<Id,Decimal>();
        Map<ID,Boolean> isMigratedMap = new Map<Id,Boolean>();
        Map<ID,Id> InvoiceToRecipetMap = new Map<Id,Id>();
        
        List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'};
            
        for(Invoice__c inv : [SELECT Id, Name,is_migrated__c, BalanceToPay__c,Invoice_Description__c, VAT_Amount__c, Payment_Term__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c, Customer_Unit__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c, (SELECT Id, Name, BalanceToPay__c, Paid_Amount__c, Due_Amount_Number__c FROM Invoice_Items__r WHERE BalanceToPay__c > 0 AND Status__c IN:invoiceStatus) 
                                     FROM Invoice__c WHERE (Customer_Unit__c IN: units AND OIC_Paas_Id__c != null AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) 
                              		 OR (Customer_Unit__c IN: units AND is_migrated__c = true and BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND 
                                     Invoice_Status__c IN: invoiceStatus) ORDER BY Invoice_Due_Date__c ASC]){
                                         
                                         if(inv.Invoice_Items__r.size() > 0){
                                             invIdToInvoiceItemMap.put(inv.Id, inv.Invoice_Items__r);
                                             invoiceItemIdBalanceToPay.put(inv.Invoice_Items__r[0].id,inv.Invoice_Items__r[0].BalanceToPay__c);
                                         }
                                         
                                         if(inv.is_migrated__c)
                                            isMigratedMap.put(inv.Id , true);
                                            
                
            }
        
        
        Map<ID,Invoice_Item__c> updateInvoiceItems = new Map<Id,Invoice_Item__c>();
        List<Receipt__c> updateReceipts = new List<Receipt__c>();
        List<Credit_Memo__c> updateCreditMemo = new List<Credit_Memo__c>();
        List<Transaction__c> insertTransations = new List<Transaction__c>();
        
        for(Id unitId : units){
            List<Receipt__c> receipList = new List<Receipt__c>();
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            List<Credit_Memo__c> creditMemoList = new List<Credit_Memo__c>();
            
            if(this.unitIdToReceipsMap.containsKey(unitId))
            {
                receipList = this.unitIdToReceipsMap.get(unitId);
            }
            if(this.unitIdToInvoicesMap.containsKey(unitId)){
                invoiceList = this.unitIdToInvoicesMap.get(unitId);
            }

            if(this.unitIdToCreditMemoMap.containsKey(unitId)){
                creditMemoList = this.unitIdToCreditMemoMap.get(unitId);
            }

            Map<id,Invoice__c> vatInvoices = new Map<id,Invoice__c>();
            
            Map<id,Invoice__c> otherChargeInvoicesForRegistrationFee = new Map<id,Invoice__c>();

            List<Invoice__c> adminFeeInvoices = new List<Invoice__c>();
            List<Invoice__c> oqudFeesInvoices = new List<Invoice__c>();
            List<Invoice__c> DPInvoices = new List<Invoice__c>();
            List<Invoice__c> otherChargeInvoices = new List<Invoice__c>();
            List<Invoice__c> installmentInvoices = new List<Invoice__c>();
            List<Invoice__c> otherInvoices = new List<Invoice__c>();


            
            
            Map<Id,Decimal> mapInvoiceIdWithAppliedAmount = new Map<ID,Decimal>();
            
            if(invoiceList.size() > 0){
                for(Invoice__c inv : invoiceList){
                    System.debug('inv '+inv);
                    
                    mapInvoiceIdWithAppliedAmount.put(inv.Id,inv.Amount_Paid__c != null ? inv.Amount_Paid__c : 0);

                    if(inv.Invoice_Description__c.containsIgnoreCase('Admin')){
                        adminFeeInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c.containsIgnoreCase('Oqood') || inv.Invoice_Description__c.containsIgnoreCase('Registration')){
                        oqudFeesInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c == 'DP' ){
                        DPInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c.containsIgnoreCase('Installment') ){
                        installmentInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c.containsIgnoreCase('other')){
                        otherChargeInvoices.add(inv);
                    }
                    else{
                        otherInvoices.add(inv);                       
                    }
                }
            }
            
            //adding custom sort
            List<ReceiptCustomSort> wrappedList = new List<ReceiptCustomSort>();
            
            for (Receipt__c rec : receipList) {
                wrappedList.add(new ReceiptCustomSort(rec));
            }
            
            wrappedList.sort();
            
            List<Receipt__c> sortedRec = new List<Receipt__c>();
            
            for (ReceiptCustomSort w : wrappedList) {
                sortedRec.add(w.rec);
            }
                
            
            for(Receipt__c rec : sortedRec){
                System.debug('rec '+rec);

                if(unitIdToCreditMemoMap.containskey(rec.Customer_Unit__c)){
                    for(Credit_Memo__c cm : unitIdToCreditMemoMap.get(rec.Customer_Unit__c)){
                        //check if credit memo needs to be applied
                        if(cm.Credit_Memo_Date__c < rec.Receipt_Date__c && cm.Applied_Amount_Number__c < cm.Credit_Amount_Number__c){
                            Decimal UnappliedAmount = cm.Unapplied_Amount__c;
                            if(oqudFeesInvoices.size() > 0 && UnappliedAmount > 0){
                                for(Invoice__c inv : oqudFeesInvoices){
                                    for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                                        Decimal appliedAmount = 0;
                                        if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                            appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                            UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                            invoiceItemIdBalanceToPay.put(invItem.id,0);
                                        }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                            appliedAmount = UnappliedAmount;
                                            invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                            UnappliedAmount = 0;
                                        }

                                        if(appliedAmount > 0){
                                            updateInvoiceItems.put(invItem.Id,invItem);
                                            
                                            Transaction__c tr = new Transaction__c();
                                            tr.Credit_Memo__c = cm.Id;
                                            tr.Invoice_Item__c = invItem.Id;
                                            tr.Amount_Number__c =  appliedAmount;
                                            tr.Sync_Transaction_to_Oracle__c = true;
                                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                            tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                            insertTransations.add(tr);
                                            mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                            cm.Applied_Amount_Number__c = cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                                        }
                                    }
                                }
                            }
                            if(adminFeeInvoices.size() > 0 && UnappliedAmount > 0){
                                for(Invoice__c inv : adminFeeInvoices){
                                    for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                                        Decimal appliedAmount = 0;
                                        if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                            appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                            UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                            invoiceItemIdBalanceToPay.put(invItem.id,0);
                                        }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                            appliedAmount = UnappliedAmount;
                                            invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                            UnappliedAmount = 0;
                                        }

                                        if(appliedAmount > 0){
                                            updateInvoiceItems.put(invItem.Id,invItem);
                                            
                                            Transaction__c tr = new Transaction__c();
                                            tr.Credit_Memo__c = cm.Id;
                                            tr.Invoice_Item__c = invItem.Id;
                                            tr.Amount_Number__c =  appliedAmount;
                                            tr.Sync_Transaction_to_Oracle__c = true;
                                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                            tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                            insertTransations.add(tr);
                                            mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                            cm.Applied_Amount_Number__c = cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                                        }
                                    }
                                }
                            }

                            if(DPInvoices.size() > 0 && UnappliedAmount > 0){
                                for(Invoice__c inv : DPInvoices){
                                    for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                                        Decimal appliedAmount = 0;
                                        if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                            appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                            UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                            invoiceItemIdBalanceToPay.put(invItem.id,0);
                                        }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                            appliedAmount = UnappliedAmount;
                                            invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                            UnappliedAmount = 0;
                                        }

                                        if(appliedAmount > 0){
                                            updateInvoiceItems.put(invItem.Id,invItem);
                                            
                                            Transaction__c tr = new Transaction__c();
                                            tr.Credit_Memo__c = cm.Id;
                                            tr.Invoice_Item__c = invItem.Id;
                                            tr.Amount_Number__c =  appliedAmount;
                                            tr.Sync_Transaction_to_Oracle__c = true;
                                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                            tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                            insertTransations.add(tr);
                                            mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                            cm.Applied_Amount_Number__c = cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                                        }
                                    }
                                }
                            }

                            if(otherChargeInvoices.size() > 0 && UnappliedAmount > 0){
                                for(Invoice__c inv : otherChargeInvoices){
                                    for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                                        Decimal appliedAmount = 0;
                                        if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                            appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                            UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                            invoiceItemIdBalanceToPay.put(invItem.id,0);
                                        }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                            appliedAmount = UnappliedAmount;
                                            invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                            UnappliedAmount = 0;
                                        }

                                        if(appliedAmount > 0){
                                            updateInvoiceItems.put(invItem.Id,invItem);
                                            
                                            Transaction__c tr = new Transaction__c();
                                            tr.Credit_Memo__c = cm.Id;
                                            tr.Invoice_Item__c = invItem.Id;
                                            tr.Amount_Number__c =  appliedAmount;
                                            tr.Sync_Transaction_to_Oracle__c = true;
                                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                            tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                            insertTransations.add(tr);
                                            mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                            cm.Applied_Amount_Number__c = cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                                        }
                                    }
                                }
                            }

                            if(installmentInvoices.size() > 0 && UnappliedAmount > 0){
                                for(Invoice__c inv : installmentInvoices){
                                    for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                                        Decimal appliedAmount = 0;
                                        if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                            appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                            UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                            invoiceItemIdBalanceToPay.put(invItem.id,0);
                                        }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                            appliedAmount = UnappliedAmount;
                                            invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                            UnappliedAmount = 0;
                                        }

                                        if(appliedAmount > 0){
                                            updateInvoiceItems.put(invItem.Id,invItem);
                                            
                                            Transaction__c tr = new Transaction__c();
                                            tr.Credit_Memo__c = cm.Id;
                                            tr.Invoice_Item__c = invItem.Id;
                                            tr.Amount_Number__c =  appliedAmount;
                                            tr.Sync_Transaction_to_Oracle__c = true;
                                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                            tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                            insertTransations.add(tr);
                                            mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                            cm.Applied_Amount_Number__c = cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                                        }
                                    }
                                }
                            }

                            if(otherInvoices.size() > 0 && UnappliedAmount > 0){
                                for(Invoice__c inv : otherInvoices){
                                    for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                                        Decimal appliedAmount = 0;
                                        if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                            appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                            UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                            invoiceItemIdBalanceToPay.put(invItem.id,0);
                                        }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                            invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                            appliedAmount = UnappliedAmount;
                                            invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                            UnappliedAmount = 0;
                                        }

                                        if(appliedAmount > 0){
                                            updateInvoiceItems.put(invItem.Id,invItem);
                                            
                                            Transaction__c tr = new Transaction__c();
                                            tr.Credit_Memo__c = cm.Id;
                                            tr.Invoice_Item__c = invItem.Id;
                                            tr.Amount_Number__c =  appliedAmount;
                                            tr.Sync_Transaction_to_Oracle__c = true;
                                            tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                            tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                            insertTransations.add(tr);
                                            mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                            cm.Applied_Amount_Number__c = cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                                        }
                                    }
                                }
                            }


                            updateCreditMemo.add(cm);
                        }
                    }
                    
                }

               	Decimal UnappliedAmount = rec.Unapplied_Amount__c;

                
                //OQUD Fees
                if(oqudFeesInvoices.size() > 0 && UnappliedAmount > 0){
                    System.debug('inside oqudFeesInvoices ');
                    for(Invoice__c inv : oqudFeesInvoices){
                        for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                            Decimal appliedAmount = 0;
                            if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                invoiceItemIdBalanceToPay.put(invItem.id,0);
                            }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                appliedAmount = UnappliedAmount;
                                invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                UnappliedAmount = 0;
                            }
                            if(appliedAmount > 0){
                                updateInvoiceItems.put(invItem.Id,invItem);
                                
                                Transaction__c tr = new Transaction__c();
                                tr.Receipt__c = rec.Id;
                                tr.Invoice_Item__c = invItem.Id;
                                tr.Amount_Number__c =  appliedAmount;
                                tr.Sync_Transaction_to_Oracle__c = true;
                                tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                insertTransations.add(tr);
                                InvoiceToRecipetMap.put(rec.Id , inv.Id);
                                mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                rec.Applied_Amount_Number__c = rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                            }
                        }
                    }
                }
                
                //Admin fees
                if(adminFeeInvoices.size() > 0 && UnappliedAmount > 0){
                    System.debug('inside Vat ');
                    for(Invoice__c inv : adminFeeInvoices){
                        for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                            Decimal appliedAmount = 0;
                            if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                invoiceItemIdBalanceToPay.put(invItem.id,0);
                            }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                appliedAmount = UnappliedAmount;
                                invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                UnappliedAmount = 0;
                            }
                            if(appliedAmount > 0){
                                updateInvoiceItems.put(invItem.Id,invItem);
                                
                                Transaction__c tr = new Transaction__c();
                                tr.Receipt__c = rec.Id;
                                tr.Invoice_Item__c = invItem.Id;
                                tr.Amount_Number__c =  appliedAmount;
                                tr.Sync_Transaction_to_Oracle__c = true;
                                tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                insertTransations.add(tr);
                                InvoiceToRecipetMap.put(rec.Id , inv.Id);
                                mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                rec.Applied_Amount_Number__c = rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                            }
                        }
                    }
                }

                //DP 
                if(DPInvoices.size() > 0 && UnappliedAmount > 0){
                    System.debug('inside DP ');
                    for(Invoice__c inv : DPInvoices){
                        for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                            Decimal appliedAmount = 0;
                            if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                invoiceItemIdBalanceToPay.put(invItem.id,0);
                            }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                appliedAmount = UnappliedAmount;
                                invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                UnappliedAmount = 0;
                            }
                            if(appliedAmount > 0){
                                updateInvoiceItems.put(invItem.Id,invItem);
                                
                                Transaction__c tr = new Transaction__c();
                                tr.Receipt__c = rec.Id;
                                tr.Invoice_Item__c = invItem.Id;
                                tr.Amount_Number__c =  appliedAmount;
                                tr.Sync_Transaction_to_Oracle__c = true;
                                tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                insertTransations.add(tr);
                                InvoiceToRecipetMap.put(rec.Id , inv.Id);
                                mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                rec.Applied_Amount_Number__c = rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                            }
                        }
                    }
                }
                
                
                
               	if(otherChargeInvoices.size() > 0 && UnappliedAmount > 0){
                    System.debug('inside otherChargeInvoices ');
                    for(Invoice__c inv : otherChargeInvoices){
                        System.debug('otherChargeInvoices ' + inv);
                        for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                            
                            Decimal appliedAmount = 0;
                            if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                invoiceItemIdBalanceToPay.put(invItem.id,0);
                            }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                appliedAmount = UnappliedAmount;
                                invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                UnappliedAmount = 0;
                            }
                            if(appliedAmount > 0){
                                updateInvoiceItems.put(invItem.Id,invItem);
                                
                                Transaction__c tr = new Transaction__c();
                                tr.Receipt__c = rec.Id;
                                tr.Invoice_Item__c = invItem.Id;
                                tr.Amount_Number__c =  appliedAmount;
                                tr.Sync_Transaction_to_Oracle__c = true;
                                tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                insertTransations.add(tr);
                                InvoiceToRecipetMap.put(rec.Id , inv.Id);
                                mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                rec.Applied_Amount_Number__c = rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                            }
                        }
                    }
                }
                
                 if(installmentInvoices.size() > 0 && UnappliedAmount > 0){
                    System.debug('inside installmentInvoices ');
                    for(Invoice__c inv : installmentInvoices){
                        System.debug('installmentInvoices ' + inv);
                        for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                            Decimal appliedAmount = 0;
                            if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                invoiceItemIdBalanceToPay.put(invItem.id,0);
                                
                            }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                appliedAmount = UnappliedAmount;
                                invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                UnappliedAmount = 0;
                            }
                            if(appliedAmount > 0){
                                updateInvoiceItems.put(invItem.Id,invItem);
                                
                                Transaction__c tr = new Transaction__c();
                                tr.Receipt__c = rec.Id;
                                tr.Invoice_Item__c = invItem.Id;
                                tr.Amount_Number__c =  appliedAmount;
                                tr.Sync_Transaction_to_Oracle__c = true;
                                tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                insertTransations.add(tr);
                                InvoiceToRecipetMap.put(rec.Id , inv.Id);
                                mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                rec.Applied_Amount_Number__c = rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                            }
                        }
                    }
                }

                 if(otherInvoices.size() > 0 && UnappliedAmount > 0){
                    System.debug('inside otherInvoices ');
                    for(Invoice__c inv : otherInvoices){
                        for(Invoice_Item__c invItem : invIdToInvoiceItemMap.get(inv.Id)){
                            Decimal appliedAmount = 0;
                            if(UnappliedAmount > invoiceItemIdBalanceToPay.get(invItem.id) && invoiceItemIdBalanceToPay.get(invItem.id) != 0){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + invoiceItemIdBalanceToPay.get(invItem.id) : invoiceItemIdBalanceToPay.get(invItem.id);
                                appliedAmount = invoiceItemIdBalanceToPay.get(invItem.id);
                                UnappliedAmount = UnappliedAmount - invoiceItemIdBalanceToPay.get(invItem.id);
                                invoiceItemIdBalanceToPay.put(invItem.id,0);
                            }else if(UnappliedAmount > 0 && invoiceItemIdBalanceToPay.get(invItem.id) >= UnappliedAmount){
                                invItem.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c + UnappliedAmount : UnappliedAmount;
                                appliedAmount = UnappliedAmount;
                                invoiceItemIdBalanceToPay.put(invItem.id,invoiceItemIdBalanceToPay.get(invItem.id) - UnappliedAmount);
                                UnappliedAmount = 0;
                            }
                            if(appliedAmount > 0){
                                updateInvoiceItems.put(invItem.Id,invItem);
                                
                                Transaction__c tr = new Transaction__c();
                                tr.Receipt__c = rec.Id;
                                tr.Invoice_Item__c = invItem.Id;
                                tr.Amount_Number__c =  appliedAmount;
                                tr.Sync_Transaction_to_Oracle__c = true;
                                tr.Trnasaction_Date__c = inv.Invoice_Due_Date__c != null ? inv.Invoice_Due_Date__c : null;
                                tr.GL_Date__c = inv.GL_Date__c != null ? inv.GL_Date__c : null;
                                insertTransations.add(tr);
                                InvoiceToRecipetMap.put(rec.Id , inv.Id);
                                mapInvoiceIdWithAppliedAmount.put(inv.id,mapInvoiceIdWithAppliedAmount.get(inv.Id)+appliedAmount);
                                rec.Applied_Amount_Number__c = rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c + appliedAmount : appliedAmount;
                            }
                        }
                    }
                }
                
                
                updateReceipts.add(rec);
                
            }
        }
        
        System.debug('updateInvoiceItems '+updateInvoiceItems);
        System.debug('updateReceipts '+updateReceipts);
        System.debug('insertTransations '+insertTransations);
        List<ID> transIDs = new List<ID>();
        
        if(insertTransations.size() > 0){
            	insert insertTransations;
            for(Transaction__c tr:insertTransations){
                id invoiceId;
                if(InvoiceToRecipetMap.containsKey(tr.Receipt__c))
                    invoiceId = InvoiceToRecipetMap.get(tr.Receipt__c);
                
                //do not add to transaction list if it is a migrated record
                if(invoiceId != null && isMigratedMap.containsKey(invoiceId))
                {
                    //is migrated
                }
                else
                	transIDs.add(tr.id);
            }
        }
        
        if(updateInvoiceItems.size() > 0){
            update updateInvoiceItems.values();
        }
        
        if(updateReceipts.size() > 0){
            update updateReceipts;
        }

        if(updateCreditMemo.size() > 0){
            update updateCreditMemo;
        }

        if(transIDs.size() > 0){
            //System.enqueueJob(new createTransactionCallOutQueueable(transIDs,'Receipt__c' )); 
            System.enqueueJob(new OracleCalloutControllerQueueable(transIDs, 'RecieptCallout', 'Application'));  
        }
        
        return true;
    }
}