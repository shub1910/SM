public class SettleReceiptIntoInvoicesBatch implements Database.Batchable<Id> , Database.AllowsCallouts{
    //List<Id> receiptIds = new List<Id>();
    List<Id> unitIds = new List<Id>();
    Map<Id,List<Receipt__c>> unitIdToReceipsMap = new Map<Id,List<Receipt__c>>();
    Map<Id,List<Invoice__c>> unitIdToInvoicesMap = new Map<Id,List<Invoice__c>>();
    Public Static Boolean runCreditMemoAfterReciptApplied = false;
    
    public SettleReceiptIntoInvoicesBatch(List<Id> unitIds) {
        this.unitIds = unitIds;
		List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'}; //Receipt-Oracle_Number__c, invoice -Oracle_Invoice_Id__c
        this.unitIds = unitIds;
        if(unitIds.size() > 0){
            for(Customer_Unit__c unit : [SELECT Id, Name, (SELECT Id,Receipt_Date__c, Name, Unapplied_Amount__c, Applied_Amount_Number__c FROM Receipts__r WHERE (OIC_Paas_Id__c != null AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled' AND Oracle_Receipt_Status__c = 'CLEARED' AND Sync_Receipt_Reversal_to_Oracle__c = false) OR (is_migrated__c = true AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled' AND Sync_Receipt_Reversal_to_Oracle__c = false AND Oracle_Receipt_Status__c = 'CLEARED' ) order by Receipt_Date__c asc), 
                                        (SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,Invoice_Description__c FROM Invoices__r WHERE 
                                         (OIC_Paas_Id__c != null AND OIC_Paas_Id__c != '-1' AND BalanceToPay__c > 0 AND Invoice_Category__c IN:invoiceCategory  AND Invoice_Status__c IN:invoiceStatus) 
                                         OR (is_migrated__c = true AND BalanceToPay__c > 0 AND Invoice_Category__c IN:invoiceCategory AND Invoice_Status__c IN:invoiceStatus)
                                         ORDER BY Invoice_Due_Date__c ASC) 
                                        FROM Customer_Unit__c WHERE Id IN: unitIds and Unit_Active__c = 'Yes']){
                                            
                                            if(unit.Receipts__r.size() > 0){
                                                this.unitIdToReceipsMap.put(unit.Id, unit.Receipts__r);
                                            }
                                            
                                            if(unit.Invoices__r.size() > 0){
                                                this.unitIdToInvoicesMap.put(unit.Id, unit.Invoices__r);
                                            }
                
            }
        }
        System.debug(this.unitIdToReceipsMap);
        System.debug(this.unitIdToInvoicesMap);
    }
    
    public Iterable<Id> start(Database.BatchableContext bc){
        List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'};
        if(unitIds.size() > 0){
            for(Customer_Unit__c unit : [SELECT Id, Name, (SELECT Id,Receipt_Date__c, Name, Unapplied_Amount__c, Applied_Amount_Number__c FROM Receipts__r WHERE (OIC_Paas_Id__c != null AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled'  AND Sync_Receipt_Reversal_to_Oracle__c = false and Oracle_Receipt_Status__c = 'CLEARED') OR (is_migrated__c = true AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled'  AND Sync_Receipt_Reversal_to_Oracle__c = false AND Oracle_Receipt_Status__c = 'CLEARED') order by Receipt_Date__c asc), 
                                        (SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,Invoice_Description__c FROM Invoices__r 
                                        WHERE (OIC_Paas_Id__c != null AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) OR (is_migrated__c = true AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) ORDER BY Invoice_Due_Date__c ASC) 
                                        FROM Customer_Unit__c WHERE Id IN: unitIds and Unit_Active__c = 'Yes']){
                                            
                                            if(unit.Receipts__r.size() > 0){
                                                unitIdToReceipsMap.put(unit.Id, unit.Receipts__r);
                                            }
                                            
                                            if(unit.Invoices__r.size() > 0){
                                                unitIdToInvoicesMap.put(unit.Id, unit.Invoices__r);
                                            }
                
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
        and invoice_status__c in ('Open','Paid','Partially Paid') and Payment_Term__c !=null and Reversal_Invoice__c = false];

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

        if(SettleReceiptIntoInvoicesBatch.runCreditMemoAfterReciptApplied)
            Database.executeBatch(new SettleCreditMemoIntoInvoicesBatch(unitIds) , 1);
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
        List<Transaction__c> insertTransations = new List<Transaction__c>();
        
        for(Id unitId : units){
            List<Receipt__c> receipList = new List<Receipt__c>();
            List<Invoice__c> invoiceList = new List<Invoice__c>();
            
            if(this.unitIdToReceipsMap.containsKey(unitId))
            {
                receipList = this.unitIdToReceipsMap.get(unitId);
            }
            if(this.unitIdToInvoicesMap.containsKey(unitId)){
                invoiceList = this.unitIdToInvoicesMap.get(unitId);
            }
            
            Map<id,Invoice__c> vatInvoices = new Map<id,Invoice__c>();
            
            Map<id,Invoice__c> otherChargeInvoicesForRegistrationFee = new Map<id,Invoice__c>();
            
            /* Mo change : making below maps to list as it doesnt maintain order
            Map<id,Invoice__c> adminFeeInvoices = new Map<id,Invoice__c>();
            Map<id,Invoice__c> oqudFeesInvoices = new Map<id,Invoice__c>();
            Map<id,Invoice__c> DPInvoices = new Map<id,Invoice__c>();
            Map<id,Invoice__c> otherChargeInvoices = new Map<id,Invoice__c>();
            Map<id,Invoice__c> installmentInvoices = new Map<id,Invoice__c>();
            Map<id,Invoice__c> otherInvoices = new Map<id,Invoice__c>();
            */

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
                    /*if(inv.Payment_Term__c != null){
                        if(inv.VAT_Amount__c > 0){
                            vatInvoices.put(inv.Id,inv);
                            mapInvoiceIdWithAppliedAmount.put(inv.Id,inv.Amount_Paid__c != null ? inv.Amount_Paid__c : 0);
                        }else{
                            installmentInvoices.put(inv.Id,inv);
                            mapInvoiceIdWithAppliedAmount.put(inv.Id,inv.Amount_Paid__c != null ? inv.Amount_Paid__c : 0);
                        }
                    }
                    
                    if(inv.Payment_Term__c == null){
                        otherChargeInvoices.put(inv.Id,inv);
                        mapInvoiceIdWithAppliedAmount.put(inv.Id,inv.Amount_Paid__c != null ? inv.Amount_Paid__c : 0);
                    }*/
                    
                    mapInvoiceIdWithAppliedAmount.put(inv.Id,inv.Amount_Paid__c != null ? inv.Amount_Paid__c : 0);
                    /*if(inv.VAT_Amount__c > 0){
                        vatInvoices.put(inv.Id,inv);
                    }
                    else if(inv.Payment_Term__c != null){
                        if(inv.Payment_Term__r.Installment__c == 'DP'){
                            DPInvoices.put(inv.Id,inv);
                        }
                        else
                        {
                            installmentInvoices.put(inv.Id,inv);
                        }
                    }
                    else if(inv.Additional_Charge_Line_Item__c != null){
                        if(inv.Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c == 'Registration Fees'){
                            otherChargeInvoicesForRegistrationFee.put(inv.Id,inv);
                        }
                        else{
                            otherChargeInvoices.put(inv.Id,inv);
                        }
                    }*/

                    if(inv.Invoice_Description__c.containsIgnoreCase('Admin')){
                        //adminFeeInvoices.put(inv.Id,inv);
                        adminFeeInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c.containsIgnoreCase('Oqood') || inv.Invoice_Description__c.containsIgnoreCase('Registration')){
                        //oqudFeesInvoices.put(inv.Id,inv);
                        oqudFeesInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c == 'DP' ){
                        //DPInvoices.put(inv.Id,inv);
                        DPInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c.containsIgnoreCase('Installment') ){
                        //installmentInvoices.put(inv.Id,inv);
                        installmentInvoices.add(inv);
                    }
                    else if(inv.Invoice_Description__c.containsIgnoreCase('other')){
                        //otherChargeInvoices.put(inv.Id,inv);
                        otherChargeInvoices.add(inv);
                    }
                    else{
                        //otherInvoices.put(inv.Id,inv);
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
               	Decimal UnappliedAmount = rec.Unapplied_Amount__c;
                
                /*for(Id invID:mapInvoiceIdWithAppliedAmount.keyset()){

                    if(vatInvoices.containskey(invID) && mapInvoiceIdWithAppliedAmount.get(invID) == vatInvoices.get(invID).Due_Amount_Inclusive_VAT__c){
                        vatInvoices.remove(invID);
                    }
                    if(installmentInvoices.containskey(invID) && mapInvoiceIdWithAppliedAmount.get(invID) == installmentInvoices.get(invID).Due_Amount_Inclusive_VAT__c){
                        installmentInvoices.remove(invID);
                    }
                    if(otherChargeInvoices.containskey(invID) && mapInvoiceIdWithAppliedAmount.get(invID) == otherChargeInvoices.get(invID).Due_Amount_Inclusive_VAT__c){
                        otherChargeInvoices.remove(invID);
                    }
                    if(otherChargeInvoicesForRegistrationFee.containskey(invID) && mapInvoiceIdWithAppliedAmount.get(invID) == otherChargeInvoicesForRegistrationFee.get(invID).Due_Amount_Inclusive_VAT__c){
                        otherChargeInvoicesForRegistrationFee.remove(invID);
                    }
                    if(DPInvoices.containskey(invID) && mapInvoiceIdWithAppliedAmount.get(invID) == DPInvoices.get(invID).Due_Amount_Inclusive_VAT__c){
                        DPInvoices.remove(invID);
                    }
                }*/
                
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

        if(transIDs.size() > 0){
            //System.enqueueJob(new createTransactionCallOutQueueable(transIDs,'Receipt__c' )); 
            System.enqueueJob(new OracleCalloutControllerQueueable(transIDs, 'RecieptCallout', 'Application'));  
        }
        
        return true;
    }
    
    @AuraEnabled
    public static Boolean CreateTransactionRecordFromLWC(string unitId){
        system.debug('unitId : '+unitId);
        List<ID> unitIds = new List<Id>();
        unitIds.add(unitId);
        SettleReceiptIntoInvoicesBatch sr = new SettleReceiptIntoInvoicesBatch(unitIds);
        return sr.createTransactionRecords(unitIds);
    }
    

}