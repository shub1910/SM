global class FGRBalanceDueUpdateBatch implements Database.Batchable<SObject>, Schedulable {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Balance_To_Pay__c, Fixed_Guaranteed_Returns__c
            FROM AP_Invoice__c
            WHERE Invoice_Description__c LIKE '%FGR Payment%'
                AND Balance_To_Pay__c > 0
                AND Due_Date__c < TODAY
                AND Fixed_Guaranteed_Returns__c != null
                AND FGR_Payment_Schedule__c != null
        ]);
    }

    global void execute(Database.BatchableContext bc, List<AP_Invoice__c> scope) {
        Map<Id, Decimal> fgrToBalanceMap = new Map<Id, Decimal>();

        for (AP_Invoice__c inv : scope) {
            if (inv.Fixed_Guaranteed_Returns__c != null) {
                if (!fgrToBalanceMap.containsKey(inv.Fixed_Guaranteed_Returns__c)) {
                    fgrToBalanceMap.put(inv.Fixed_Guaranteed_Returns__c, 0);
                }
                fgrToBalanceMap.put(inv.Fixed_Guaranteed_Returns__c,
                    fgrToBalanceMap.get(inv.Fixed_Guaranteed_Returns__c) + inv.Balance_To_Pay__c); 
            }
        }
        List<Fixed_Guaranteed_Returns__c> fgrToUpdate = [
            SELECT Id, Balance_Due__c
            FROM Fixed_Guaranteed_Returns__c
            WHERE Id IN :fgrToBalanceMap.keySet()
        ];

        for (Fixed_Guaranteed_Returns__c fgr : fgrToUpdate) {
            if(fgr.Balance_Due__c != fgrToBalanceMap.get(fgr.Id)){
            	fgr.Balance_Due__c = fgrToBalanceMap.get(fgr.Id);
            }
        }

        if (!fgrToUpdate.isEmpty()) {
            update fgrToUpdate;
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('UpdateFGRBalanceDueBatch finished.');
    }
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new FGRBalanceDueUpdateBatch(), 200);
    }
    
    public static void scheduleIfNotExists() {
        String jobName = 'Update Balance Due On FGR';
        List<CronTrigger> existingJobs = [SELECT Id, CronJobDetail.Name FROM CronTrigger WHERE CronJobDetail.Name = :jobName];

        if (existingJobs.isEmpty()) {
            String cronExp = '0 0 1 * * ?'; // 1 AM daily
            System.schedule(jobName, cronExp, new FGRBalanceDueUpdateBatch());
        }
    }
}