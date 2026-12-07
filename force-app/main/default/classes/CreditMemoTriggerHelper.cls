public with sharing class CreditMemoTriggerHelper {
    
    
    public static void updateSalesBooking(List<Credit_Memo__c> cms) {
        List<String> cuIds = new List<String> ();
        
        for(Credit_Memo__c cm : cms) {
            if(cm.Customer_Unit__c != null && cm.Sales_Booking__c == null)
                cuIds.add(cm.Customer_Unit__c);
        }
        
        if(!cuIds.isEmpty()) {
            Map<Id, Customer_Unit__c> cusMap = new Map<Id, Customer_Unit__c>
                ([SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Id = :cuIds]);
            
            for(Credit_Memo__c cm : cms) {
                if(cm.Customer_Unit__c != null && cm.Sales_Booking__c == null)
                    cm.Sales_Booking__c = cusMap.get(cm.Customer_Unit__c).Sales_Booking__c;
            }
        }
     
    }
    
    public static void syncToOracle(Map<Id, Credit_Memo__c> newMap, Map<Id, Credit_Memo__c> oldMap) {
        List<Id> syncObjIdcredit = new List<Id>();
        //Added by Komal S start
        List<Credit_Memo__c> actualCreditMemoList = new List<Credit_Memo__c>();
        List<Credit_Memo__c> reversalCreditMemoList = new List<Credit_Memo__c>();
        //Added by Komal S end
        
        for(Credit_Memo__c obj : newMap.values()){
                   //Added by Komal S start
                   if((oldMap == null && obj.Synch_Credit_Memo_to_Oracle__c == true ) ||
                      (oldMap != null && obj.Synch_Credit_Memo_to_Oracle__c == true && 
                       oldMap.get(obj.Id).Synch_Credit_Memo_to_Oracle__c==false)) {
                        actualCreditMemoList.add(obj);
                   }
                   else if(oldMap != null && obj.Sync_Cancellation_To_Oracle__c == true && 
                      oldMap.get(obj.Id).Sync_Cancellation_To_Oracle__c==false) {
                        reversalCreditMemoList.add(obj);
                   }
                   //Added by Komal S end
                   //syncObjIdcredit.add(obj.id); Commented by Komal S                         
        }
        
        /*if(!syncObjIdcredit.isEmpty() && !System.isBatch() && !System.isFuture()){
            OracleCalloutController.GLCreditMemoCalloutAsync(syncObjIdcredit);
        }*/ //Commented by Komal S
        
        //Added by Komal S start
        if(!actualCreditMemoList.isEmpty()) {
            IntegrationService.handleIntegrations('CreditMemoSync_2Oracle', actualCreditMemoList);
        }
        if(!reversalCreditMemoList.isEmpty()) {
            IntegrationService.handleIntegrations('CreditMemoReversalSync_2Oracle', reversalCreditMemoList);
        }
        //Added by Komal S end
        
     }
    
    public static void checkValidGLDateForCM(List<Credit_Memo__c> newList){
        System.Debug('Inside checkValidGLDateForCM');
        Utility.checkValidGLDateForSObjects('Credit_Memo__c', newList);
    }
    
    
     //New code to add transaction Type by jay , Commented by vikas for further changes
    public static void updateCreditMemoTransactionType(List<Credit_Memo__c> TriggeredCMs) {       
        Map<Id, String> creditMemoProjectMap = new Map<Id, String>();     
        Set<Id> customerUnitIds = new Set<Id>();
        Set<Id> projectIds = new Set<Id>();
        Set<Id> customerUnitIdsWithoutInvoice = new Set<Id>();
        Set<Id> debitMemoIds = new Set<Id>();
        List<Id> cmidLst = new List<Id>();
        Set<Id> customerUnitIdSet = new Set<Id>();
        Set<Id> debitMemoIdSet = new Set<Id>();
        Set<Id> invoiceIdSet = new Set<Id>();
        Map<Id,Customer_Unit__c> customerUnitMap = new Map<Id,Customer_Unit__c>();
        Map<Id,Debit_Memo__c> debitMemoMap = new Map<Id,Debit_Memo__c>();
        Map<Id,Invoice__c> invoiceMap = new Map<Id,Invoice__c>();
        String applicableRecordTypeId = Schema.SObjectType.Credit_Memo__c
            .getRecordTypeInfosByName()
            .get('Applicable')
            .getRecordTypeId();
        
        for (Credit_Memo__c creditMemo : TriggeredCMs) {
            if(creditMemo.Customer_Unit__c != null){
                customerUnitIdSet.add(creditMemo.Customer_Unit__c);
                continue;
            }
            if(creditMemo.Debit_Memo__c != null){
                debitMemoIdSet.add(creditMemo.Debit_Memo__c);
                continue;
            }
            if(creditMemo.Invoice__c != null){
                invoiceIdSet.add(creditMemo.Invoice__c);
                continue;
            }
        }
        
        //List<Credit_Memo__c> newCreditMemos= [select id,Credit_Memo_Type__c,Transaction_Type1__c,Transaction_Type__c,Customer_Unit__c,Customer_Unit__r.Project__c, Invoice__c,Invoice__r.Customer_Unit__c,Invoice__r.Customer_Unit__r.Project__c,Debit_Memo__c, Debit_Memo__r.Customer_Unit__c, Debit_Memo__r.Customer_Unit__r.Project__c from Credit_Memo__c where id in :cmidLst];
        if(!customerUnitIdSet.isEmpty()) {
            customerUnitMap = new Map<Id,Customer_Unit__c> ([Select Id,Project__c 
                                                            From Customer_Unit__c
                                                            Where Id IN:customerUnitIdSet]);
        }
        if(!debitMemoIdSet.isEmpty()){
            debitMemoMap = new Map<Id,Debit_Memo__c> ([Select Id,
                                                                Customer_Unit__c,
                                                                Customer_Unit__r.Project__c 
                                                        From Debit_Memo__c
                                                        Where Id IN:debitMemoIdSet]);
        }
        if(!invoiceIdSet.isEmpty()){
            invoiceMap = new Map<Id,Invoice__c> ([Select Id,
                                                        Customer_Unit__c,
                                                        Customer_Unit__r.Project__c,
                                                        Transaction_Type2__c,
                                                        Transaction_Type__c
                                                    From Invoice__c
                                                    Where Id IN:invoiceIdSet]);
        }
        for (Credit_Memo__c creditMemo : TriggeredCMs) {           
            if (creditMemo.Credit_Memo_Type__c != null && creditMemo.Transaction_Type__c == null ) {
                if(creditMemo.Customer_Unit__c != null && 
                    customerUnitMap.containsKey(creditMemo.Customer_Unit__c) && 
                    customerUnitMap.get(creditMemo.Customer_Unit__c).Project__c != null) {
                    projectIds.add(customerUnitMap.get(creditMemo.Customer_Unit__c).Project__c);
                    creditMemoProjectMap.put(creditMemo.Customer_Unit__c,customerUnitMap.get(creditMemo.Customer_Unit__c).Project__c);
                    continue;
                }
                if(creditMemo.Debit_Memo__c != null) {
                    if(debitMemoMap.containskey(creditMemo.Debit_Memo__c) &&
                      debitMemoMap.get(creditMemo.Debit_Memo__c).Customer_Unit__r.Project__c != null){
                        projectIds.add(debitMemoMap.get(creditMemo.Debit_Memo__c).Customer_Unit__r.Project__c);
                        creditMemoProjectMap.put(creditMemo.Debit_Memo__c,debitMemoMap.get(creditMemo.Debit_Memo__c).Customer_Unit__r.Project__c);
                        continue;
                    }
                }
                if (creditMemo.Invoice__c != null) {                      
                    if(invoiceMap.containsKey(creditMemo.Invoice__c) &&
                        invoiceMap.get(creditMemo.Invoice__c).Customer_Unit__r.Project__c != null){
                        projectIds.add(invoiceMap.get(creditMemo.Invoice__c).Customer_Unit__r.Project__c);
                        creditMemoProjectMap.put(creditMemo.Invoice__c,invoiceMap.get(creditMemo.Invoice__c).Customer_Unit__r.Project__c);
                        continue;
                    }
                }
                
            }
        } 
        id revenueTransactionTypeId;
        id PayableTransactionTypeId;
        system.debug('projectIds>> '+projectIds);
        system.debug('creditMemoProjectMap>> '+creditMemoProjectMap);
        map<String,Transaction_Type__c> transactionTypeMap = new  map<String,Transaction_Type__c>();
        map<String,Transaction_Type__c> transactionTypeRevenueMap = new  map<String,Transaction_Type__c>();
        map<String,Transaction_Type__c> transactionTypePayableMap = new  map<String,Transaction_Type__c>();
        if(projectIds!=null && projectIds.size()>0){
            
            for (Transaction_Type__c trans : [SELECT Project__c, AR_Transaction_Type_Name__c,Transaction_Type_Description__c, Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Project__c IN :projectIds AND Transaction_Category__c LIKE '%Credit Note%' ]) {
                if (trans.Project__c != null && trans.AR_Transaction_Type_Name__c!= null) {
                    transactionTypeMap.put(trans.Project__c+trans.Oracle_Transaction_Type_Name__c,trans);
                }
                if(trans.Oracle_Transaction_Type_Name__c.containsIgnoreCase('Admin') && trans.Transaction_Type_Description__c.containsIgnoreCase('Revenue'))
                    transactionTypeRevenueMap.put(trans.Project__c+trans.Oracle_Transaction_Type_Name__c,trans);                  
                if(trans.Oracle_Transaction_Type_Name__c.containsIgnoreCase('Admin') && !trans.Transaction_Type_Description__c.containsIgnoreCase('Revenue'))
                    transactionTypePayableMap.put(trans.Project__c+trans.Oracle_Transaction_Type_Name__c,trans);               
            }  
            system.debug('transactionTypeMap>> '+transactionTypeMap);
            
            string CMType =null;
            String Projectid=null;
            String parentId;
            for (Credit_Memo__c newCM : TriggeredCMs) {
                if(newCM.Customer_Unit__c != null) {
                    parentId = newCM.Customer_Unit__c;
                }
                else if(newCM.Debit_Memo__c != null) {
                    parentId = newCM.Debit_Memo__c;
                
                }
                else if(newCM.Invoice__c != null)
                {
                    parentId = newCM.Invoice__c;
                }
                else {
                    continue;
                }
                if (newCM.Transaction_Type__c == null && creditMemoProjectMap.containsKey(parentId)) {  
                    Projectid = creditMemoProjectMap.get(parentId);
                    
                    if(newCM.Credit_Memo_Type__c=='Fund Transfer'||newCM.Credit_Memo_Type__c=='Transfer from Other Unit CN')
                        CMType = 'Transfer from Other Unit CN';
                    else if(newCM.Credit_Memo_Type__c == 'FGR Fund Transfer')
                        CMType = 'FGR Units Credit Note';
                    else
                        CMType=newCM.Credit_Memo_Type__c;
                    
                    if(transactionTypeMap.containsKey(Projectid+CMType)){
                        system.debug('updated TypeMap>> '+Projectid+CMType);
                        newCM.Transaction_Type__c = transactionTypeMap.get(Projectid+CMType).id;
                        newCM.Transaction_Type1__c = transactionTypeMap.get(Projectid+CMType).AR_Transaction_Type_Name__c;
                        if(newCM.Credit_Memo_Type__c.containsIgnoreCase('Admin')) {                            
                            newCM.Transaction_Type__c = transactionTypeRevenueMap.containsKey(Projectid+CMType) ? transactionTypeRevenueMap.get(Projectid+CMType).id: null;
                            newCM.Transaction_Type_2__c = transactionTypePayableMap.containsKey(Projectid+CMType) ? transactionTypePayableMap.get(Projectid+CMType).id : null;
                            if(invoiceMap != null && invoiceMap.containsKey(newCM.Invoice__c) &&
                            invoiceMap.get(newCM.Invoice__c).Transaction_Type2__c == null) {
                                 newCM.Transaction_Type__c = transactionTypePayableMap.containsKey(Projectid+CMType) ? transactionTypePayableMap.get(Projectid+CMType).id : null;
                                 newCM.Transaction_Type_2__c = null;
                            }
                        }
                    }
                }
            }
            
        }              
    }
    
    //  NEW METHOD added by vikas 03-04-26 - To Populate Trxn type on CM ITEM LEVEL
    public static void populateTransactionTypeOnCMItems(Set<Id> cmItemIds) {
        Set<Id> cmIdSet = new  Set<Id>();
        List<Credit_Memo_Item__c> cmItems = [
            SELECT Id, Credit_Memo__c,
            Credit_Memo__r.Credit_Memo_Type__c,Transaction_Type__r.Transaction_Type_Description__c,
            Credit_Memo__r.Customer_Unit__r.Project__c, Item_Type__c
            FROM Credit_Memo_Item__c
            WHERE Id IN :cmItemIds
        ];
        
        Set<Id> projectIds = new Set<Id>();
        
        for(Credit_Memo_Item__c item : cmItems){
            if(item.Credit_Memo__r.Customer_Unit__r.Project__c != null){
                projectIds.add(item.Credit_Memo__r.Customer_Unit__r.Project__c);
            }
        }
        
        Map<String, List<Transaction_Type__c>> transactionTypeMap = new Map<String, List<Transaction_Type__c>>();
        
        for(Transaction_Type__c txn : [
            SELECT Id, Project__c, Oracle_Transaction_Type_Name__c,
            Transaction_Type_Description__c,Transaction_Category__c
            FROM Transaction_Type__c
            WHERE Project__c IN :projectIds
            AND Transaction_Category__c LIKE '%Credit Note%'
        ]){
            String key = txn.Project__c + '_' +  txn.Oracle_Transaction_Type_Name__c;
            if(!transactionTypeMap.containsKey(key)) {
                transactionTypeMap.put(key, new List<Transaction_Type__c>());
            }
            transactionTypeMap.get(key).add(txn);
        }
        
        List<Credit_Memo_Item__c> updateList = new List<Credit_Memo_Item__c>();
        
        for(Credit_Memo_Item__c item : cmItems){
            
            Id projectId = item.Credit_Memo__r.Customer_Unit__r.Project__c;
            String itemType = item.Item_Type__c;
            cmIdSet.add(item.Credit_Memo__c);
            
            if(projectId == null || itemType == null) continue;
            String key = projectId + '_' + item.Credit_Memo__r?.Credit_Memo_Type__c;
            if(!transactionTypeMap.containsKey(key)) {
                return;
            }
            
            for(Transaction_Type__c txn: transactionTypeMap.get(key)) {
                if(txn.Project__c == projectId &&
                   txn.Transaction_Type_Description__c != null &&
                   txn.Transaction_Category__c != null &&
                   txn.Transaction_Category__c.contains('Credit Note') &&
                   txn.Transaction_Type_Description__c.containsIgnoreCase(itemType)){
                       
                       item.Transaction_Type__c = txn.Id;
                       updateList.add(item);
                       break;
                   }
            }
        }
        
        if(!updateList.isEmpty()){
            update updateList;
        }
   }
    
    // NEW METHOD added by vikas 03-04-26 - To Populate Trxn type on CM HEADER FROM CM ITEMS
   public static void populateCMHeaderFromItems(Set<Id> cmIds) {
        
        List<Credit_Memo_Item__c> items = [
            SELECT Id, Credit_Memo__c, Transaction_Type__c,
            Transaction_Type__r.Transaction_Type_Description__c, Item_Type__c   
            FROM Credit_Memo_Item__c
            WHERE Credit_Memo__c IN :cmIds
            AND Transaction_Type__c != null
        ];
        
        Map<Id, Id> cmToRevenue = new Map<Id, Id>();
       Map<Id, Id> cmToPayable = new Map<Id, Id>();
       Map<Id, Id> cmToTransactionType = new Map<Id, Id>();
       
       for(Credit_Memo_Item__c item : items){
           
           String txnDesc = item.Transaction_Type__r != null 
               ? item.Transaction_Type__r.Transaction_Type_Description__c 
               : null;  
           
           if(txnDesc != null) {
               
               if(txnDesc.containsIgnoreCase('Revenue')){
                   cmToRevenue.put(item.Credit_Memo__c, item.Transaction_Type__c);
               }
               else if(txnDesc.containsIgnoreCase('Payable')){
                   cmToPayable.put(item.Credit_Memo__c, item.Transaction_Type__c);
               }
               else {
                   cmToTransactionType.put(item.Credit_Memo__c, item.Transaction_Type__c);
               }
           }
       }
       
       List<Credit_Memo__c> updateList = new List<Credit_Memo__c>();
       
       for(Id cmId : cmIds){
           
           Credit_Memo__c cm = new Credit_Memo__c(Id = cmId);
           
           if(cmToRevenue.containsKey(cmId) && cmToPayable.containsKey(cmId)){
               cm.Transaction_Type_2__c = cmToPayable.get(cmId);     
               cm.Transaction_Type__c = cmToRevenue.get(cmId);  
           }
           
           else if(cmToRevenue.containsKey(cmId)){
               cm.Transaction_Type__c = cmToRevenue.get(cmId);
           }
           else if(cmToPayable.containsKey(cmId)){
               cm.Transaction_Type__c = cmToPayable.get(cmId);
           } 
           else if(cmToTransactionType.containsKey(cmId)) {
               cm.Transaction_Type__c = cmToTransactionType.get(cmId);
           }
           
           updateList.add(cm);
       }
       
       if(!updateList.isEmpty()){
           update updateList;
       }
   }

    
    public static void updateUnitRealizedCollection(List<Credit_Memo__c> creditMemoList) {
       List<Id> UnitIdList = new List<Id>();
       for(Credit_Memo__c cm : creditMemoList){
            if(cm.Customer_Unit__c != null)
                UnitIdList.add(cm.Customer_Unit__c);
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
    
   public static void updateValueDate(List<Credit_Memo__c> recordNewList) {
        Set<Id> caseIds = new Set<Id>();
        for (Credit_Memo__c cm: recordNewList) {
            if (cm.Credit_Memo_Type__c != 'Fund Transfer') {
                cm.Value_Date__c = cm.GL_Date__c; 
            } 
            else if (cm.Case__c != null && cm.Credit_Memo_Type__c == 'Fund Transfer') {
                caseIds.add(cm.Case__c);
            }
        }
   
        if(caseIds.isEmpty()) {
            return;
        }
    
        Map<Id, Case> caseMap = new Map<Id, Case>([SELECT Id, JSON_Data__c FROM Case WHERE Id IN :caseIds]);
    
        Set<Id> receiptIds = new Set<Id>();
        Set<Id> creditMemoIds = new Set<Id>();
    
        Map<Id, List<Map<String, Object>>> caseJsonMap = new Map<Id, List<Map<String, Object>>>();
    
        for (Case c : caseMap.values()) {
            if(String.isNotBlank(c.JSON_Data__c)) {
    
                List<Object> rawList = (List<Object>) JSON.deserializeUntyped(c.JSON_Data__c);
                List<Map<String, Object>> parsedList = new List<Map<String, Object>>();
    
                for (Object obj : rawList) {
                    Map<String, Object> row = (Map<String, Object>) obj;
                    parsedList.add(row);
    
                    if (row.containsKey('CreditMemoId')) {
                        creditMemoIds.add((Id) row.get('CreditMemoId'));
                    }
                    if (row.containsKey('Id')) {
                        receiptIds.add((Id) row.get('Id'));
                    }
                }
                caseJsonMap.put(c.Id, parsedList);
            }
        }
        
        Map<Id, Credit_Memo__c> cmMap = new Map<Id, Credit_Memo__c>();
        if(!creditMemoIds.isEmpty()) {
            cmMap = new Map<Id, Credit_Memo__c>([SELECT Id, Credit_Amount_Number__c, Value_Date__c FROM Credit_Memo__c WHERE Id IN :creditMemoIds]);
        }
        
        Map<Id, Receipt__c> receiptMap = new Map<Id, Receipt__c>();
        if(!receiptIds.isEmpty()) {
            receiptMap = new Map<Id, Receipt__c>([SELECT Id, Receipt_Amount_Number__c, Value_Date__c FROM Receipt__c WHERE Id IN :receiptIds]);
        }
    
        for (Credit_Memo__c cm : recordNewList) {
            if (!caseJsonMap.containsKey(cm.Case__c)){ 
                continue;
            }
            List<Wrapper> combinedList = new List<Wrapper>();
            for (Map<String, Object> row : caseJsonMap.get(cm.Case__c)) {
                if (row.containsKey('CreditMemoId')) {
                    Id cmId = (Id) row.get('CreditMemoId');
                    if (cmMap.containsKey(cmId)) {
                        Credit_Memo__c relatedCM = cmMap.get(cmId);
    
                        combinedList.add(new Wrapper(
                            relatedCM.Credit_Amount_Number__c,
                            relatedCM.Value_Date__c
                        ));
                    }
                }
    
                if (row.containsKey('Id')) {
                    Id rId = (Id) row.get('Id');
                    if (receiptMap.containsKey(rId)) {
                        Receipt__c rec = receiptMap.get(rId);
    
                        combinedList.add(new Wrapper(rec.Receipt_Amount_Number__c, rec.Value_Date__c));
                    }
                }
            }
    
            combinedList.sort();
            
            Date finalDate;
            if (!combinedList.isEmpty()) {
                if (combinedList.size() > 1 && combinedList[0].amount < 500) {
                    finalDate = combinedList[1].valueDate;
                } else {
                     System.debug('Hi6 '+ cm.Case__c + ' '+combinedList[0].valueDate);
                    finalDate = combinedList[0].valueDate;
                     System.debug('Hi7 '+ cm.Case__c + ' '+finalDate);
                }
            }

            cm.Value_Date__c = finalDate;
        }
    }
    
    public class Wrapper implements Comparable {
        public Decimal amount;
        public Date valueDate;
    
        public Wrapper(Decimal amount, Date valueDate) {
            this.amount = amount;
            this.valueDate = valueDate;
        }
    
        public Integer compareTo(Object o) {
            Wrapper other = (Wrapper) o;
    
            if (other.valueDate == this.valueDate) return 0;
            if (other.valueDate > this.valueDate) return 1;
            return -1;
        }
    }
    
}