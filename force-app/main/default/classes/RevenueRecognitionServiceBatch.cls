global class RevenueRecognitionServiceBatch implements Database.Batchable<SObject>, Database.AllowsCallouts {

    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Query for relevant Customer_Unit__c records
        return Database.getQueryLocator([
            SELECT Id 
            FROM Customer_Unit__c 
            WHERE unit_active__c = 'Yes'
        ]);
    }

    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        Set<Id> custUnitIds = new Set<Id>();
        for (SObject sObj : scope) {
            custUnitIds.add(sObj.Id);
        }

        if (!custUnitIds.isEmpty()) {
            RevenueRecognitionService.sendCustomerUnitToFusion(custUnitIds);
        }
    }

    global void finish(Database.BatchableContext BC) {
        System.debug('SendCustomerUnitsToFusionBatch completed.');
    }
}