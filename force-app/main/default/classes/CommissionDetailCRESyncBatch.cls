public class CommissionDetailCRESyncBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Database.Stateful, Schedulable {

    private static final AppSetting__mdt COMMISSION_SYNC_DATE_SETTING = AppSetting__mdt.getInstance('Commission_Sync_Date');
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new CommissionDetailCRESyncBatch(), 50);
    }
    
    private Integer totalProcessed = 0;

    //when set only these records are processed
    private Set<Id> commissionDetailIds;

    // Default: process every record that has not been synced yet
    public CommissionDetailCRESyncBatch() {
    }
    
    public CommissionDetailCRESyncBatch(Set<Id> commissionDetailIds) {
        this.commissionDetailIds = commissionDetailIds;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Boolean applySyncDate = COMMISSION_SYNC_DATE_SETTING.Boolean_Value__c;
        Date commissionSyncDate = applySyncDate ? Date.valueOf(COMMISSION_SYNC_DATE_SETTING.TextValue__c) : null;

        if (commissionDetailIds != null && !commissionDetailIds.isEmpty()) {
            Set<Id> idsToProcess = commissionDetailIds;
            if (applySyncDate) {
                return Database.getQueryLocator([
                    SELECT Id,Sub_Category__c FROM Commission_Detail__c WHERE Id IN :idsToProcess
                                                                          AND Sales_Booking__r.Deal_Submission_Date__c <= :commissionSyncDate
                ]);
            }
            return Database.getQueryLocator([
                SELECT Id,Sub_Category__c FROM Commission_Detail__c WHERE Id IN :idsToProcess
            ]);
        }

        if (applySyncDate) {
            return Database.getQueryLocator([SELECT Id,Sub_Category__c FROM Commission_Detail__c WHERE Sync_To_CRE__c = false 
                                                                                 AND Commission_Category__c = 'Internal Commission'
                                                                                 AND Status__c = 'Actual'
                                                                                 AND Sales_Booking__r.Deal_Submission_Date__c <= :commissionSyncDate]);
        }

        return Database.getQueryLocator([SELECT Id,Sub_Category__c FROM Commission_Detail__c WHERE Sync_To_CRE__c = false 
                                                                             AND Commission_Category__c = 'Internal Commission'
                                                                             AND Status__c = 'Actual']);
    }

    public void execute(Database.BatchableContext bc, List<Commission_Detail__c> scope) {
        List<CommissionDetailOutbound.CommissionRequest> requests = new List<CommissionDetailOutbound.CommissionRequest>();
        List<Commission_Detail__c> recordsToMark = new List<Commission_Detail__c>();

        for (Commission_Detail__c cd : scope) {
            String action = cd.Sub_Category__c != null && cd.Sub_Category__c == 'Furniture Package Bonus' ?
                            'FURNITURE_PAID' : 'CREATE';                            
            requests.add(new CommissionDetailOutbound.CommissionRequest(cd.Id, action));
            recordsToMark.add(new Commission_Detail__c(Id = cd.Id, Sync_To_CRE__c = true));
        }
        totalProcessed += requests.size();

        try {
            system.debug('Inside Try ' + requests);
            CommissionDetailOutbound.sendCommissionDetailsSync(requests);
        } finally {
            List<Database.SaveResult> results = Database.update(recordsToMark, false);
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, 'CommissionDetailCRESyncBatch finished. Processed: ' + totalProcessed);
    }
}