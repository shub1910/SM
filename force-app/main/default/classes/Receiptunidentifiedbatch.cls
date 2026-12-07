public class Receiptunidentifiedbatch implements Database.Batchable<SObject>,Schedulable {
    public Date dateLimit;
    
    public Receiptunidentifiedbatch() {
        Integer daysLimit = Integer.valueOf(Label.Unidentified_Date_Check);        
        Date currentDate = Date.today();       
        dateLimit = currentDate.addDays(-daysLimit);
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC) {
        String query = 'SELECT Id, Unidentified__c, Receipt_Date__c, Crossed_Unidentified_Limit__c ' +
            'FROM Receipt__c ' +
            'WHERE Unidentified__c = TRUE ' +
            'AND Receipt_Date__c != NULL ' +
            'AND Crossed_Unidentified_Limit__c = FALSE ' +
            'AND Oracle_Receipt_Status__c = \'CLEARED\' ' +
            'AND Receipt_Date__c <= :dateLimit'; 
        
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext BC, List<Receipt__c> scope) {
        List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();        
        Date currentDate = Date.today();
        
        for (Receipt__c receipt : scope) {
            if (receipt.Unidentified__c && receipt.Receipt_Date__c != null) {
                Integer daysDifference = receipt.Receipt_Date__c.daysBetween(currentDate);
                System.debug('Receipt Date: ' + receipt.Receipt_Date__c);
                System.debug('Days Difference: ' + daysDifference);
                System.debug('Processing Record: ' + receipt.Id);
                
                if (daysDifference > Integer.valueOf(Label.Unidentified_Date_Check)) {
                    receipt.Crossed_Unidentified_Limit__c = true;
                    receiptsToUpdate.add(receipt);
                    System.debug('Marked Crossed_Unidentified_Limit__c as true for Receipt: ' + receipt.Id);
                }
            }
        }
        
        if (!receiptsToUpdate.isEmpty()) {
            update receiptsToUpdate;
            System.debug('Updated ' + receiptsToUpdate.size() + ' records.');
        }
        else {
            System.debug('No records to update.');
        }
    }
    
    public void finish(Database.BatchableContext BC) {
    }
    
    public void execute(SchedulableContext SC) {
        Database.executeBatch(new Receiptunidentifiedbatch(),200); 
    }
}