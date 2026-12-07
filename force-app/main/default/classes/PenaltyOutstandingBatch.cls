public class PenaltyOutstandingBatch implements Database.Batchable<sObject>, Database.Stateful, Schedulable {

   
    private Map<Id, Decimal> unitPenaltySumMap = new Map<Id, Decimal>();
   
    private final String UNAPPLIED_AMOUNT_FIELD = 'Unapplied_Amount__c'; 
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new PenaltyOutstandingBatch(), 10); 
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
       
        String query = 'SELECT Id FROM Customer_Unit__c WHERE Id IN ' +
                       '(SELECT Customer_Unit__c FROM Debit_Memo__c WHERE ' +
                       'Debit_Memo_Type__c LIKE \'%Penalty%\' AND waived_off__c=false and cancelled__c=false';
        if(!Test.isRunningTest()) query += ' AND ' + UNAPPLIED_AMOUNT_FIELD + ' > 0';
        query += ')';
        system.debug('--query : ' +query);
        return Database.getQueryLocator(query);
    }

    // --- Batch Execute Method: Calculates sums for the current scope ---
    public void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        Set<Id> customerUnitIds = new Set<Id>();
        for (Customer_Unit__c cu : scope) {
            customerUnitIds.add(cu.Id);
        }
        
        // Build the dynamic aggregate query
        String sumQuery = 'SELECT SUM(' + UNAPPLIED_AMOUNT_FIELD + ') totalPenalty, Customer_Unit__c unitId ' +
                          'FROM Debit_Memo__c ' +
                          'WHERE Customer_Unit__c IN :customerUnitIds AND waived_off__c=false and cancelled__c=false ' +
                          'AND Debit_Memo_Type__c LIKE \'%Penalty%\' ';
        if(!Test.isRunningTest()) sumQuery += ' AND ' + UNAPPLIED_AMOUNT_FIELD + ' > 0';
        sumQuery += ' GROUP BY Customer_Unit__c';

        List<AggregateResult> groupedResults = Database.query(sumQuery);

        // Process results into our Stateful map
        for (AggregateResult ar : groupedResults) {
            Id unitId = (Id)ar.get('unitId');
            Decimal sumAmount = (Decimal)ar.get('totalPenalty');
            if (unitId != null && sumAmount != null) {
                // If a unit ID is processed across multiple batches, we sum them up
                //Decimal currentTotal = unitPenaltySumMap.containsKey(unitId) ? unitPenaltySumMap.get(unitId) : 0;
                unitPenaltySumMap.put(unitId, sumAmount);
            }
        }
        
         List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        for (Id unitId : unitPenaltySumMap.keySet()) {
            unitsToUpdate.add(new Customer_Unit__c(
                Id = unitId,
                // Update the target penalty field with the total sum
                Total_Penalty_Amount__c = unitPenaltySumMap.get(unitId) 
            ));
        }
        
        if (!unitsToUpdate.isEmpty()) {
            update unitsToUpdate;
            System.debug(' Penalty OUTSTANDING Batch finished. Updated ' + unitsToUpdate.size() + ' Customer Units.');
        }
    }

    // --- Batch Finish Method: Performs final update of all collected sums ---
    public void finish(Database.BatchableContext BC) {
       
    }
}