global class TerminationMilestoneProgressBatch implements Database.Batchable<SObject>, Schedulable {
    
    
    private Set<Id> milestoneIdsToProcess; // Add this private variable
    
    // Default constructor for the Schedulable (daily run)
    global TerminationMilestoneProgressBatch() {
        this.milestoneIdsToProcess = null;
    }
    
    // New constructor for manual runs (via trigger handler)
    global TerminationMilestoneProgressBatch(Set<Id> specificMilestoneIds) {
        this.milestoneIdsToProcess = specificMilestoneIds;
    }
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        
        String query = 'SELECT Id, Name, Status__c, Next_Stage__c, Next_Stage_Date__c, ' +
            'Termination_Notice__r.Termination_Schema__c, ' +
            'Termination_Notice__r.Termination_Schema__r.Record_Type_Name__c, ' +
            'Termination_Notice__r.Customer_Unit__c, ' +
            'Termination_Notice__r.Customer_Unit__r.Sales_Booking__c, Termination_Notice__c ' +
            'FROM Termination_Milestone__c WHERE ';
        
        if (milestoneIdsToProcess != null && !milestoneIdsToProcess.isEmpty()) {
            // If we have specific IDs passed from the trigger, use them exclusively
            query += 'Id IN :milestoneIdsToProcess';
        } else {
            // Otherwise, run the daily scheduled query logic
            query += 'Status__c = \'Open\' AND Termination_Notice__c != null AND Termination_Notice__r.Customer_Unit__r.Termination_Status__c NOT IN (\'Terminated\') ' +
                'AND Next_Stage_Date__c != null AND Next_Stage_Date__c <= TODAY';
        }
        
        System.debug('*** FINAL MILESTONE QUERY: ' + query);
        return Database.getQueryLocator(query);
        /*return Database.getQueryLocator([
SELECT Id, Name, Status__c, Next_Stage__c, Next_Stage_Date__c,
Termination_Notice__r.Termination_Schema__c,
Termination_Notice__r.Termination_Schema__r.Record_Type_Name__c,
Termination_Notice__r.Customer_Unit__c,
Termination_Notice__r.Customer_Unit__r.Sales_Booking__c,Termination_Notice__c
FROM Termination_Milestone__c 
WHERE 
Next_Stage_Created__c = false and
Termination_Notice__r.Customer_Unit__r.Termination_Status__c NOT IN ('Terminated')
and
Next_Stage_Date__c != null
AND Next_Stage_Date__c = TODAY
]);*/
    }
    
    global void execute(Database.BatchableContext bc, List<Termination_Milestone__c> scope) {
        
           // --- Set the flag BEFORE DML starts ---
        TriggerContext.isRunningBatchProcess = true;
        try{
            system.debug('scope ' + scope);
            
            List<Termination_Milestone__c> toUpdate = new List<Termination_Milestone__c>();
            List<Termination_Milestone__c> toInsert = new List<Termination_Milestone__c>();
            List<Termination_Notices__c> tnToUpdate = new List<Termination_Notices__c>();
            List<Customer_Unit__c> cuToUpdate = new List<Customer_Unit__c>();
            Map<Id, Sales_Booking__c> sbToUpdateMap = new Map<Id, Sales_Booking__c>();
            
            
            
            Map<String, Termination_Milestone_Mapping__mdt> transMap = new Map<String, Termination_Milestone_Mapping__mdt>();
            for (Termination_Milestone_Mapping__mdt mt : [
                SELECT Current_Stage__c, Next_Stage__c, Next_Date_Required__c, Owner_Queue__c,Initial_Stage__c,
                Termination_Status__c
                FROM Termination_Milestone_Mapping__mdt
            ]) {
                transMap.put(mt.Current_Stage__c, mt);
            }
            system.debug('transMap ' + transMap);
            // Collect queue names to fetch in SOQL
            Set<String> queueDevNames = new Set<String>();
            for (Termination_Milestone_Mapping__mdt md : transMap.values()) {
                if (md.Owner_Queue__c != null) {
                    queueDevNames.add(md.Owner_Queue__c);
                }
            }
            
            // Query queues once
            Map<String, Id> queueMap = new Map<String, Id>();
            if (!queueDevNames.isEmpty()) {
                for (Group g : [
                    SELECT Id, DeveloperName FROM Group
                    WHERE DeveloperName IN :queueDevNames
                ]) {
                    queueMap.put(g.DeveloperName, g.Id);
                }
            }
            
            
            
            // --- Collect IDs for Bulk Validation ---
            Set<Id> tNoticeIdsNeedingValidation = new Set<Id>();
            for (Termination_Milestone__c ms : scope) {
                if (ms.Next_Stage__c == 'Deliver the DLD Notice/Public Announcement') { 
                    tNoticeIdsNeedingValidation.add(ms.Termination_Notice__c);
                }
            }
            
           
            Set<Id> validatedTnIdsWithProof = MilestoneValidationUtil.getValidatedTnIdsWithProof(tNoticeIdsNeedingValidation);
            // -----------------------------------------------------------
            
         //NOT TO UPDATE THE CUSTOMER UNIT TERMINATION STATUS ON MILESTONE UPDATE OF PREVIOUS NOTICES
            Set<Id> unitIds = new Set<Id>();
            for (Termination_Milestone__c ms : scope) {
                unitIds.add(ms.Termination_Notice__r.Customer_Unit__c);
            }
            
            // 2. Query the LATEST Notice for each Unit
            Map<Id, Id> latestNoticeMap = new Map<Id, Id>();
            for (Customer_Unit__c cu : [
                SELECT Id, (SELECT Id FROM Termination_Notices__r ORDER BY CreatedDate DESC LIMIT 1) 
                FROM Customer_Unit__c WHERE Id IN :unitIds
            ]) {
                if (!cu.Termination_Notices__r.isEmpty()) {
                    latestNoticeMap.put(cu.Id, cu.Termination_Notices__r[0].Id);
                }
            }
            //
            
            Boolean catBOrCatC =  false;
            for (Termination_Milestone__c oldMs : scope) {
                
                String recordTypeName =
                    oldMs.Termination_Notice__r.Termination_Schema__r.Record_Type_Name__c;
                
                // Metadata key = current stage = old milestone NEXT stage
                String metadataKey = oldMs.Next_Stage__c;
                
                if(transMap.isEmpty()) {
                    System.debug('Metadata empty:');
                    continue;
                }
                if(queueMap.isEmpty()) {
                    System.debug('No queue found for stage:');
                    continue;
                }
                
                Termination_Milestone_Mapping__mdt md = transMap.containsKey(metadataKey) && transMap.get(metadataKey) != null? transMap.get(metadataKey):null;
                if (md == null) {
                    system.debug('md not null ');
                    continue;
                }
                
                
                oldMs.Reason_for_Milestone_Restriction__c = ''; 
                
                Boolean validationPassed = true;
                // Check against the bulk results map
                if (oldMs.Next_Stage__c == 'Deliver the DLD Notice/Public Announcement') { 
                    // If the Termination Notice ID is NOT in our set of validated IDs, validation failed
                    if (!validatedTnIdsWithProof.contains(oldMs.Termination_Notice__c)) {
                        validationPassed = false;
                    }
                }
                
                
                //if deluvery or public announcement proof exist
                if (validationPassed) {
                    
                    // else if(md != null && md.Next_Stage__c == null) {
                    system.debug('md not null next null ');
                    // catBOrCatC =  recordTypeName == 'Category B' || recordTypeName == 'Category C';
                    oldMs.Next_Stage_Created__c = true;
                    oldMs.Status__c = 'Completed';
                    toUpdate.add(oldMs);
                    // }
                    
                    
                    if (md.Next_Stage__c == null) {
                        
                        Id salesBookingId = oldMs.Termination_Notice__r.Customer_Unit__r.Sales_Booking__c;
                        
                        if (salesBookingId != null) {
                            
                            sbToUpdateMap.put(salesBookingId, new Sales_Booking__c(
                                Id = salesBookingId,
                                No_LPF_Waiver__c = false // Set the waiver checkbox to false as requested
                            ));
                        }
                    }
                    if(md.Next_Stage__c != null) {
                        system.debug('md not null create ');
                        string ownerId = md.Owner_Queue__c != null && queueMap.containsKey(md.Owner_Queue__c)? queueMap.get(md.Owner_Queue__c) :oldMs.OwnerId;
                        
                        
                        toInsert.add(new Termination_Milestone__c(
                            Termination_Notice__c = oldMs.Termination_Notice__c,
                            Name = oldMs.Next_Stage__c,
                            Status__c = 'Open',
                            OwnerId = ownerId,
                            Next_Stage__c = md.Next_Stage__c != null?md.Next_Stage__c:'',
                            Next_Stage_Date__c = md.Next_Date_Required__c == true?Date.today().addDays(30):null
                        )
                                    ); 
                    }
                    
                    
                    
                    if (md.Termination_Status__c != null) {
                        tnToUpdate.add(new Termination_Notices__c(
                            Id = oldMs.Termination_Notice__c,
                            Termination_Status__c = md.Termination_Status__c
                        ));
                    }
                    
                    Id currentNoticeInBatch = oldMs.Termination_Notice__c;
                    Id cuId = oldMs.Termination_Notice__r.Customer_Unit__c;
                    if (latestNoticeMap.containsKey(cuId) && latestNoticeMap.get(cuId) == currentNoticeInBatch) {
                        system.debug('same notice milestone update');
                    if (cuId != null && md.Termination_Status__c != null) {
                        cuToUpdate.add(new Customer_Unit__c(
                            Id = cuId,
                            Termination_Status__c = md.Termination_Status__c,
                            Termination_Active__c =  md.Next_Stage__c != null?true:false
                        ));
                    }
                }
                    else {
                        System.debug('Skipping Unit Status update: Milestone belongs to an older Notice.');
                    }
                    
                }          
                
                else { //if no delivery or public announcemnt found, only update error message
                    oldMs.Reason_for_Milestone_Restriction__c = 'Movement to the Delivered / Announced stage is restricted. Please upload a "Delivery Proof" or "Public Proof" document under the related Termination Notice before completing this milestone';
                    toUpdate.add(oldMs);
                }
                
            }
            
            
            
            
            system.debug('md not null toUpdate ' + toUpdate);
            system.debug('md not null toInsert ' + toInsert);
            system.debug('md not null tnToUpdate ' + tnToUpdate + 'currr '+ cuToUpdate);
            
            
            
            
            if (!toUpdate.isEmpty()) {
                handleSaveResults(Database.update(toUpdate, false), 'Update Milestones');
               
                
            } 
            
            if (!toInsert.isEmpty()) {
                
               handleSaveResults(Database.insert(toInsert, false), 'Insert Milestones');
                
            } 
            
            if (!tnToUpdate.isEmpty()) {
                
              
                handleSaveResults(Database.update(tnToUpdate, false), 'Updating Notices');
                
            } 
            
            if (!cuToUpdate.isEmpty()) {
                
               handleSaveResults(Database.update(cuToUpdate, false), 'Updating customer units');
                
            } 
            
            
            if (!sbToUpdateMap.isEmpty()) {
               
                handleSaveResults(Database.update(sbToUpdateMap.values(), false), 'Updating salesbookings');
            }
            
            
            
            
        } catch (Exception e) {
            //System.debug(LoggingLevel.ERROR, 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString());
            // Optionally, add error logging or send email notification here
            string error = 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString()+e.getLineNumber();
            // system.debug(LoggingLevel.DEBUG, error); 
            Exception__c excepRec = new Exception__c();
            excepRec.Class_Name__c='TerminationMilestoneProgressBatch';
            excepRec.Method_Name__c='execute';
            excepRec.Message__c = error;
            insert excepRec;
            
        } finally {
            // --- Crucial: Reset the flag after DML is complete, even if an error occurred ---
            TriggerContext.isRunningBatchProcess = false;
        }
    }
    
    global void finish(Database.BatchableContext bc) {}
    
    private static void handleSaveResults(Database.SaveResult[] results, String methodName) {
    List<Exception__c> errorLogs = new List<Exception__c>();
    for (Database.SaveResult sr : results) {
        if (!sr.isSuccess()) {
            for(Database.Error err : sr.getErrors()) {
                errorLogs.add(new Exception__c(
                    Class_Name__c = 'TerminationMilestoneProgressBatch',
                    Method_Name__c = methodName,
                    Message__c = 'Fields: ' + err.getFields() + ' | Message: ' + err.getMessage()
                ));
            }
        }
    }
    if (!errorLogs.isEmpty()) insert errorLogs;
}
    
    global void execute(SchedulableContext sc) {
        TerminationMilestoneProgressBatch batchJob = new TerminationMilestoneProgressBatch();
        Database.executeBatch(batchJob, 10);
        System.debug(LoggingLevel.INFO, 'TerminationMilestoneProgressBatch scheduled job started at: ' + DateTime.now());
    }
}