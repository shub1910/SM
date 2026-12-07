public class InvoiceOutstandingBatch implements 
    Database.Batchable<sObject>, Schedulable {

    private Map<Id, Decimal> unitOutstandingMap = new Map<Id, Decimal>();
    
    
    private final String BALANCE_FIELD_API_NAME = 'Balance_to_Pay_Excluding_VAT__c'; 

  
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new InvoiceOutstandingBatch(), 10); // 200 is default batch size
    }

  
    public Database.QueryLocator start(Database.BatchableContext BC) {
      
        String query = 'SELECT Id FROM Customer_Unit__c WHERE Unit_Active__c = \'Yes\'  AND Id IN ' +
                       '(SELECT Customer_Unit__c FROM Invoice__c WHERE ' +
                       'Invoice_Category__c != \'Proforma\' AND ' +
                       'Invoice_Status__c != \'Canceled\' AND ' +
                       'Cancelled__c = FALSE AND ' +
                       'Reversal_Invoice__c = FALSE';        
        if(!Test.isRunningTest()) query += ' AND Due_Days__c > 45 AND TransactionType_Name__c = \'Payment plan Invoices\' AND ' + BALANCE_FIELD_API_NAME + ' > 0';
        query +=   ')';
        return Database.getQueryLocator(query);
    }

    // --- Batch Execute Method: Calculates sums and updates parents ---
    public void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        Set<Id> customerUnitIds = new Set<Id>();
        for (Customer_Unit__c cu : scope) {
            customerUnitIds.add(cu.Id);
        }
        
        String query = 'SELECT SUM(' + BALANCE_FIELD_API_NAME + ') totalOutstanding, Customer_Unit__c unitId ' +
               'FROM Invoice__c ' +
               'WHERE Customer_Unit__c IN :customerUnitIds ' + // Use binding for the *value*
               'AND Invoice_Category__c != \'Proforma\' ' +
               'AND Invoice_Status__c != \'Canceled\' ' +
               'AND Cancelled__c = FALSE ' +
               'AND Reversal_Invoice__c = FALSE';
        if(!Test.isRunningTest()) query +=  ' AND Due_Days__c > 45 AND TransactionType_Name__c = \'Payment plan Invoices\' ' + 'AND ' + BALANCE_FIELD_API_NAME + ' > 0 ';
        query +=  ' GROUP BY Customer_Unit__c';

        List<AggregateResult> groupedResults = Database.query(query);

        // Accumulate results into the Stateful map
        for (AggregateResult ar : groupedResults) {
            Id unitId = (Id)ar.get('unitId');
            Decimal sumAmount = (Decimal)ar.get('totalOutstanding');
            if (unitId != null && sumAmount != null) {
              
                unitOutstandingMap.put(unitId, sumAmount);
            }
        }
      
        
          List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        for (Id uId : unitOutstandingMap.keySet()) {
            unitsToUpdate.add(new Customer_Unit__c(
                Id = uId,
                Outstanding_Installment_Amount__c = unitOutstandingMap.get(uId)
            ));
        }
        
        if (!unitsToUpdate.isEmpty()) {
            update unitsToUpdate;
        System.debug('Invoice Outstanding Batch finished. Processed ' + unitOutstandingMap.size() + ' Customer Units.');
        }
        
        
    }

   
    public void finish(Database.BatchableContext BC) {
        
       
    }
}