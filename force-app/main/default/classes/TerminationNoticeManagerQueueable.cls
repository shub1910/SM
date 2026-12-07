public class TerminationNoticeManagerQueueable implements Queueable, Database.AllowsCallouts {
    private Set<Id> catAUnitIds;
    private Map<Id, Termination_Notices__c> unitToTerB; // Pass the Map to keep TN records
    private Set<Id> catCUnitIds;

    public TerminationNoticeManagerQueueable(Set<Id> catAIds, Map<Id, Termination_Notices__c> terBMap, Set<Id> catCIds) {
        this.catAUnitIds = catAIds;
        this.unitToTerB = terBMap;
        this.catCUnitIds = catCIds;
    }

    public void execute(QueueableContext context) {
        
        
         // Category A Callout
        if (catAUnitIds != null && !catAUnitIds.isEmpty()) {
            CreateDrawloopNoticeGeneration.createDocSync(catAUnitIds, 'Developer Notice');
        }

        // Category C Callout
        if (catCUnitIds != null && !catCUnitIds.isEmpty()) {
            CreateDrawloopNoticeGeneration.createDocSync(catCUnitIds, 'Remedy Notice');
        }
        
        	
        // 2. CATEGORY B: PDF Generation + Email Batch
        if (unitToTerB != null && !unitToTerB.isEmpty()) {
            system.debug('unitToTerB.keySet() quueable '+ catAUnitIds);
            // Call the static method in your Generator class
            BulkRemedyNoticeBGenerator.generateDocs(unitToTerB);
            // executeBatch is permitted from a Queueable

            Email_Notification_Control__mdt emailConfig = [
                SELECT DeveloperName, Restrict_email__c 
                FROM Email_Notification_Control__mdt
                WHERE DeveloperName = 'Termination_Category_B'
                Limit 1
            ];
             if(emailConfig.Restrict_email__c) return;

            Database.executeBatch(new CustomerUnitRemedyCategoryBEmailBatch(unitToTerB.keySet()), 1);
        }
        
         // Category C Batch
        if (catCUnitIds != null && !catCUnitIds.isEmpty()) {

            Email_Notification_Control__mdt emailConfig = [
                SELECT DeveloperName, Restrict_email__c 
                FROM Email_Notification_Control__mdt
                WHERE DeveloperName = 'Termination_Category_C'
                Limit 1
            ];
             if(emailConfig.Restrict_email__c) return;

            Database.executeBatch(new CustomerUnitRemedyNoticeEmailBatch(catCUnitIds), 1);
        }


    }
}