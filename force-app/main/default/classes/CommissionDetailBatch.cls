global class CommissionDetailBatch implements Database.Batchable<SObject>, Database.AllowsCallouts {
    
    global Database.QueryLocator start(Database.BatchableContext bc) {

        return Database.getQueryLocator([
                                            SELECT
                                                Id,
                                                Name,
                                                Type__c,
                                                Sales_Booking__c,
                                                Sales_Booking__r.Original_Booking_Date__c,
                                                Sales_Booking__r.Deal_Type__c,
                                                Sales_Booking__r.Project__c,
                                                Customer_Unit__c,
                                                Customer_Unit__r.Unit_Type__c
                                                //Customer_Unit__r.Down_Payment__c
                                            FROM Commission_Detail__c
            								WHERE Status__c = 'New'
                                        ]);
    }
    
    global void execute(Database.BatchableContext bc, List<Commission_Detail__c> scope) {
        Map<Id, Commission_Detail__c> mp = new Map<Id, Commission_Detail__c>(scope);
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>(mp.keySet()));
    }
    
    global void finish(Database.BatchableContext bc) {
        
    }
}