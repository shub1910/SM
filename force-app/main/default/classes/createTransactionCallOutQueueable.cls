public class createTransactionCallOutQueueable implements Queueable, Database.AllowsCallouts{
    private Set<Id> transIds;
    private string objectName;
    public createTransactionCallOutQueueable(Set<Id> transIds,String objectName){
        this.transIds = transIds;
        this.objectName = objectName;
    }
    
    public void execute(QueueableContext context) {
        
        if(this.objectName == 'Receipt__c')
            TransactionTriggerHandler.syncReceiptApplication(transIds);
        if(this.ObjectName == 'Credit_Memo__c')
            TransactionTriggerHandler.syncCreditMemoApplication(transIds);
    }    
}