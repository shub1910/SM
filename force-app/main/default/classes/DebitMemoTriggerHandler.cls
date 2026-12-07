public class DebitMemoTriggerHandler {
    List<Debit_Memo__c> recordNewList = new List<Debit_Memo__c>();
    List<Debit_Memo__c> recordOldList = new List<Debit_Memo__c>();
    Map<Id, Debit_Memo__c> recordNewMap = new Map<Id, Debit_Memo__c>();
    Map<Id, Debit_Memo__c> recordOldMap = new Map<Id, Debit_Memo__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public DebitMemoTriggerHandler(List<Debit_Memo__c> newList, List<Debit_Memo__c> oldList, Map<Id, Debit_Memo__c> newMap, Map<Id, Debit_Memo__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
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
        DebitMemoTriggerHelper.updateTransactionType(recordNewList);
        for(Debit_Memo__c cm : recordNewList){
            cm.Synch_Debit_Memo_to_Oracle__c = true;
            if(cm.Debit_Memo_Category__c != null && cm.Debit_Memo_Category__c == 'Proforma'){
                cm.Synch_Debit_Memo_to_Oracle__c = false;
            }
        }
        DebitMemoTriggerHelper.checkValidGLDateForDM(recordNewList);
        
    }
    
    public void BeforeUpdateEvent() {
        system.debug('in >> BeforeUpdateEvent');
        DebitMemoTriggerHelper.updateTransactionType(recordNewList);
        system.debug('out >> BeforeUpdateEvent');
        
        
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        
       DebitMemoTriggerHelper.syncToOracle(recordNewMap,recordOldMap);        
       //new logic for relalized collection
       DebitMemoTriggerHelper.updateUnitRealizedCollection(recordNewList);
       //DebitMemoTriggerHelper.updateTransactionType(recordNewList);
    }
    
    public void AfterUpdateEvent() {
       
       DebitMemoTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
       //new logic for relalized collection
       DebitMemoTriggerHelper.updateUnitRealizedCollection(recordNewList);
       //DebitMemoTriggerHelper.updateTransactionType(recordNewList);
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
}