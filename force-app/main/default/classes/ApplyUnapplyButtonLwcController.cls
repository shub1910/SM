public without sharing class ApplyUnapplyButtonLwcController {
   
    @AuraEnabled
    public static DataToReturn getInvoiceItems(Id recordId, Boolean isFirstTimeLoading, Boolean isUnapplyCase, Filter filterObj, String recModeValue){
        System.debug('Check Id ' +filterObj);
        if(recordId == null) return null;
        String cusUnitId;
        String inventoryId;
        String projectName;
        String salesBookingId;
        Date ApplyDate;
        Set<Id> invoiceItemIdWithTransaction = new Set<Id>();
        Set<Id> debitMemoIdWithTransaction = new Set<Id>();
        Map<Id, Decimal> invItemIdTransAmount = new Map<Id, Decimal>();
        Map<Id, Decimal> debitMemoIdTransAmount = new Map<Id, Decimal>();
        List<String> filterConditions = new List<String>();
        List<String> statusToConsider = new List<String>();
        if(isUnapplyCase){
            statusToConsider.add('Paid');
            statusToConsider.add('Partially Paid');
        } else {
            statusToConsider.add('Open');
            statusToConsider.add('Partially Paid');
        }
        Filter filterObjDM = filterObj;
            
        DataToReturn dtr = new DataToReturn();
        dtr.invoiceItemWrapper = new List<InvoiceItemWrapper>();
        //dtr.InvLineTransMap = new Map<Id, List<Transaction__c>>();
        dtr.objectApiName = recordId.getSObjectType().getDescribe().getName();
        
        String invoiceItemQuery = 'SELECT  Id, Name, Status__c, Discount_Number__c, Paid_Amount__c, BalanceToPay__c, VAT_Amount__c,';
        invoiceItemQuery+= 'VAT__c, Due_Amount_Number__c, Description__c, Item_Type__c, ';
        invoiceItemQuery+= 'Invoice__c, Invoice__r.Customer_Unit__r.Account__r.Name,Invoice__r.Customer_Unit__r.Account__c, Invoice__r.Customer_Unit__r.Name, ';
        invoiceItemQuery+= 'Invoice__r.Name, Invoice__r.Invoice_Due_Date__C ';
        invoiceItemQuery+= 'FROM Invoice_Item__c'; 
        
        if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
            
            Receipt__c recpt = [SELECT Customer_Unit__c, Customer_Name__c,Customer_Unit__r.Account__c, Applied_Amount_Number__c, Receipt_Amount_Project_Currency__c,Customer_Unit__r.Project__r.Project_Currency__c,Receipt_Date__c,
                                Receipt_Amount_Number__c, Unapplied_Amount__c, Payment_Reference__c, Customer_Unit__r.Inventory__c,Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.Operating_Unit__c
                                FROM Receipt__c Where Id = :recordId];
            dtr.extraAmountToAdjust = recpt.Unapplied_Amount__c == null ? 0 : recpt.Unapplied_Amount__c;
            dtr.recptCustomerName = recpt.Customer_Name__c;
            dtr.recptCustomerID = recpt.Customer_Unit__r.Account__c;
            dtr.recptUnitUrl = '/'+recpt.Customer_Unit__r.Account__c;
            dtr.projCurrency = recpt.Customer_Unit__r.Project__r.Project_Currency__c;
            dtr.opValue = recpt.Customer_Unit__r.Project__r.Operating_Unit__c;
            inventoryId = recpt.Customer_Unit__r.Inventory__c;
            cusUnitId = recpt.Customer_Unit__c;
            projectName = recpt.Customer_Unit__r.Project__c;
            
            ApplyDate = recpt.Receipt_Date__c;
            if(isFirstTimeLoading){
                filterObj = new Filter();
                filterObj.customerName = recpt.Customer_Name__c;
            }
            
        }else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
            Advance__c advance = [SELECT Customer_Unit__c, Customer_Name__c,Customer_Unit__r.Project__r.Project_Currency__c, Unallocated_Amount__c,Allocated_Amount_Number__c,Advance_Date__c,Customer_Unit__r.Project__r.Operating_Unit__c FROM Advance__c WHERE Id=:recordId];
            dtr.extraAmountToAdjust = advance.Unallocated_Amount__c == null ? 0 : advance.Unallocated_Amount__c;
            dtr.recptCustomerName = advance.Customer_Name__c;
            dtr.projCurrency = advance.Customer_Unit__r.Project__r.Project_Currency__c;
            dtr.opValue = advance.Customer_Unit__r.Project__r.Operating_Unit__c;
            cusUnitId = advance.Customer_Unit__c;
            ApplyDate = advance.Advance_Date__c;
            if(isFirstTimeLoading){
                filterObj.customerName = advance.Customer_Name__c;
            }
            
        }else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
            Credit_Memo__c crMemo = [SELECT Customer_Unit__c, Customer_Name__c,Customer_Unit__r.Project__r.Project_Currency__c, Unapplied_Amount__c,Applied_Amount_Number__c, Customer_Unit__r.Inventory__c,Credit_Memo_Date__c,Customer_Unit__r.Project__r.Operating_Unit__c,Sales_Booking__c FROM Credit_Memo__c WHERE Id=:recordId];
            dtr.extraAmountToAdjust = crMemo.Unapplied_Amount__c == null ? 0 : crMemo.Unapplied_Amount__c;
            dtr.recptCustomerName = crMemo.Customer_Name__c;
            cusUnitId = crMemo.Customer_Unit__c;
            dtr.projCurrency = crMemo.Customer_Unit__r.Project__r.Project_Currency__c;
            dtr.opValue = crMemo.Customer_Unit__r.Project__r.Operating_Unit__c;
            inventoryId = crMemo.Customer_Unit__r.Inventory__c;
            salesBookingId = crMemo.Sales_Booking__c;
            ApplyDate = crMemo.Credit_Memo_Date__c;
            if(isFirstTimeLoading){
                filterObj.customerName = crMemo.Customer_Name__c;
            }
        }
        filterObjDM.customerName = filterObj.customerName;
        if(cusUnitId != null && recordId.getSObjectType().getDescribe().getName() != 'Credit_Memo__c' && String.isBlank(recModeValue) && isUnapplyCase == false){
            filterConditions.add(' Invoice__r.Customer_Unit__c  =: cusUnitId');
        }else if(inventoryId != null && ((recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c') || 
                (recordId.getSObjectType().getDescribe().getName() == 'Receipt__c' && String.isNotBlank(recModeValue) && recModeValue == 'Resale'))){
            filterConditions.add(' Invoice__r.Customer_Unit__r.Inventory__c  =: inventoryId');
        }
        if(salesBookingId != null && recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c' && String.isBlank(recModeValue) && isUnapplyCase == false){
            filterConditions.add(' Invoice__r.Sales_Booking__c  =: salesBookingId');
        }

        if(isUnapplyCase){
            String transactionQuery = 'Select Id, name, Amount_Number__c, Invoice_Item__c, Debit_Memo__c, Applied_Transaction__c from Transaction__c where  (Invoice_Item__c != null OR Debit_Memo__c != null)';
            System.debug('check rec Id '+recordId.getSObjectType().getDescribe().getName());
            
            if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                transactionQuery += ' and Receipt__c =: recordId';
            } 
            else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                transactionQuery += ' and Advance__c =: recordId';
            }
            else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                transactionQuery += ' and Credit_Memo__c =: recordId';
            }
            System.debug('Check transaction qry '+transactionQuery);
            for(Transaction__c transactions :Database.query(transactionQuery)){
                Decimal transAmount = 0.0;
                if(invItemIdTransAmount.containsKey(transactions.Invoice_Item__c)){
                    transAmount = invItemIdTransAmount.get(transactions.Invoice_Item__c) + transactions.Amount_Number__c;
                    invItemIdTransAmount.put(transactions.Invoice_Item__c,transAmount);
                }else{
                    transAmount = transactions.Amount_Number__c;
                    invItemIdTransAmount.put(transactions.Invoice_Item__c,transAmount);
                }
                invoiceItemIdWithTransaction.add(transactions.Invoice_Item__c);

                Decimal transAmountDM = 0.0;
                if(debitMemoIdTransAmount.containsKey(transactions.Debit_Memo__c)){
                    transAmountDM = debitMemoIdTransAmount.get(transactions.Debit_Memo__c) + transactions.Amount_Number__c;
                    debitMemoIdTransAmount.put(transactions.Debit_Memo__c, transAmountDM);
                }else{
                    transAmountDM = transactions.Amount_Number__c;
                    debitMemoIdTransAmount.put(transactions.Debit_Memo__c, transAmountDM);
                }
                debitMemoIdWithTransaction.add(transactions.Debit_Memo__c);
            }
            System.debug('TransAmountMap: '+invItemIdTransAmount);
            System.debug('debitMemoIdTransAmount: '+debitMemoIdTransAmount);
            filterConditions.add(' Id in : invoiceItemIdWithTransaction  AND Paid_Amount__c > 0');
        }else{
            // filterConditions.add(' Invoice__r.Invoice_Status__c in : statusToConsider AND Invoice__r.Synched__c = true AND BalanceToPay__c > 0 ');
            filterConditions.add(' Invoice__r.Invoice_Status__c in : statusToConsider AND BalanceToPay__c > 0 ');
        }

        if(String.isNotBlank(recModeValue) && recModeValue == 'Resale' && recordId.getSObjectType().getDescribe().getName() == 'Receipt__c' && String.isNotBlank(dtr.recptCustomerName)){
            system.debug('cusUnitId >>'+ cusUnitId );
            filterConditions.add(' (NOT (Invoice__r.Customer_Unit__c =:cusUnitId))');
        
        }

        if(String.isNotBlank(recModeValue) && recModeValue == 'Fund Transfer' && recordId.getSObjectType().getDescribe().getName() == 'Receipt__c' && String.isNotBlank(dtr.recptCustomerName)){
           // String customerName =  '%'+dtr.recptCustomerName.trim()+'%';
            String recptCustomerID =  dtr.recptCustomerID;
            system.debug('recptCustomerID >>'+ recptCustomerID );
            system.debug('cusUnitId >>'+ cusUnitId );
            
            //filterConditions.add('Invoice__r.Customer_Unit__r.Account__r.Name LIKE: customerName and Invoice__r.Customer_Unit__r.Project__c =:projectName');
         //   filterConditions.add('Invoice__r.Customer_Unit__r.Account__c =: recptCustomerID and Invoice__r.Customer_Unit__r.Project__c =:projectName and (NOT (Invoice__r.Customer_Unit__c =:cusUnitId))');
             filterConditions.add('Invoice__r.Customer_Unit__r.Account__c =: recptCustomerID and (NOT (Invoice__r.Customer_Unit__c =:cusUnitId))');
          
        }
        System.debug('filterConditions>>'+filterConditions);
        
        /*
        if(filterObj.customerName != null && (recordId.getSObjectType().getDescribe().getName() != 'Credit_Memo__c') && String.isBlank(recModeValue) && isUnapplyCase == false){
            String customerName =  '%'+filterObj.customerName.trim()+'%';
            filterConditions.add(' Invoice__r.Customer_Unit__r.Account__r.Name LIKE: customerName ');
        }*/
        if(filterObj.billingFrom != null){
            DateTime billingFrom = DateTime.newInstanceGmt(Date.valueOf(filterObj.billingFrom), Time.newInstance(00, 00, 00, 0));
            filterConditions.add(' Invoice__r.CreatedDate >= : billingFrom ');
        }
        if(filterObj.billingTo != null){
            DateTime billingTo = DateTime.newInstanceGmt(Date.valueOf(filterObj.billingTo), Time.newInstance(23, 59, 59, 0));
            filterConditions.add(' Invoice__r.CreatedDate <= : billingTo ');
        }
        if(filterObj.dueDateFrom != null){
            DateTime dueDateFrom =  DateTime.newInstanceGmt(Date.valueOf(filterObj.dueDateFrom), Time.newInstance(00, 00, 00, 0));
            filterConditions.add(' Invoice__r.Invoice_Due_Date__C >= : dueDateFrom ');
        }
        if(filterObj.dueDateTo != null){
            DateTime dueDateTo =  DateTime.newInstanceGmt(Date.valueOf(filterObj.dueDateTo), Time.newInstance(23,59, 59, 0));
            filterConditions.add(' Invoice__r.Invoice_Due_Date__C <= : dueDateTo ');
        }
        if(filterObj.billingAmountFrom != null){
            Decimal amountFrom = filterObj.billingAmountFrom;
            filterConditions.add(' BalanceToPay__c >= :amountFrom ');
        }
        if(filterObj.billingAmountTo != null){
            Decimal amountTo = filterObj.billingAmountTo;
            filterConditions.add(' BalanceToPay__c <=: amountTo ');
        }
        if(filterObj.billingNumber != null){
            String billNo = '%'+filterObj.billingNumber.trim()+'%';
            filterConditions.add(' Invoice__r.Name LIKE:billNo ');
        }
        
        System.debug('2 filterConditions>> '+filterConditions);

        if(filterConditions.size() > 0){
            invoiceItemQuery+= ' Where ' + String.join(filterConditions, ' AND ');
        }
        
        system.debug('projectName >>'+ projectName ); 
        system.debug('statusToConsider >>'+statusToConsider ); 
        System.debug('invoiceItemQuery >>  '+invoiceItemQuery);

        for(Invoice_Item__c invItem : Database.query(invoiceItemQuery)){
            InvoiceItemWrapper obj = new InvoiceItemWrapper(invItem);
            obj.dueDate = ApplyDate != null ? ApplyDate : System.today();
            obj.glDate = System.today();
            if(isUnapplyCase){
                if(invItemIdTransAmount.containsKey(invItem.Id)){
                    obj.adjustAmount = invItemIdTransAmount.get(invItem.Id);
                }
                if(obj.adjustAmount > 0){
                    dtr.invoiceItemWrapper.add(obj);
                }
            }else{
                dtr.invoiceItemWrapper.add(obj);
            }
        }
        dtr.applyDate = ApplyDate != null ? ApplyDate : System.today();

        dtr.debitMemoWrapper = getDebitMemos(recordId, isFirstTimeLoading, isUnapplyCase, cusUnitId, filterObjDM, recModeValue, debitMemoIdWithTransaction, debitMemoIdTransAmount);

        system.debug('dtr >>'+dtr);
        return dtr;
    }
    
    public static List<DebitMemoWrapper> getDebitMemos(Id recordId, Boolean isFirstTimeLoading, Boolean isUnapplyCase,  String cusUnitId, Filter filterObj, String recModeValue, Set<Id> debitMemoIdWithTransaction, Map<Id, Decimal> debitMemoIdTransAmount){
        List<String> filterConditionsDM = new List<String>();
        List<String> statusToConsiderDM = new List<String>();
        if(isUnapplyCase){
            statusToConsiderDM.add('Applied');
            statusToConsiderDM.add('Partially Applied');
        } else {
            statusToConsiderDM.add('Open');
            statusToConsiderDM.add('Partially Applied');
        }
        String cusUnitIdDM = cusUnitId;
        List<DebitMemoWrapper> debitMemoWrappers = new List<DebitMemoWrapper>();

        if(recordId == null) {
            return null;
        }else if(recordId.getSObjectType().getDescribe().getName() != 'Receipt__c' && recordId.getSObjectType().getDescribe().getName() != 'Credit_Memo__c'){
            return null;
        }
        String debitMemoQuery = 'SELECT  Id, Name, Status__c, Applied_Amount_Number__c, Debit_Amount_Number__c,Transaction_Type__c, Unapplied_Amount__c, '; //Discount_Number__c, Paid_Amount__c, BalanceToPay__c, VAT_Amount__c,';
        debitMemoQuery+= 'VAT__c, Memo_Description__c, Debit_Memo_Type__c, GL_Date__c, Debit_Memo_Date__c,';  //Due_Amount_Number__c, Description__c, Item_Type__c, ';
        debitMemoQuery+= 'Customer_Unit__r.Account__r.Name, Customer_Unit__r.Account__c, Customer_Unit__r.Name ';
        debitMemoQuery+= 'FROM Debit_Memo__c'; 
        
        String fundTransferDMType = 'Fund Transfer';
        filterConditionsDM.add(' Status__c IN : statusToConsiderDM');
       // filterConditionsDM.add(' Debit_Memo_Type__c != : fundTransferDMType');
        filterConditionsDM.add(' Customer_Unit__c  =: cusUnitIdDM');
       
       /* if(filterObj.customerName != null){
            String customerName =  '%'+filterObj.customerName.trim()+'%';
            filterConditionsDM.add(' Customer_Name__c LIKE: customerName ');
        }*/

        System.debug('RN filterConditionsDM DM>> '+filterConditionsDM);
        if(filterConditionsDM.size() > 0){
            debitMemoQuery+= ' WHERE ' + String.join(filterConditionsDM, ' AND ');
            debitMemoQuery+= isUnapplyCase ? ' AND Id IN: debitMemoIdWithTransaction AND Applied_Amount_Number__c > 0 ' : '';
        }else{
            debitMemoQuery+= isUnapplyCase ? ' WHERE Id IN: debitMemoIdWithTransaction AND Applied_Amount_Number__c > 0 ' : '';
        }
        System.debug('debitMemoQuery >>  '+debitMemoQuery);

        for(Debit_Memo__c debitMemo : Database.query(debitMemoQuery)){
            DebitMemoWrapper obj = new DebitMemoWrapper(debitMemo);
            obj.dueDate = debitMemo.Debit_Memo_Date__c != null ? debitMemo.Debit_Memo_Date__c : System.today();
            obj.glDate = System.today();
            if(isUnapplyCase){
                if(debitMemoIdTransAmount.containsKey(debitMemo.Id)){
                    obj.adjustAmount = debitMemoIdTransAmount.get(debitMemo.Id);
                }
                if(obj.adjustAmount > 0){
                    debitMemoWrappers.add(obj);
                }
            }else{
                debitMemoWrappers.add(obj);
            }
            //debitMemoWrappers.add(obj);
        }
        return debitMemoWrappers;
    }


    @AuraEnabled
    public static  void createTransactionRecord(List<TransactionWrapper> transactionRecordWrapper,Id recordId, Boolean isUnApplyCase){
        System.debug('About to create transactions');
        String rId;
        List<Transaction__c> transactionToInsert = new List<Transaction__c>();
        List<Transaction__c> appliedTransactionListToUpdate = new List<Transaction__c>();
        //List<Transaction__c> positiveTransList = new List<Transaction__c>();
        List<Invoice_Item__c> invoiceItemToUpdate = new List<Invoice_Item__c>();
        Map<String,Decimal> invoiceItemIdMap = new Map<String,Decimal>();
        Map<Id, Transaction__c> transUnapplyMap = new Map<Id,Transaction__c>();
        Decimal totalAmountApplied = 0;
        Map<Id,Invoice_Item__c> invItemIdMap = new Map<Id,Invoice_Item__c>();
        Map<Id, Transaction__c> invoiceItemIdToTransaction = new Map<Id, Transaction__c>();
        
        //Invoice Item to Update
        for(TransactionWrapper transactions : transactionRecordWrapper){
            invoiceItemIdMap.put(transactions.invoiceItemId,transactions.amountApplied);
            totalAmountApplied += transactions.amountApplied;
            System.debug('Check Amount > '+ transactions.amountApplied);
        }
        if(invoiceItemIdMap.keySet().size() > 0){
            invItemIdMap = new Map<Id,Invoice_Item__c>([SELECT Id,Invoice__r.Customer_Unit__r.Project__r.Country__c FROM Invoice_Item__c WHERE Id IN:invoiceItemIdMap.keySet()]);
            //query all positive trans related to this unapplication and mark unapplied checkbox
            if(isUnApplyCase){
                Set<String> invItemIdSet = invoiceItemIdMap.keySet();
                System.debug('inv Item Ids'+invItemIdSet);
                String transactionQuery = 'Select Id, name, Amount_Number__c,Invoice_Item__c, Applied_Transaction__c from Transaction__c where  Invoice_Item__c != null and Invoice_Item__c in: invItemIdSet and Amount_Number__c > 0 AND isUnapplied__c = false';
                System.debug('check rec Id '+recordId.getSObjectType().getDescribe().getName());
                
                if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                    transactionQuery += ' and Receipt__c =: recordId';
                } 
                else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                    transactionQuery += ' and Advance__c =: recordId';
                }
                else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                    transactionQuery += ' and Credit_Memo__c =: recordId';
                }
                System.debug('Check transaction qry '+transactionQuery);
                list<Id> unapplyIdSet = new list<Id>();
                for(Transaction__c transactions :Database.query(transactionQuery)){
                    unapplyIdSet.add(transactions.Id);
                }
                List<Transaction__c>unapplyList =  UnapplyTransactions.getPositiveTransactionsFromTransactionIds(unapplyIdSet);
                UnapplyTransactions.unapplyTransactions(unapplyList);//Added By vikas
               /* for(Transaction__c transactions :Database.query(transactionQuery)){
                    transactions.isUnapplied__c = true;
                    appliedTransactionListToUpdate.add(transactions);
                    invoiceItemIdToTransaction.put(transactions.Invoice_Item__c, transactions);
                }*/
            }
        }
        if(!isUnApplyCase){
            System.debug('Total amount applied '+ totalAmountApplied);
            Map<String, Decimal> paymentTermIdToPaidAmount = new Map<String, Decimal>();
            List<Payment_Line_Item__c> paymentTermsToUpdate = new List<Payment_Line_Item__c>();
            for(Invoice_Item__c invItem : [SELECT Id,Paid_Amount__c ,Item_Type__c, Invoice__r.Payment_Term__c
                                           FROM Invoice_Item__c 
                                           WHERE Id IN:invoiceItemIdMap.keySet()]){
                                               
                                               Invoice_Item__c item = new Invoice_Item__c();
                                               item.Id = invItem.Id;
                                               if(isUnApplyCase){
                                                   item.Paid_Amount__c = invItem.Paid_Amount__c - invoiceItemIdMap.get(invItem.Id);
                                               }else{
                                                   item.Paid_Amount__c = invItem.Paid_Amount__c != null ? invItem.Paid_Amount__c+invoiceItemIdMap.get(invItem.Id) : invoiceItemIdMap.get(invItem.Id);
                                                   
                                               }
                                               invoiceItemToUpdate.add(item);
                                               if(invItem.Invoice__r.Payment_Term__c != null){ //invItem.Item_Type__c == 'Installment' &&
                                                   Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c();
                                                   paymentTerm.Id = invItem.Invoice__r.Payment_Term__c;
                                                   paymentTerm.Paid_Amount_Number__c = item.Paid_Amount__c;
                                                   paymentTermsToUpdate.add(paymentTerm);
                                               }
                                           }
            if(!invoiceItemToUpdate.isEmpty()){
                update invoiceItemToUpdate;
            }
            if(!paymentTermsToUpdate.isEmpty()){
                System.debug('RN paymentTermsToUpdate '+ paymentTermsToUpdate);
                update paymentTermsToUpdate;
            }
            
            
            //Update Receipt Amount
            if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                Receipt__c recp = [SELECT Applied_Amount_Number__c FROM Receipt__c WHERE Id =:recordId];
                if(isUnApplyCase){
                    recp.Applied_Amount_Number__c -= totalAmountApplied;
                }else{
                    recp.Applied_Amount_Number__c = recp.Applied_Amount_Number__c != null ? recp.Applied_Amount_Number__c+totalAmountApplied :totalAmountApplied;
                    
                }
                update recp;
                rId = recp.Id;
            }else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                Advance__c advance = [SELECT Allocated_Amount_Number__c FROM Advance__c WHERE Id =:recordId];
                if(isUnApplyCase){
                    advance.Allocated_Amount_Number__c -= totalAmountApplied;
                }else{
                    advance.Allocated_Amount_Number__c = advance.Allocated_Amount_Number__c != null ? advance.Allocated_Amount_Number__c+totalAmountApplied :totalAmountApplied;
                }
                update advance;
                rId = advance.Id;
            }else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                Credit_Memo__c creditMemo = [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id =:recordId];
                if(isUnApplyCase){
                    creditMemo.Applied_Amount_Number__c -= totalAmountApplied;
                }else{
                    creditMemo.Applied_Amount_Number__c = creditMemo.Applied_Amount_Number__c != null ? creditMemo.Applied_Amount_Number__c+totalAmountApplied :totalAmountApplied;
                }
                update creditMemo;
                rId = creditMemo.Id;
            }
            
            //Create Transaction record
            for(TransactionWrapper transactions : transactionRecordWrapper){
                Transaction__c tr = new Transaction__c();
                
                if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                    tr.Receipt__c = recordId;
                }else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                    tr.Advance__c = recordId;
                }else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                    tr.Credit_Memo__c = recordId;
                } 
                
                tr.Invoice_Item__c = transactions.invoiceItemId;
                System.debug('cool ');
                // decimal amount = (invItemIdMap.containsKey(transactions.invoiceItemId) && invItemIdMap.get(transactions.invoiceItemId).Invoice__r.Customer_Unit__r.Project__r.Country__c.contains('Oman')) ? transactions.amountApplied.setScale(3, RoundingMode.HALF_UP) : transactions.amountApplied.setScale(2, RoundingMode.HALF_UP);
                decimal amount = transactions.amountApplied.setScale(2, RoundingMode.HALF_UP);
                System.debug('cool 2');
                tr.Amount_Number__c =  isUnApplyCase ? (-1)*amount : amount;
                if(isUnApplyCase){
                    tr.Synch_UnApply_Transaction_to_Oracle__c = true;
                }
                tr.Trnasaction_Date__c = (transactions.dueDate != null) ? transactions.dueDate : null;
                tr.GL_Date__c = (transactions.glDate != null) ? transactions.glDate : null;
                if(invoiceItemIdToTransaction.containsKey(transactions.invoiceItemId)){
                    Transaction__c appliedTransactionRec = invoiceItemIdToTransaction.get(transactions.invoiceItemId);
                    if(appliedTransactionRec.Amount_Number__c == amount){
                        tr.Applied_Transaction__c = invoiceItemIdToTransaction.get(transactions.invoiceItemId).Id;
                    }
                    
                }
                transactionToInsert.add(tr);
            }
            
            if(!transactionToInsert.isEmpty()){
                insert transactionToInsert;
            }
            
            // Mark Positive trans as unapplied
            if(appliedTransactionListToUpdate.size() > 0){
                update appliedTransactionListToUpdate;
            }
        }
    }

    @AuraEnabled
    public static  void createTransactionRecordDebitMemo(List<TransactionWrapperDebitMemo> transactionRecordWrapper, Id recordId, Boolean isUnApplyCase){
        List<Transaction__c> transactionToInsert = new List<Transaction__c>();
        List<Debit_Memo__c> debitMemoToUpdate = new List<Debit_Memo__c>();
        Map<String, Decimal> debitMemoIdToAmountMap = new Map<String, Decimal>();
        Decimal totalAmountApplied = 0;
        List<Transaction__c> appliedTransactionListToUpdate = new List<Transaction__c>();
        Map<Id, Transaction__c> debitMemoIdToTransaction = new Map<Id, Transaction__c>();
        
        //Debit Memo to Update
        for(TransactionWrapperDebitMemo transactions : transactionRecordWrapper){
            debitMemoIdToAmountMap.put(transactions.memoId, transactions.amountApplied);
            totalAmountApplied += transactions.amountApplied;
        }

        if(debitMemoIdToAmountMap.keySet().size() > 0){
            if(isUnApplyCase){
                Set<String> dmIdSet = debitMemoIdToAmountMap.keySet();
                System.debug('inv dmIdSet'+dmIdSet);
                String transactionQuery = 'SELECT Id, name, Amount_Number__c, Invoice_Item__c, Debit_Memo__c, Applied_Transaction__c FROM Transaction__c WHERE  Debit_Memo__c != null AND Debit_Memo__c IN: dmIdSet  AND Amount_Number__c > 0 AND isUnapplied__c = false';
                System.debug('check rec Id '+recordId.getSObjectType().getDescribe().getName());
                
                if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                    transactionQuery += ' and Receipt__c =: recordId';
                }else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                    transactionQuery += ' and Credit_Memo__c =: recordId';
                }else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                    transactionQuery += ' and Advance__c =: recordId';
                }
                list<Id> unapplyIdSet = new list<Id>();
                for(Transaction__c transactions :Database.query(transactionQuery)){
                    unapplyIdSet.add(transactions.Id);
                }

                List<Transaction__c>unapplyList =  UnapplyTransactions.getPositiveTransactionsFromTransactionIds(unapplyIdSet);
                UnapplyTransactions.unapplyTransactions(unapplyList);//Added By vikas

              /* System.debug('Check transaction qry '+transactionQuery);
                for(Transaction__c transactions :Database.query(transactionQuery)){
                    transactions.isUnapplied__c = true;
                    appliedTransactionListToUpdate.add(transactions);
                    debitMemoIdToTransaction.put(transactions.Debit_Memo__c, transactions);
                }*/
            }
        }
        Boolean isFundTransfer = false;
        if(!isUnApplyCase){
            // NEW LOGIC: Map to hold Debit Memo Id to Debit Memo Type
            Map<Id, String> dmIdToTypeMap = new Map<Id, String>(); 

            // MODIFIED QUERY: Added Debit_Memo_Type__c to the SELECT clause
            for(Debit_Memo__c debitMemo : [SELECT Id, Applied_Amount_Number__c, Debit_Memo_Type__c
                                           FROM Debit_Memo__c 
                                           WHERE Id IN:debitMemoIdToAmountMap.keySet()]){
                                               
                Debit_Memo__c item = new Debit_Memo__c();
                item.Id = debitMemo.Id;

                // Populate Map with Type
                if(debitMemo.Debit_Memo_Type__c != null){
                    dmIdToTypeMap.put(debitMemo.Id, debitMemo.Debit_Memo_Type__c); 
                }

                if(isUnApplyCase){
                    item.Applied_Amount_Number__c = debitMemo.Applied_Amount_Number__c - debitMemoIdToAmountMap.get(debitMemo.Id);
                }else{
                    item.Applied_Amount_Number__c = debitMemo.Applied_Amount_Number__c != null ? debitMemo.Applied_Amount_Number__c+debitMemoIdToAmountMap.get(debitMemo.Id) : debitMemoIdToAmountMap.get(debitMemo.Id);
                    
                }
                if(debitMemo.Debit_Memo_Type__c == 'Fund Transfer') {
                    isFundTransfer = true;
                }
                debitMemoToUpdate.add(item);
            }
            if(!debitMemoToUpdate.isEmpty()){
                update debitMemoToUpdate;
            }
            
            
            //Update  Amount
            if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                Receipt__c recp = [SELECT Applied_Amount_Number__c, Fund_Transfer_Amount__c FROM Receipt__c WHERE Id =:recordId];
                if(isUnApplyCase){
                    recp.Applied_Amount_Number__c -= totalAmountApplied;
                }else{
                    if(!isFundTransfer) {
                        recp.Applied_Amount_Number__c = recp.Applied_Amount_Number__c != null ? recp.Applied_Amount_Number__c+totalAmountApplied :totalAmountApplied;
                    } else {
                        recp.Fund_Transfer_Amount__c = recp.Fund_Transfer_Amount__c != null ? recp.Fund_Transfer_Amount__c + totalAmountApplied : totalAmountApplied;
                    }
                    
                }
                update recp;
            }
            else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                Advance__c advance = [SELECT Allocated_Amount_Number__c FROM Advance__c WHERE Id =:recordId];
                if(isUnApplyCase){
                    advance.Allocated_Amount_Number__c -= totalAmountApplied;
                }else{
                    advance.Allocated_Amount_Number__c = advance.Allocated_Amount_Number__c != null ? advance.Allocated_Amount_Number__c+totalAmountApplied :totalAmountApplied;
                    
                }
                update advance;
            }
            else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                Credit_Memo__c creditMemo = [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id =:recordId];
                if(isUnApplyCase){
                    creditMemo.Applied_Amount_Number__c -= totalAmountApplied;
                }else{
                    creditMemo.Applied_Amount_Number__c = creditMemo.Applied_Amount_Number__c != null ? creditMemo.Applied_Amount_Number__c+totalAmountApplied :totalAmountApplied;
                    
                }
                update creditMemo;
            }
            
            //Create Transaction record
            for(TransactionWrapperDebitMemo transactions : transactionRecordWrapper){
                Transaction__c transactionRec = new Transaction__c();
                if(recordId.getSObjectType().getDescribe().getName() == 'Receipt__c'){
                    transactionRec.Receipt__c = recordId;
                } 
                else if(recordId.getSObjectType().getDescribe().getName() == 'Advance__c'){
                    transactionRec.Advance__c = recordId;
                }
                else if(recordId.getSObjectType().getDescribe().getName() == 'Credit_Memo__c'){
                    transactionRec.Credit_Memo__c = recordId;
                }
                transactionRec.Debit_Memo__c = transactions.memoId;

                // NEW LOGIC: Set Type__c on Transaction based on Debit Memo Type
                if(dmIdToTypeMap.containsKey(transactions.memoId)){
                    String dmType = dmIdToTypeMap.get(transactions.memoId);
                    
                    if(String.isNotBlank(dmType)){
                        if(dmType.equalsIgnoreCase('Fund Transfer')){
                            transactionRec.Type__c = 'Fund transfer';
                        }
                        else if(dmType.equalsIgnoreCase('Customer refund')){
                            transactionRec.Type__c = 'Refund';
                        }
                        /*else if(dmType.containsIgnoreCase('Penalty')){
                            transactionRec.Type__c = 'Penalty';
                        }*/
                    }
                }

                decimal amount = transactions.amountApplied.setScale(2, RoundingMode.HALF_UP);
                transactionRec.Amount_Number__c =  isUnApplyCase ? (-1)*amount : amount;
                if(isUnApplyCase){
                    transactionRec.Synch_UnApply_Transaction_to_Oracle__c = true;
                }
                transactionRec.Trnasaction_Date__c = (transactions.dueDate != null) ? transactions.dueDate : null;
                transactionRec.GL_Date__c = (transactions.glDate != null) ? transactions.glDate : null;
                if(debitMemoIdToTransaction.containsKey(transactions.memoId)){
                    Transaction__c appliedTransactionRec = debitMemoIdToTransaction.get(transactions.memoId);
                    if(appliedTransactionRec.Amount_Number__c == amount){
                        transactionRec.Applied_Transaction__c = debitMemoIdToTransaction.get(transactions.memoId).Id;
                    }
                    
                }
                transactionToInsert.add(transactionRec);
            }
            
            if(!transactionToInsert.isEmpty()){
                insert transactionToInsert;
            }
            
            // Mark Positive trans as unapplied
            if(appliedTransactionListToUpdate.size() > 0){
                update appliedTransactionListToUpdate;
            }
            
        }
    }
    public class InvoiceItemWrapper{
        @AuraEnabled public Id invItemId;
        @AuraEnabled public String applicationRemark;
        @AuraEnabled public String itemType;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Date dueDate;
        @AuraEnabled public Date glDate;
      
        @AuraEnabled public String customerName;
        @AuraEnabled public String customerUnitName;
        @AuraEnabled public String invoiceName;
        @AuraEnabled public String invoiceItemName;
        @AuraEnabled public Decimal paidAmount;
        @AuraEnabled public Decimal finalAmountToPay;
        @AuraEnabled public Decimal remainingAmount;
        @AuraEnabled public Boolean disableAmount;
        @AuraEnabled public Decimal adjustAmount;
        @AuraEnabled public Boolean isSelected;
        
        public InvoiceItemWrapper(Invoice_Item__c invItem){
            this.invItemId = invItem.Id;
            this.customerName = invItem.Invoice__r.Customer_Unit__r.Account__r.Name;
            this.customerUnitName = invItem.Invoice__r.Customer_Unit__r.Name;
            this.invoiceName = invItem.Invoice__r.Name;
            this.invoiceItemName = invItem.Name;
            this.itemType = invItem.Item_Type__c;
            this.paidAmount = invItem.Paid_Amount__c;
            this.dueDate = invItem.Invoice__r.Invoice_Due_Date__C;
            this.glDate = invItem.Invoice__r.Invoice_Due_Date__C;
            this.applicationRemark = invItem.Description__c;
            this.remainingAmount = invItem.BalanceToPay__c;
            this.adjustAmount = null;
            this.disableAmount = true;
            this.isSelected = false;
        }
    }

    public class DebitMemoWrapper{
        @AuraEnabled public Id debitMemoId;
        @AuraEnabled public String applicationRemark;
        //@AuraEnabled public String debitMemoType;
        @AuraEnabled public String transactionType;
       // @AuraEnabled public Date startDate;
       // @AuraEnabled public Date endDate;
        @AuraEnabled public Date dueDate;
        @AuraEnabled public Date glDate;
      
        @AuraEnabled public String customerName;
        @AuraEnabled public String customerUnitName;
        @AuraEnabled public String debitMemoName;
        @AuraEnabled public Decimal appliedAmountNumber;
        @AuraEnabled public Decimal debitAmountNumber;
        @AuraEnabled public Decimal remainingAmount;
        @AuraEnabled public Boolean disableAmount;
        @AuraEnabled public Decimal adjustAmount;
        @AuraEnabled public Boolean isSelected;
        
        public DebitMemoWrapper(Debit_Memo__c debitMemo){
            this.debitMemoId = debitMemo.Id;
            this.customerName = debitMemo.Customer_Unit__r.Account__r.Name;
            this.customerUnitName = debitMemo.Customer_Unit__r.Name;
            this.debitMemoName = debitMemo.Name;
            //this.debitMemoType = debitMemo.Debit_Memo_Type__c;
            this.transactionType = debitMemo.Transaction_Type__c;
            this.appliedAmountNumber = debitMemo.Applied_Amount_Number__c;
            this.debitAmountNumber = debitMemo.Debit_Amount_Number__c;
            this.dueDate = debitMemo.Debit_Memo_Date__c;
            this.glDate = debitMemo.GL_Date__c;
            this.applicationRemark = debitMemo.Memo_Description__c;
            this.remainingAmount = debitMemo.Unapplied_Amount__c;
            this.adjustAmount = null;
            this.disableAmount = true;
            this.isSelected = false;
        }
    }
    
    public class DataToReturn{
        @AuraEnabled public List<InvoiceItemWrapper> invoiceItemWrapper;
        @AuraEnabled public List<DebitMemoWrapper> debitMemoWrapper;
        @AuraEnabled public Decimal extraAmountToAdjust;
        @AuraEnabled public String recptCustomerName;
        @AuraEnabled public String recptCustomerID;
        @AuraEnabled public String recptUnitUrl;
        @AuraEnabled public String objectApiName;  
        @AuraEnabled public String invoiceRef;
        @AuraEnabled public String projCurrency;
        @AuraEnabled public Date applyDate;
        @AuraEnabled public String opValue;
    }
    
    public class Filter{
        @AuraEnabled public String customerName{get;set;}
        @AuraEnabled public String billingNumber{get;set;}
        @AuraEnabled public Date billingFrom{get;set;}
        @AuraEnabled public Date billingTo{get;set;}
        @AuraEnabled public Date dueDateFrom{get;set;}
        @AuraEnabled public Date dueDateTo{get;set;}
        @AuraEnabled public Decimal billingAmountFrom{get;set;}
        @AuraEnabled public Decimal billingAmountTo{get;set;}
        @AuraEnabled public String invoiceRef;
    }
    
     public class TransactionWrapper{
        @AuraEnabled public String invoiceItemId{get;set;}
        @AuraEnabled public Decimal amountApplied{get;set;}
        @AuraEnabled public Date dueDate{get;set;}
        @AuraEnabled public Date glDate{get;set;}
    }

    public class TransactionWrapperDebitMemo{
        @AuraEnabled public String memoId{get;set;}
        @AuraEnabled public Decimal amountApplied{get;set;}
        @AuraEnabled public Date dueDate{get;set;}
        @AuraEnabled public Date glDate{get;set;}
        @AuraEnabled public String appliedTransactionId{get;set;}
    }
}