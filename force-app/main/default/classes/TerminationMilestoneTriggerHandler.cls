public class TerminationMilestoneTriggerHandler {

    
    public static void validateAttachments(List<Termination_Milestone__c> newList, Map<Id, Termination_Milestone__c> oldMap) {
        Set<Id> terminationNoticeIds = new Set<Id>();
        List<Termination_Milestone__c> milestonesToCheck = new List<Termination_Milestone__c>();
        
        for (Termination_Milestone__c newMs : newList) {
            Termination_Milestone__c oldMs = oldMap.get(newMs.Id);
            if (newMs.Status__c == 'Completed' && oldMs.Status__c != 'Completed' && 
                newMs.Next_Stage__c == 'Deliver the DLD Notice/Public Announcement') { 
                terminationNoticeIds.add(newMs.Termination_Notice__c);
                milestonesToCheck.add(newMs);
            }
        }

        if (milestonesToCheck.isEmpty()) { return; }

        // Use the REUSED Utility Method ONCE outside the loop
        Set<Id> validatedTnIdsWithProof = MilestoneValidationUtil.getValidatedTnIdsWithProof(terminationNoticeIds);
        
        // Validate against the results
        for (Termination_Milestone__c ms : milestonesToCheck) {
            // If the TN ID is NOT in our set of validated IDs, validation failed
            if (!validatedTnIdsWithProof.contains(ms.Termination_Notice__c)) {
                // Add an error specifically to the Status__c field to stop the DML
                ms.Status__c.addError('Movement to the Delivered / Announced stage is restricted. Please upload a "Delivery Proof" or "Public Proof" document under the related Termination Notice before completing this milestone.');
            }
        }
    }
    
        public static void handleAfterUpdate(List<Termination_Milestone__c> newList, Map<Id, Termination_Milestone__c> oldMap) {
        Set<Id> manuallyCompletedIds = new Set<Id>();

        for (Termination_Milestone__c newMs : newList) {
            Termination_Milestone__c oldMs = oldMap.get(newMs.Id);
            
            // If the status changed to 'Completed' from a non-completed status, we process it manually
            if (newMs.Status__c == 'Completed' && oldMs.Status__c != 'Completed' && newMs.Termination_Status__c != 'Closed Customer Settled') {
                 system.debug('status changed to completed');
                manuallyCompletedIds.add(newMs.Id);
            }
        }

        if (!manuallyCompletedIds.isEmpty()) {
            // Launch the SAME batch class, passing only the specific IDs to process
            Database.executeBatch(new TerminationMilestoneProgressBatch(manuallyCompletedIds), 10); 
        }
    }
}