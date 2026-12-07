global class TradeInStatusBatch implements Database.Batchable<SObject>, Schedulable {
    
    // Query to find Trade_in__c records that are older than 7 days and are not already cancelled.
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id FROM Trade_in__c 
            WHERE CreatedDate <= :Date.today().addDays(-7) 
            AND Status__c != 'Cancelled'
        ]);
    }

    // Update their status to 'Cancelled'.
    global void execute(Database.BatchableContext bc, List<Trade_in__c> scope) {
        for (Trade_in__c tradeIn : scope) {
            tradeIn.Status__c = 'Cancelled';
        }
        update scope;
    }

    global void finish(Database.BatchableContext bc) {
    }

    global void execute(SchedulableContext sc) {
        Database.executeBatch(this, 200);
    }
}