public class CustomerUnitShaveOffAndDPPaidDateBatch implements Database.Batchable<SObject>, Database.Stateful, Schedulable {
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new CustomerUnitShaveOffAndDPPaidDateBatch(), 50);
    }
    
    private Integer totalProcessed = 0;
    private Integer totalUpdated   = 0;
    private Integer totalFailed    = 0;
    private List<String> errors    = new List<String>();

    // When set, only these records are processed
    private Set<Id> customerUnitIds;

    // Default: process every record matching the standard query
    public CustomerUnitShaveOffAndDPPaidDateBatch() {
    }

    public CustomerUnitShaveOffAndDPPaidDateBatch(Set<Id> customerUnitIds) {
        this.customerUnitIds = customerUnitIds;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (customerUnitIds != null && !customerUnitIds.isEmpty()) {
            Set<Id> idsToProcess = customerUnitIds;
            return Database.getQueryLocator([
                SELECT Id
                FROM Customer_Unit__c
                WHERE Id IN :idsToProcess
            ]);
        }
 
        return Database.getQueryLocator([
            SELECT Id
            FROM Customer_Unit__c
            WHERE Unit_Active__c = 'Yes'
            AND (DP_Paid_Date_Commission__c = null OR Shave_Off_Status__c = null)
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Customer_Unit__c> scope) {
        Set<Id> scopeUnitIds = new Set<Id>();
        for (Customer_Unit__c cu : scope) {
            scopeUnitIds.add(cu.Id);
        }
        totalProcessed += scopeUnitIds.size();

        Map<Id, Boolean> unitToShaveOffStatus = CustomerUnitShaveOffService.getShaveOffByCustomerUnit(scopeUnitIds);
        Map<Id, Date> unitToCommissionPaidDate = CommissionDateHelper.getDPPaidDates(scopeUnitIds);

        Map<Id, Customer_Unit__c> unitsToUpdate = new Map<Id, Customer_Unit__c>();

        if (unitToShaveOffStatus != null) {
            for (Id unitId : unitToShaveOffStatus.keySet()) {
                Boolean shaveOff = unitToShaveOffStatus.get(unitId);
                if (shaveOff == null) continue;
                getOrCreate(unitsToUpdate, unitId).Shave_Off_Status__c = shaveOff ? 'Yes' : 'No';
            }
        }

        if (unitToCommissionPaidDate != null) {
            for (Id unitId : unitToCommissionPaidDate.keySet()) {
                Date paidDate = unitToCommissionPaidDate.get(unitId);
                if (paidDate == null) continue;
                getOrCreate(unitsToUpdate, unitId).DP_Paid_Date_Commission__c = paidDate;
            }
        }

        if (unitsToUpdate.isEmpty()) return;

        List<Database.SaveResult> results = Database.update(unitsToUpdate.values(), false);
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                totalUpdated++;
            } else {
                totalFailed++;
                if (errors.size() < 50) {
                    errors.add(unitsToUpdate.values()[i].Id + ': ' + results[i].getErrors()[0].getMessage());
                }
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, 'CustomerUnitShaveOffAndDPPaidDateBatch finished. Processed: ' + totalProcessed
            + ', Updated: ' + totalUpdated + ', Failed: ' + totalFailed);
        if (!errors.isEmpty()) {
            System.debug(LoggingLevel.ERROR, 'CustomerUnitShaveOffAndDPPaidDateBatch errors: ' + String.join(errors, ' | '));
        }
    }

    private static Customer_Unit__c getOrCreate(Map<Id, Customer_Unit__c> unitMap, Id unitId) {
        if (!unitMap.containsKey(unitId)) {
            unitMap.put(unitId, new Customer_Unit__c(Id = unitId));
        }
        return unitMap.get(unitId);
    }
}