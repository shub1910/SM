/**
* @File Name : DebitMemoTriggerHelper.cls
* @Description :
* @Author : Rohit Nimase
* @Last Modified By :
* @Last Modified On : December 13, 2024
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | December 13, 2024 |   | Initial Version
**/

public class DebitMemoTriggerHelper {
  public static void syncToOracle(Map<Id, Debit_Memo__c> newMap, Map<Id, Debit_Memo__c> oldMap){
        List<Id> syncObjIdDebit = new List<Id>();
        List<Debit_Memo__c> syncObjDebits = new List<Debit_Memo__c>();
        //Added by Komal S
        List<Debit_Memo__c> reversalDebitMemoList = new List<Debit_Memo__c>();
        //Added by Komal S end
        System.debug('RN inside syncToOracle');
        for(Debit_Memo__c obj : newMap.values()){
            
            if(obj.Debit_Memo_Category__c == 'Actual'){
                //Added by Komal S start
                if(obj.Is_Migrated__c==false && ((oldMap == null && obj.Synch_Debit_Memo_to_Oracle__c == true ) || 
                                                 (oldMap != null && obj.Synch_Debit_Memo_to_Oracle__c == true && 
                                                  oldMap.get(obj.Id).Synch_Debit_Memo_to_Oracle__c == false ))){
                                                      
                                                      syncObjDebits.add(obj);
                                                  }
                else if(oldMap != null && obj.Sync_Cancellation_To_Oracle__c == true && 
                        oldMap.get(obj.Id).Sync_Cancellation_To_Oracle__c == false){  //Added by Komal S for debit memo reversal
                            
                            reversalDebitMemoList.add(obj);
                        }
                //Added by Komal S end
            }
        
        }
        
        if(!syncObjDebits.isEmpty() ){
            System.debug('>> inside syncObjIdDebit');
            IntegrationService.handleIntegrations('DebitMemoSync_2Oracle', syncObjDebits);
        }
        if(!reversalDebitMemoList.isEmpty() ){ //Added by Komal S for debit memo reversal
            System.debug('>> inside reversalDebitMemoList');
            IntegrationService.handleIntegrations('DebitMemoReversalSync_2Oracle', reversalDebitMemoList);
        }
       
    }

    public static void checkValidGLDateForDM(List<Debit_Memo__c> newList){
      System.Debug('Inside checkValidGLDateForDM');
      Utility.checkValidGLDateForSObjects('Debit_Memo__c', newList);
    }
    
    public static void updateTransactionType(List<Debit_Memo__c> newTriggerDebitMemos) {        
        list<id> newDmIDLst = new List<id>();
        list<Debit_Memo__c> debitMemoUpdateList = new List<Debit_Memo__c>();
        Map<id,Debit_Memo__c> newDmMap = new Map<id,Debit_Memo__c>();
        Set<Id> customerUnitIdSet = new Set<Id>();
        Set<Id> eoiIdSet = new Set<Id>();
        Map<Id,Customer_Unit__c> customerUnitMap = new Map<Id,Customer_Unit__c>();
        Map<Id,EOI__c> eoiMap = new Map<Id,EOI__c>();
        for (Debit_Memo__c newDM : newTriggerDebitMemos) {
            //newDmIDLst.add(newDM.id);
            if (newDM.Customer_Unit__c != null) {
                customerUnitIdSet.add(newDM.Customer_Unit__c);
            }
            else if(newDM.EOI__c != null){
                eoiIdSet.add(newDM.EOI__c);
            }
        }

        if(!customerUnitIdSet.isEmpty()) {
            customerUnitMap = new Map<Id,Customer_Unit__c> ([Select Id,Project__c 
                                                            From Customer_Unit__c
                                                            Where Id IN:customerUnitIdSet]);
        }

        if(!eoiIdSet.isEmpty()) {
            eoiMap = new Map<Id,EOI__c> ([Select Id,Project__c 
                                        From EOI__c
                                        Where Id IN:eoiIdSet]);
        }
        
        //List<Debit_Memo__c> newDebitMemos = [select id,Customer_Unit__c,Debit_Memo_Type__c,Transaction_Type1__c,Customer_Unit__r.Project__c,EOI__c, EOI__r.Project__c from Debit_Memo__c where id in: newDmIDLst];
        
        Map<Id, Id> customerUnitToProjectMap = new Map<Id, Id>();       
        Set<Id> customerUnitIds = new Set<Id>();
        Set<Id> eoiIds = new Set<Id>();
        Set<Id> projectIds = new Set<Id>();
        //get the Invoce 
        for (Debit_Memo__c newDM : newTriggerDebitMemos) {
            if (newDM.Customer_Unit__c != null && newDM.Transaction_Type1__c ==null &&
               customerUnitMap.containskey(newDM.Customer_Unit__c) && customerUnitMap.get(newDM.Customer_Unit__c).Project__c != null) {
                customerUnitIds.add(newDM.Customer_Unit__c);
                customerUnitToProjectMap.put(newDM.Customer_Unit__c, customerUnitMap.get(newDM.Customer_Unit__c).Project__c);
            }
            else if(newDM.EOI__c!=null && newDM.EOI__r.Project__c !=null && newDM.Transaction_Type1__c ==null &&
            eoiMap.containskey(newDM.EOI__c) && eoiMap.get(newDM.EOI__c).Project__c != null){
                customerUnitToProjectMap.put(newDM.EOI__c, eoiMap.get(newDM.EOI__c).Project__c);
            }
        } 
        
       
        system.debug('customerUnitToProjectMap>>'+customerUnitToProjectMap);
        map<String,Transaction_Type__c> transactionTypeMap = new  map<String,Transaction_Type__c>();
        if (!customerUnitToProjectMap.isEmpty()) {
            for (Transaction_Type__c trans : [SELECT Project__c, AR_Transaction_Type_Name__c, Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Project__c IN :customerUnitToProjectMap.values() AND Transaction_Category__c LIKE '%Debit Note%']) {
                if (trans.Project__c != null && trans.AR_Transaction_Type_Name__c!= null) {
                    transactionTypeMap.put(trans.Project__c+trans.Oracle_Transaction_Type_Name__c,trans);
                }
            }  
            system.debug('transactionTypeMap>> '+transactionTypeMap);
            string DMType =null;
            String serchKeyId;
            for (Debit_Memo__c newDM : newTriggerDebitMemos) {
                if(newDM.Customer_Unit__c != null)
                    serchKeyId=newDM.Customer_Unit__c;
                else if(newDM.EOI__c!=null && newDM.EOI__r.Project__c!=null)
                    serchKeyId=newDM.EOI__c;
                else
                    continue;
                
                if (serchKeyId != null && newDM.Transaction_Type1__c ==null && customerUnitToProjectMap.containsKey(serchKeyId)) {
                    if (newDM.Debit_Memo_Type__c == 'Fund Transfer' || newDM.Debit_Memo_Type__c == 'Transfer to Other Unit DN') {
                        DMType = 'Transfer to Other Unit DN';
                    }
                    /*else if(newDM.Debit_Memo_Type__c != null && newDM.Debit_Memo_Type__c.containsIgnoreCase('Penalty')) {
                        DMType = 'Penalty Invoice';
                    }*/
                    else if(newDM.Debit_Memo_Type__c == 'FGR Fund Transfer') {
                        DMType = 'Debit note';
                    }
                    else if(newDM.Debit_Memo_Type__c == 'Forfeiture Income') {
                        DMType = 'Forfeiture Income';
                    }
                    else
                    {
                        DMType = 'Debit note';
                    }

                    if(transactionTypeMap.get(customerUnitToProjectMap.get(serchKeyId)+DMType)!=null){
                        newDM.Transaction_Type1__c= transactionTypeMap.get(customerUnitToProjectMap.get(serchKeyId)+DMType).id;
                        newDM.Transaction_Type__c = transactionTypeMap.get(customerUnitToProjectMap.get(serchKeyId)+DMType).AR_Transaction_Type_Name__c;
                    }
                }
            }
        }       
    }
    
    public static void updateUnitRealizedCollection(List<Debit_Memo__c> debitMemoList) {
       List<Id> UnitIdList = new List<Id>();
       for(Debit_Memo__c dm : debitMemoList){
            if(dm.Customer_Unit__c != null)
                UnitIdList.add(dm.Customer_Unit__c);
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