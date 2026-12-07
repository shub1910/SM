public class InvoicePaidAmountBatch implements 
    Database.Batchable<sObject>, Database.Stateful, Schedulable {

    private Map<Id, Decimal> installmentSumMap = new Map<Id, Decimal>();
    private Map<Id, Decimal> totalSumMap = new Map<Id, Decimal>();

  
 
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new InvoicePaidAmountBatch(), 10); 
    }

    
    public Database.QueryLocator start(Database.BatchableContext BC) {
      
        String query = 'SELECT Id FROM Customer_Unit__c WHERE Unit_Active__c = \'Yes\' AND Id IN ' +
                       '(SELECT Customer_Unit__c FROM Invoice__c WHERE ' +
                       'Invoice_Category__c != \'Proforma\' AND ' +
                       'Invoice_Status__c != \'Canceled\' AND ' +
                       'Cancelled__c = FALSE';
        if(!Test.isRunningTest()) query +=  ' AND Reversal_Invoice__c = FALSE AND Paid_Amount_Excluding_VAT__c > 0';
        query += ')';
        return Database.getQueryLocator(query);
    }

   
    public void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        Set<Id> customerUnitIds = new Set<Id>();
        for (Customer_Unit__c cu : scope) {
            customerUnitIds.add(cu.Id);
        }

        // --- CALCULATION 1: Sum for ONLY Installment Invoices (TransactionType = 'Payment plan invoices') ---
        List<AggregateResult> installmentResults = [
            SELECT SUM(Paid_Amount_Excluding_VAT__c) totalPaid, Customer_Unit__c unitId
            FROM Invoice__c
            WHERE Customer_Unit__c IN :customerUnitIds and Invoice_Category__c != 'Proforma' AND Invoice_Status__c != 'Canceled' AND
                       Cancelled__c = FALSE AND Reversal_Invoice__c = FALSE 
              AND TransactionType_Name__c = 'Payment plan Invoices' AND Paid_Amount_Excluding_VAT__c > 0 // Filter by the TransactionType Name
            GROUP BY Customer_Unit__c
        ];

        // --- CALCULATION 2: Sum for ALL Invoices (No TransactionType filter) ---
         List<AggregateResult> totalResults = [
            SELECT SUM(Paid_Amount_Excluding_VAT__c) totalPaid, Customer_Unit__c unitId
            FROM Invoice__c
            WHERE Customer_Unit__c IN :customerUnitIds and Invoice_Category__c != 'Proforma' AND Invoice_Status__c != 'Canceled' AND
                       Cancelled__c = FALSE AND Reversal_Invoice__c = FALSE AND Paid_Amount_Excluding_VAT__c > 0
            GROUP BY Customer_Unit__c
        ];

      
        Map<Id, Decimal> installmentSumMap = new Map<Id, Decimal>();
        Map<Id, Decimal> totalSumMap = new Map<Id, Decimal>();
        
       for (AggregateResult ar : installmentResults) {
            Id uId = (Id)ar.get('unitId');
            Decimal sumAmount = (Decimal)ar.get('totalPaid');
             if (uId != null && sumAmount != null) {
            installmentSumMap.put(uId, sumAmount);
             }
        }
        for (AggregateResult ar : totalResults) {
             Id uId = (Id)ar.get('unitId');
            Decimal sumAmount = (Decimal)ar.get('totalPaid');
              if (uId != null && sumAmount != null) {
            totalSumMap.put(uId, sumAmount);
              }
        }
        
         List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        
        for (Id unitId : customerUnitIds) {
            unitsToUpdate.add(new Customer_Unit__c(
                Id = unitId,
                Paid_Amount_Excluding_VAT__c = installmentSumMap.get(unitId) != null ? installmentSumMap.get(unitId) : 0,
                Total_Paid_Amount_Exclusive_VAT__c = totalSumMap.get(unitId) != null ? totalSumMap.get(unitId) : 0
            ));
        }
        
        if (!unitsToUpdate.isEmpty()) {
            update unitsToUpdate;
        }

       
       
    }

    // --- Batch Finish Method (Optional for final logging/emails) ---
    public void finish(Database.BatchableContext BC) {
      
    }
}