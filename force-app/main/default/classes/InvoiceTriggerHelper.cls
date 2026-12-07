public class InvoiceTriggerHelper {
    
    public static void syncToOracle(Map<Id, Invoice__c> newMap, Map<Id, Invoice__c> oldMap){
        List<Invoice__c> invoices = new List<Invoice__c>();
        List<Id> invoiceIds = new List<Id>();
        List<Id> invoiceIdsCancelled = new List<Id>();
        
        for(Invoice__c inv : newMap.values()){
            if(inv.Invoice_Category__c == 'Actual' &&             
               (((inv.Oracle_Invoice__c == null )  && inv.Sync_Invoice_to_Oracle__c == true && oldMap == null)
                                                                                   || (oldMap != null && inv.Oracle_Invoice__c == null && inv.Sync_Invoice_to_Oracle__c == true && oldMap.get(inv.Id).Sync_Invoice_to_Oracle__c ==false))){ //Removed inv.Validated__c == true && from if condition
                                                                                       invoiceIds.add(inv.Id);
                                                                                       invoices.add(inv);
                                                                                   }
        }
        system.debug('invoicesSize>>'+invoices.size());
        system.debug('invoices>>'+invoices);
        system.debug('invoices>>'+!Test.isRunningTest());
        if(!Test.isRunningTest() && !invoices.isEmpty() ) {
           IntegrationService.handleIntegrations('InvoiceSync_2Oracle', invoices);               
        }
        
    }
    
    public static void checkValidGLDateForInvoice(List<Invoice__c> newList){
        System.Debug('Inside checkValidGLDateForInvoice');
        Utility.checkValidGLDateForSObjects('Invoice__c', newList);
    }
    
    public static void createCreditMemoOnCancellation(Map<Id, Invoice__c> newMap, Map<Id, Invoice__c> oldMap){
        Set<Id> cancelledInvoiceIds = new Set<Id>();
        List<Invoice__c> cancelledInvoices = new List<Invoice__c>();
    
        for(Invoice__c inv : newMap.values()){
          if(inv.Invoice_Category__c == 'Actual' && inv.Cancelled__c == true 
               && (oldMap != null && oldMap.get(inv.Id).Cancelled__c == false)) {
                    cancelledInvoiceIds.add(inv.Id);
                    cancelledInvoices.add(inv);
            }
        }

        if(!cancelledInvoiceIds.isEmpty()) {
          UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForInvoices(cancelledInvoices));
            
          List<Invoice__c> updatedCancelledInvoiceList = [SELECT Id, Currency__c, Customer_Unit__c, Due_Amount__c,BalanceToPay__c, Invoice_Item_type__c,
                                  (SELECT Id, Due_Amount_Number__c, VAT__c, Item_Type__c,BalanceToPay__c,
                                            Invoice__c, Transaction_Type__c,
                                            Paid_Amount__c, Adjust_Amount__c, Total_Due_Amount_inclusive_vat__c
                                                                 FROM Invoice_Items__r)
                                                            FROM Invoice__c 
                                                            WHERE Id IN :cancelledInvoiceIds
                                                        ];
                
        List<Invoice_Item__c> itemsToUpdate = new List<Invoice_Item__c>();
        List<CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper> creditMemoWrapperList = new List<CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper>();
        for(Invoice__c inv : updatedCancelledInvoiceList) {
            CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper objWrapper = new CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper();
            Map<Id, Decimal> invoiceItemIdToAmountMap = new Map<Id, Decimal>();
            objWrapper.invoiceRecordId = inv.Id;
            objWrapper.totalAmount = inv.BalanceToPay__c;
            if(inv.Invoice_Items__r == null) {
                continue;
            }
            
            for(Invoice_Item__c item : inv.Invoice_Items__r) {   
                invoiceItemIdToAmountMap.put(item.Id,item.BalanceToPay__c);    
                item.Paid_Amount__c = 0;
                item.Adjust_Amount__c = item.Total_Due_Amount_inclusive_vat__c;
                itemsToUpdate.add(item);
            }
            objWrapper.invoiceItemIdToAmountMap = invoiceItemIdToAmountMap;
            creditMemoWrapperList.add(objWrapper);
                
            }
            if(!creditMemoWrapperList.isEmpty()) {
                CreateCreditMemoFromInvoiceController.createCreditMemoAndItem(creditMemoWrapperList);
            }
             if(!itemsToUpdate.isEmpty()){
                update itemsToUpdate;
             }
                
            List<Debit_Memo__c> memosToUpdate = new List<Debit_Memo__c>();
            for(Debit_Memo__c dm : [SELECT Id, Cancelled__c FROM Debit_Memo__c WHERE Invoice__c IN :cancelledInvoiceIds 
                                    AND Debit_Memo_Category__c = 'Proforma'
                                    AND Cancelled__c = false]) {
                dm.Cancelled__c = true;
                memosToUpdate.add(dm);
            }
            
            if(!memosToUpdate.isEmpty()) {
                update memosToUpdate;
            }
        }
    }
    
    public static void updateInvoiceFields(List<Invoice__c> newList, Map<Id, Invoice__c> oldMap)
    {   
        system.debug('updateInvoiceFields : ');
        
        set<Id> setIds = new set<Id>();
        for(Invoice__c loopInv :newList)
        {   setIds.add(loopInv.Id); }
        
        list<Invoice__c> lstInvoices = [SELECT ID, Payment_term__c,Sales_Booking__r.Project__r.Minimum_Balance__c,Payment_Term__r.Installment__c, Payment_Term__r.Percent__c, Transaction_Type__c, Transaction_Type__r.Oracle_Transaction_Type_Name__c FROM Invoice__c WHERE Id IN :setIds];
        
        map<Id, String> mapPaymentPlan = new map<Id, String>();
        map<Id, Transaction_Type__c> mapTranscationType;
        set<Id> setTranscationTypeIds = new set<Id>();
        map<Id,Invoice__c> mapOfInvIdToInv = new map<Id,Invoice__c>();
        
        map<Id, Transaction_Type__c> mapInvTranscations = new map<Id, Transaction_Type__c>();
        
        for(Invoice__c loopInv :lstInvoices)
        {
            mapOfInvIdToInv.put(loopInv.Id,loopInv);
            mapPaymentPlan.put(loopInv.Id, loopInv.Payment_Term__r.Installment__c +'-'+ String.ValueOf(loopInv.Payment_Term__r.Percent__c));
            
            
            
            //mapTranscationType.put(loopInv.Id, loopInv.Transaction_Type__r.Oracle_Transaction_Type_Name__c);
            if(loopInv.Transaction_Type__c != null) setTranscationTypeIds.add(loopInv.Transaction_Type__c);
        }
        
        if(setTranscationTypeIds.size() > 0) 
            mapTranscationType = new map<Id, Transaction_Type__c>([SELECT Id, Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Id IN :setTranscationTypeIds]);
        
        for(Invoice__c loopInv :newList)
        {
            system.debug('loopInv Payment_term__c : '+loopInv.Payment_term__c);
            system.debug('loopInv Transaction_Type__c : '+loopInv.Transaction_Type__c);
            
            if(mapPaymentPlan.get(loopInv.Id) != 'null-null' && mapPaymentPlan.get(loopInv.Id) != '-') {
                system.debug('mapPaymentPlan.get(loopInv.Id) : '+mapPaymentPlan.get(loopInv.Id));
                String PaymentPlan = mapPaymentPlan.get(loopInv.Id);
                loopInv.Installment_No__c = PaymentPlan?.substring(0, PaymentPlan?.indexOf('-'));
                loopInv.Installment_percent__c = PaymentPlan != null ? Decimal.ValueOf(PaymentPlan?.substring(PaymentPlan?.indexOf('-') +1, PaymentPlan?.length())) : 0;
            }
            
            if(mapTranscationType!=null && mapTranscationType.get(loopInv.Id) != null) {
                loopInv.TransactionType_Name__c = mapTranscationType.get(loopInv.Id).Oracle_Transaction_Type_Name__c;
            }          
            
            Decimal minBalance = null;
            if (mapOfInvIdToInv != null && mapOfInvIdToInv.containsKey(loopInv.Id)) {
                Invoice__c invRef = mapOfInvIdToInv.get(loopInv.Id);
                if (invRef.Sales_Booking__r != null && invRef.Sales_Booking__r.Project__r != null) {
                    minBalance = invRef.Sales_Booking__r.Project__r.Minimum_Balance__c;
                }
            }
            Boolean statusMovedToPaid = loopInv.Invoice_Status__c == 'Paid' && (oldMap == null || 
                                        oldMap.get(loopInv.Id).Invoice_Status__c != 'Paid');
            Boolean balanceWithinMin = loopInv.BalanceToPay__c != null
                                        && minBalance != null
                                        && loopInv.BalanceToPay__c <= minBalance
                                        && (oldMap == null || !oldMap.containsKey(loopInv.Id) || oldMap.get(loopInv.Id).BalanceToPay__c > minBalance);
                                        
            Boolean statusMovedFromPaid = loopInv.Invoice_Status__c != 'Paid' && (oldMap == null || !oldMap.containsKey(loopInv.Id) || oldMap.get(loopInv.Id).Invoice_Status__c == 'Paid');
            
            Boolean balanceCrossedAboveMin = loopInv.BalanceToPay__c != null
                && minBalance != null
                && loopInv.BalanceToPay__c > minBalance
                && (oldMap == null || !oldMap.containsKey(loopInv.Id) || oldMap.get(loopInv.Id).BalanceToPay__c <= minBalance);
            
            if (statusMovedFromPaid || balanceCrossedAboveMin) {
                loopInv.Paid_Date__c = null;
            }
            if (statusMovedToPaid || balanceWithinMin ) {
                loopInv.Next_LPF_Creation_Date__c = null;
            }
        }
    }
    // added by Vikas to populate value  in TransactionType_Name__c  
    public static void transcationTypeNamePopulate(List<Invoice__c> newList) {
        
        Set<Id> transTypeIds = new Set<Id>();
        for (Invoice__c inv : newList) {
            if (inv.Transaction_Type__c != null) {
                transTypeIds.add(inv.Transaction_Type__c);
            }
        }
        
        
        Map<Id, Transaction_Type__c> transTypeMap = new Map<Id, Transaction_Type__c>(
            [SELECT Id, Oracle_Transaction_Type_Name__c, SF_Transaction_Type_Name__c
             FROM Transaction_Type__c 
             WHERE Id IN :transTypeIds]
        );
        
        
        for (Invoice__c inv : newList) {
            if (inv.Transaction_Type__c != null && transTypeMap.containsKey(inv.Transaction_Type__c)) {
                inv.TransactionType_Name__c = transTypeMap.get(inv.Transaction_Type__c).Oracle_Transaction_Type_Name__c;
            }
            
            if (inv.Transaction_Type__c != null && transTypeMap.containsKey(inv.Transaction_Type__c) && transTypeMap.get(inv.Transaction_Type__c).SF_Transaction_Type_Name__c == 'Service Charges') {
                inv.Invoice_Description__c = 'Disbursement – Other charges - SC paid on behalf of client';
            }
        }
    }
    
    public static void transcationTypeNamePopulateUpdate(List<Invoice__c> newList, Map<Id, Invoice__c> oldMap) {
        
        Set<Id> transactionTypeIds = new Set<Id>();
        for (Invoice__c inv : newList) {
            if (inv.Transaction_Type__c != null) {
                transactionTypeIds.add(inv.Transaction_Type__c);
            }
        }
        Map<Id, Transaction_Type__c> typeMap = new Map<Id, Transaction_Type__c>(
            [SELECT Id, Oracle_Transaction_Type_Name__c, SF_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Id IN :transactionTypeIds]
        );
        for (Invoice__c invoice : newList) {
            Invoice__c oldInvoice = oldMap.get(invoice.Id);
            if (invoice.Transaction_Type__c != null) {
                Transaction_Type__c parentType = typeMap.get(invoice.Transaction_Type__c);
                if (parentType != null) {
                    if (oldInvoice.Transaction_Type__c != invoice.Transaction_Type__c) {
                        invoice.TransactionType_Name__c = parentType.Oracle_Transaction_Type_Name__c;
                    }
                    else{
                        invoice.TransactionType_Name__c = parentType.Oracle_Transaction_Type_Name__c;
                    }
                    
                    if (invoice.Transaction_Type__c != oldInvoice.Transaction_Type__c && parentType.SF_Transaction_Type_Name__c == 'Service Charges') {
                        invoice.Invoice_Description__c = 'Disbursement – Other charges - SC paid on behalf of client';
                    }
                }
            }
        }
    }
    
    //SetGLDate method added by Komal S
    public static void setGLDate(List<Invoice__c> newList, Map<Id, Invoice__c> oldMap) {
        for(Invoice__c objInv : newList) {
            if((oldMap == null ||
              (oldMap != null && oldMap.get(objInv.Id).Invoice_Category__c == 'Proforma' && 
               objInv.Invoice_Category__c == 'Actual' &&
               objInv.GL_Date__c == null)) && objInv.Invoice_Category__c != null) {
                   if(objInv.Invoice_Category__c == 'Proforma') {
                        objInv.GL_Date__c = null;
                   }
                   else if(objInv.Invoice_Category__c == 'Actual') {
                            objInv.GL_Date__c = system.today();
                            objInv.Billing_Date__c = system.today();
                   }                 
            }
        }     
   }
      
   //update InvoiceItems from Invoice
   /*public static void updateInvoiceItemsFromInvoice(List<Invoice__c> newList, Map<Id, Invoice__c> oldMap) {
        Set<Id> invoiceIdSet = new Set<Id>();
        List<String> excludeItemTypeList = new List<String>{'Payment plan Invoices','Installment'};
        for(Invoice__c objInv : newList) {
            if(oldMap != null &&
               objInv.Transaction_Type__c != null &&
               objInv.Transaction_Type__c !=  oldMap.get(objInv.Id).Transaction_Type__c) {
                invoiceIdSet.add(objInv.Id);
            }
        }
        if(!invoiceIdSet.isEmpty()) {
            List<Invoice_Item__c> invItemList = [SELECT Id, VAT__c,Invoice__r.Transaction_Type__c
                                                FROM Invoice_Item__c WHERE Invoice__c IN: invoiceIdSet
                                                AND Item_Type__c Not IN:excludeItemTypeList ]; 
            if(invItemList != null && invItemList.size() > 0) {
                List<Invoice_Item__c> invItemsToBeUpdated = getInvoiceItemsWithVAT(invItemList);
                if(!invItemsToBeUpdated.isEmpty()) {
                    update invItemsToBeUpdated;
                }

            }

        }
   }*/

   /*public static List<Invoice_Item__c> getInvoiceItemsWithVAT(List<Invoice_Item__c> invItemList)
    {
        List<Invoice_Item__c> invItemsToBeUpdated = new List<Invoice_Item__c>();
        //Updating Transction Type vat 
        Set<Id> txTypeIds = new Set<Id>();
        map<string, decimal> vatType = new map<string, decimal>{
            'Standard Vat' => 5,
            'N/A'  => 0,
            'Out of Scope'   => 0, 
            'Zero Rated' => 0
        };   
        for (Invoice_Item__c loopInvItem : invItemList) {
            if (loopInvItem.Invoice__r.Transaction_Type__c != null) {
                txTypeIds.add(loopInvItem.Invoice__r.Transaction_Type__c);
            }
        }
        if(!txTypeIds.isEmpty()) {
            // Step 2: Query all relevant parent records
            Map<Id, Transaction_Type__c> maptxTypeById = new Map<Id, Transaction_Type__c>(
                [SELECT Id, VAT_Type__c 
                FROM Transaction_Type__c 
                WHERE Id IN :txTypeIds]
            ); 
            if(maptxTypeById != null && maptxTypeById.keyset() != null && maptxTypeById.keyset().size() > 0) {
                // Step 3: Populate child fields using parent data
                for (Invoice_Item__c loopInvItem : invItemList) {
                    Transaction_Type__c transTypeRec = maptxTypeById.containsKey(loopInvItem.Invoice__r.Transaction_Type__c) ?
                                                    maptxTypeById.get(loopInvItem.Invoice__r.Transaction_Type__c) : null;
                    if (transTypeRec != null) {
                        loopInvItem.VAT__c = vatType.get(transTypeRec.VAT_Type__c);
                        invItemsToBeUpdated.add(loopInvItem);
                    }
                }
            }  
        }

        return invItemsToBeUpdated;
    }*/
    
    
    public static void updateUnitRealizedCollection(List<Invoice__c> invoiceList) {
       List<Id> UnitIdList = new List<Id>();
       for(Invoice__c inv : invoiceList){
            if(inv.Customer_Unit__c != null)
                UnitIdList.add(inv.Customer_Unit__c);
        }

       if(UnitIdList.size() > 0) {
            if(System.isFuture() || System.isBatch()) {
                CustomerUnitUtility.UpdateUnitRealizedCollection(UnitIdList,true);  
            }
            else {
                CustomerUnitUtility.UpdateUnitFinanaceData(UnitIdList,true);
            }
       }
    }    
}