public class FieldHistoryQueueable implements Queueable {
    
    private List<Data_Change_Tracker__c> historyList;
    
    public FieldHistoryQueueable(List<Data_Change_Tracker__c> historyList) {
        this.historyList = historyList;
    }
    
    public void execute(QueueableContext context) {
        if (!historyList.isEmpty()) {
            try {
                insert historyList;
            } catch (Exception e) {
                System.debug('Error inserting Data Change Tracker: ' + e.getMessage());
            }
        }
    }
}