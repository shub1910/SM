global class PurgePaymentPlansSchedule implements Schedulable, Database.Batchable<SObject> {
    global Database.QueryLocator start(Database.BatchableContext bc) {
        Integer daysLimit = (Test.isRunningTest()) ? 0 : Integer.valueOf(Label.SalesOfferCleanupWindowDays);
        Date checkDate = Test.isRunningTest() ? System.today().addDays(+1) : System.today().addDays(-daysLimit);

        // Query for only parent records
        return Database.getQueryLocator([
            SELECT Id FROM Selected_Payment_Plan__c 
            WHERE Sales_Offer__r.CreatedDate < :checkDate
        ]);
    }

   global void execute(Database.BatchableContext bc, List<Selected_Payment_Plan__c> scope) {
        // Query all child Payment_Line_Item__c records for the current batch of parents
        List<Payment_Line_Item__c> lineItemsToDelete = [SELECT Id FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c IN :scope];

        try {
            // Delete child records in chunks of 1000 to avoid DML row limits
            Integer chunkSize = 1000;
            List<Payment_Line_Item__c> chunk = new List<Payment_Line_Item__c>();
            
            for (Integer i = 0; i < lineItemsToDelete.size(); i++) {
                chunk.add(lineItemsToDelete[i]);
                
                // When chunk reaches the desired size or we're at the end of the list, delete it
                if (chunk.size() == chunkSize || i == lineItemsToDelete.size() - 1) {
                    if (!chunk.isEmpty()) {
                        delete chunk;
                    }
                    chunk = new List<Payment_Line_Item__c>(); // Reset the chunk
                }
            }

            // After child records are deleted, deleting parent records
            if (!scope.isEmpty()) {
                delete scope;
            }
        } catch (Exception e) {
            System.debug('Error during purge: ' + e.getMessage());
        }
    }
    global void finish(Database.BatchableContext bc) {
        
    }
    global void execute(SchedulableContext sc) {
        Database.executeBatch(this, 50); 
    }
    public static void scheduleJob() {
        String cronExp = '0 0 16 * * ?';
        System.schedule('Purge Payment Plans Batch Daily', cronExp, new PurgePaymentPlansSchedule());
    }
}