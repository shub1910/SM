/**
 * Batch class to create DP Plans for all customer units where a plan has not been created yet
 */
global class DP_Plan_Creation_Batch implements Database.Batchable<SObject>, Database.Stateful {
    
    private Integer recordsProcessed = 0;
    private List<String> errors = new List<String>();
    
    /**
     * Query to find all customer units that do not have a Selected Payment Plan
     */
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Sales_Booking__c, Payment_Plan__c, Unit_Price_Number__c
            FROM Customer_Unit__c
            WHERE Id NOT IN (
                SELECT Customer_Unit__c 
                FROM Selected_Payment_Plan__c
                WHERE Customer_Unit__c != null AND Version__c = 0
            )
            
        ]);
    }
    
    /**
     * Process each batch of customer units
     */
    global void execute(Database.BatchableContext bc, List<Customer_Unit__c> customerUnits) {
        try {
            if (!customerUnits.isEmpty()) {
                Set<Id> customerUnitIds = new Set<Id>();
                for (Customer_Unit__c cu : customerUnits) {
                    customerUnitIds.add(cu.Id);
                }
                
                // Process in chunks of 200 to avoid governor limits
                if (customerUnitIds.size() <= 200) {
                    // For smaller batches, process synchronously
                    DP_Plan_Creator.createDPPlan(customerUnitIds);
                } else {
                    // For larger batches, process asynchronously
                    DP_Plan_Creator.createDPPlanAsync(customerUnitIds);
                }
                
                recordsProcessed += customerUnits.size();
            }
        } catch (Exception e) {
            // Store error information for the finish method
            errors.add('Error processing batch: ' + e.getMessage() + ' at line: ' + e.getLineNumber());
        }
    }
    
    /**
     * Finish method to log results and notify admins
     */
    global void finish(Database.BatchableContext bc) {
        
    }
}