public with sharing class CommissionPayableHandler {
    List<CommissionPayable__c> recordNewList = new List<CommissionPayable__c>();
    List<CommissionPayable__c> recordOldList = new List<CommissionPayable__c>();
    Map<Id, CommissionPayable__c> recordNewMap = new Map<Id, CommissionPayable__c>();
    Map<Id, CommissionPayable__c> recordOldMap = new Map<Id, CommissionPayable__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public CommissionPayableHandler(List<CommissionPayable__c> newList, List<CommissionPayable__c> oldList, Map<Id, CommissionPayable__c> newMap, Map<Id, CommissionPayable__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    
    public void BeforeInsertEvent() {
       for(CommissionPayable__c commPayable :this.recordNewList){
            if(!Boolean.valueOf(System.Label.Bypass_SyncPayablesWithFusion)){
                commPayable.Synch_to_Oracle__c = true;
            }
        }
    }
    /*
    public void BeforeUpdateEvent() {
        
    }
    
    public void BeforeDeleteEvent() {
    }
    */
    public void AfterInsertEvent() {
        if(!Boolean.valueOf(System.Label.Bypass_SyncPayablesWithFusion)){
            CommissionPayableHelper.commissionPayableSyncCallout(recordNewMap, recordOldMap);
        }
    }
    
    public void AfterUpdateEvent() {
        if(!Boolean.valueOf(System.Label.Bypass_SyncPayablesWithFusion)){
            CommissionPayableHelper.commissionPayableSyncCallout(recordNewMap, recordOldMap);
        }
    }
    /*
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
    */
}