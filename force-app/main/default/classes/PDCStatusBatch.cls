//Test Class >>>> PDCStatusBatchTest

public class PDCStatusBatch implements Database.Batchable<SObject>,Schedulable  {
    
    @testVisible static List<PDC_Hist> testHistories;
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Inventory_cheque_status__c, Hold_till_date__c,
            (
                SELECT Field, OldValue, NewValue, CreatedDate
                FROM Histories
                WHERE Field = 'Inventory_cheque_status__c'
                ORDER BY CreatedDate DESC LIMIT 1
            )
            FROM PDC__c
            WHERE Inventory_cheque_status__c = 'Hold'
            AND Hold_till_date__c < :Date.today()
        ]);
    }
    
    public void execute(Database.BatchableContext bc, List<PDC__c> scope) {
        List<PDC__c> toUpdate = new List<PDC__c>();
        for (PDC__c pdc : scope) {
            List<PDC_Hist> histories = getHistories(pdc);
            
            if (!histories.isEmpty()) {
                PDC_Hist hist = histories[0];
                if (hist.NewValue == 'Hold') {
                    pdc.Inventory_cheque_status__c = hist.OldValue;
                    pdc.Hold_till_date__c = null;
                    toUpdate.add(pdc);
                }
            }
        }
        
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }
    
    public void finish(Database.BatchableContext bc) {
        
    }
    
    private List<PDC_Hist> getHistories(PDC__c pdc) {
        if (Test.isRunningTest() && testHistories != null) {
            return testHistories;
        }
        List<PDC_Hist> result = new List<PDC_Hist>();
        if(pdc.Histories != null && !pdc.Histories.isEmpty()) {
            for (PDC__History hist : pdc.Histories) {
                result.add(new PDC_Hist(hist.Field, String.valueOf(hist.OldValue), String.valueOf(hist.NewValue)));
            }  
        }
        
        return result;
    }
    
    public class PDC_Hist {
        public String Field;
        public String OldValue;
        public String NewValue;
        public PDC_Hist(String fld, String oldV, String newV) {
            Field = fld;
            OldValue = oldV;
            NewValue = newV;
        }
    }
    
    public void execute(SchedulableContext context) {
        PDCStatusBatch batch = new PDCStatusBatch();
        Database.executeBatch(batch, 200); 
    }
    
}