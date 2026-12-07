public  class Collection_CallingListTriggerHandler {
    private static Id collectionRecordTypeId = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByName()
        .get('Collection_List')?.getRecordTypeId();
    
    private static Id terminationCaseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName()
        .get('Termination')?.getRecordTypeId();
    
    private static Id CollectionIdtask = Schema.SObjectType.Task.getRecordTypeInfosByName().get('Collection').getRecordTypeId(); 
    
    public void validateCallOutcome(List<Calling_List__c> newRecords ,Map<Id, Calling_List__c> oldMap) {
        for(Calling_List__c cl : newRecords) {
            
            
            // Only process Collection_List record type
            if(cl.RecordTypeId != collectionRecordTypeId) continue;
            
            Calling_List__c oldcl
                = (oldMap != null && oldMap.containsKey(cl.Id)) ? oldMap.get(cl.Id) : null;
            
            // if(cl.Call_Outcome__c != null && oldcl?.Call_Outcome__c != null && cl.Call_Outcome__c != 'Paid' &&  cl.Call_Outcome__c != 'Terminated' && cl.Call_Outcome__c != oldcl.Call_Outcome__c ){
            //     cl.Call_Outcome__c.addError('Please Complete Prior Task');
            // } // commented this logic as it is blocking for some cases in prod. Need to do evaulation
            
            // Validate Promise to Pay date
            if(cl.Sub_Outcome__c == 'Promise to Pay' && cl.Promise_to_pay_date__c == null) {
                cl.Promise_to_pay_date__c.addError('Promise to Pay Date is mandatory when Call Outcome is Promise to Pay');
            }
            
            // Validate Callback Request date
            if(cl.Sub_Outcome__c == 'Call Back Requested' && cl.Call_Back_Date__c == null) {
                cl.Call_Back_Date__c.addError('Call Back Date is mandatory when Call Outcome is Callback Request');
            }
        }
    }
    
    public void handleCallOutcomeUpdate(List<Calling_List__c> newRecords, Map<Id, Calling_List__c> oldMap) {
        List<Task> tasksToUpdate = new List<Task>();
        List<Task> tasksToCreate = new List<Task>();
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        List<Case> casesToCreate = new List<Case>();
        List<Calling_List__c> callingListsToUpdate = new List<Calling_List__c>();
        
        // Query existing tasks to close
        Set<Id> callingListIds = new Set<Id>();
        for(Calling_List__c cl : newRecords) {
            if(cl.RecordTypeId == collectionRecordTypeId && 
               cl.Call_Outcome__c != oldMap.get(cl.Id).Call_Outcome__c) {
                   callingListIds.add(cl.Id);
               }
        }
        
        List<Task> existingTasks = [
            SELECT Id, Status, WhatId 
            FROM Task 
            WHERE WhatId IN :callingListIds 
            AND Subject LIKE 'Update Call Outcome%'
            AND Status != 'Completed'
        ];
        
        // Create map for easier access
        Map<Id, Task> callingListToTaskMap = new Map<Id, Task>();
        for(Task t : existingTasks) {
            callingListToTaskMap.put(t.WhatId, t);
        }
        
        Map<Id,Decimal> mapCuIDsViaOverdue = new Map<Id,Decimal>();
        
        for(Calling_List__c cl : newRecords) {
            if(cl.RecordTypeId != collectionRecordTypeId ) continue;
            
            // Handle Termination Case Creation
            if(cl.Marked_for_Termination__c == true && 
               (oldMap.get(cl.Id).Marked_for_Termination__c == false || oldMap.get(cl.Id).Marked_for_Termination__c == null)) {
                   
                   List<Group> lstGroup =  [Select Id from Group where type='Queue' and Name='Termination Queue'] ;
                   List<Customer_Unit__c> lstCU = [Select id,Project__r.Completion__c from Customer_Unit__c WHERE id =: cl.Customer_Unit__c];
                   // Create Termination Case
                   if(lstCU.size()>0 && lstCU[0].Project__r.Completion__c != null && lstCU[0].Project__r.Completion__c > 20.00){
                       Case terminationCase = new Case(
                           RecordTypeId = terminationCaseRecordTypeId,
                           Status = 'Payment Reminder sent',
                           Description = 'Termination case created from Collection process for unit ',
                           AccountId = cl.Account__c,
                           Existing_Customer_Unit__c = cl.Customer_Unit__c,
                           Sales_Booking__c = cl.Sales_Booking__c,
                           Calling_List__c = cl.Id,
                           Origin = 'Salesforce',
                           OwnerId = lstGroup[0].Id                    
                       );
                       casesToCreate.add(terminationCase);
                       
                       // Update Customer Unit Subject = 'Unit Termination - ' + clWithDetails.Customer_Unit__r.Name,Origin = 'Collection',
                       unitsToUpdate.add(new Customer_Unit__c(
                           Id = cl.Customer_Unit__c,
                           Marked_for_Termination__c = true
                           
                       ));
                       
                       System.debug('unitsToUpdate=='+unitsToUpdate);
                       mapCuIDsViaOverdue.put( cl.Customer_Unit__c,cl.Overdue_Amount__c);
                   }
                   
               }
            
            if(cl.AWB_Details__c != null && 
               oldMap.get(cl.Id).AWB_Details__c == null) {
                   
                   unitsToUpdate.add(new Customer_Unit__c(
                       Id = cl.Customer_Unit__c,
                       Marked_for_Termination__c = true,
                       status__c = 'DTN Dispatched'
                   ));
               }
            
            
            
            
            Task existingTask = callingListToTaskMap.get(cl.Id);
            if(existingTask != null) {
                existingTask.Status = 'Completed';
                tasksToUpdate.add(existingTask);
            }
            
            if(cl.Sub_Outcome__c != oldMap.get(cl.Id).Sub_Outcome__c){        
                // Create Default Notice task for Refuse to Pay
                if(cl.Sub_Outcome__c == 'Refuse to Pay') {
                    Customer_Unit__c objCu = [Select Id , status__c from Customer_Unit__c where Id =: cl.Customer_Unit__c LIMIT 1];
                    unitsToUpdate.add(new Customer_Unit__c(
                        Id = cl.Customer_Unit__c,
                        status__c = 'DTN Issued',
                        prior_status__c = objCu.status__c
                    ));
                    // Call the future method
                    sendLoopMessage(cl.Customer_Unit__c);
                    
                    Task defaultNoticeTask = new Task(
                        Assigned_Department__c = 'Collection',
                        OwnerId = cl.OwnerId,
                        recordtypeId =CollectionIdtask,
                        Status = 'Open',
                        Task_Type__c = 'Collection',
                        Subject = 'Send Defaulter Notice - ' + cl.Name,
                        ActivityDate = System.today(),
                        WhatId = cl.Id
                    );
                    tasksToCreate.add(defaultNoticeTask);
                }
                
                if(cl.Sub_Outcome__c == 'Wrong Number') {
                    List<Group> lstGroup =  [Select Id from Group where type='Queue' and Name='CRM Sales Admin Queue'] ;
                    Task callbackTask = new Task(
                        Assigned_Department__c = 'Collection',
                        OwnerId = lstGroup[0].Id,
                        recordtypeId =CollectionIdtask,
                        Status = 'Open',
                        Task_Type__c = 'Collection',
                        Subject = 'Please update contact detais for customer - ' + cl.Name,
                        ActivityDate = System.today(),
                        WhatId = cl.Id
                    );
                    tasksToCreate.add(callbackTask);
                }
                
                // Create Callback task if Callback Request
                if(cl.Sub_Outcome__c == 'Call Back Requested' && cl.Call_Back_Date__c != null ) {
                    Task callbackTask = new Task(
                        Assigned_Department__c = 'Collection',
                        OwnerId = cl.OwnerId,
                        recordtypeId =CollectionIdtask,
                        Status = 'Open',
                        Task_Type__c = 'Collection',
                        Subject = 'Callback Required - ' + cl.Name,
                        ActivityDate = date.valueOf(cl.Call_Back_Date__c),
                        WhatId = cl.Id
                    );
                    tasksToCreate.add(callbackTask);
                }
                
                
                
                // Create Promise to Pay follow-up task
                if(cl.Sub_Outcome__c == 'Promise to Pay'  && cl.Promise_to_pay_date__c != null  ) {
                    Task promiseTask = new Task(
                        Assigned_Department__c = 'Collection',
                        OwnerId = cl.OwnerId,
                        Status = 'Open',
                        recordtypeId =CollectionIdtask,
                        Task_Type__c = 'Collection',
                        Subject = 'Follow up on Promise to Pay - ' + cl.Name,
                        ActivityDate =  date.valueOf(cl.Promise_to_pay_date__c),
                        WhatId = cl.Id
                        
                    );
                    tasksToCreate.add(promiseTask);
                }
            }
        }
        
        // Update existing tasks
        if(!tasksToUpdate.isEmpty()) {
            update tasksToUpdate;
        }
        
        // Create new tasks
        if(!tasksToCreate.isEmpty()) {
            insert tasksToCreate;
        }
        
        if(!unitsToUpdate.isEmpty()) {
            update unitsToUpdate;
            System.debug('unitsToUpdate=='+unitsToUpdate);
        }
        
        if(!casesToCreate.isEmpty()) {
            insert casesToCreate;
            
            // Update Calling Lists with Case references
            for(Case c : casesToCreate) {
                callingListsToUpdate.add(new Calling_List__c(
                    Id = c.Calling_List__c,
                    Case__c = c.Id
                ));
            }
            List<Case> casesToUpdate = [Select Id, CaseNumber , Subject From Case Where Id in :casesToCreate];
            for(Case objcase : casesToCreate) {
                objcase.Subject = 'Terminatation : '+case.CaseNumber;
            }
            
            if(!casesToUpdate.isEmpty()) {
                update casesToUpdate;
            }
            
            if(!callingListsToUpdate.isEmpty()) {
                update callingListsToUpdate;
            }
        }
        
        if(!mapCuIDsViaOverdue.isEmpty()){
            PaymentNoticeEmailSender.sendPaymentNoticeEmails(mapCuIDsViaOverdue);
        }
    }
    
    @future(callout=true)
    public static void sendLoopMessage(Id customerUnitId) {
        try {
            // Get current user's session ID
            //String sessionId = UserInfo.getSessionId();
            
            SFIntegration_User_Detail__mdt sfUserDetails = [Select Id, Label, Username__c, Password__c, DeveloperName from SFIntegration_User_Detail__mdt where DeveloperName = 'AdminLogin' LIMIT 1];
            string username = sfUserDetails.Username__c;
            string password = sfUserDetails.Password__c;   
            string sessionId = CreateDrawloopDoc.getSessionId(username,password);
            
            // Initialize Loop Message
            Loop.loopMessage lm = new Loop.loopMessage();
            lm.sessionId = sessionId;
            
            // Add request with proper configuration
            lm.requests.add(new Loop.loopMessage.loopMessageRequest(
                customerUnitId,
                'a0pdx000000CUojAAG',  // Consider moving to Custom Setting/Metadata
                new Map<String, String> { 
                    'deploy' => 'a0ndx000000R4U9AAK'  // Consider moving to Custom Setting/Metadata
                        }
            ));
            
            // Send the request
            lm.sendAllRequests();
        } catch(Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error sending Loop Message: ' + e.getMessage());
            // Consider proper error handling here
        }
    }
    
    Public void maskPhoneNumbersOnInsert(List<Calling_List__c> newCallingList){
        CTI_PhoneMaskingHelper.processRecords(newCallingList, null, 'Calling_List__c');
    }
    
    Public void maskPhoneNumbersOnUpdate(List<Calling_List__c> updatedCallingList, Map<Id, Calling_List__c> oldCallingListMap){
        CTI_PhoneMaskingHelper.processRecords(updatedCallingList, oldCallingListMap, 'Calling_List__c');
    } 
    
    public void handleDueAmountZeroedOut(List<Calling_List__c> newList, Map<Id, Calling_List__c> oldMap) {
        
        List<Calling_List__c> recordsToProcess = new List<Calling_List__c>();
        
        Map<String, Schema.RecordTypeInfo> rtInfoMap = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByDeveloperName();
        
        if (!rtInfoMap.containsKey('Collection_List')) {
            return;
        }
        
        for (Calling_List__c newRecord : newList) {
            
            
    
    Id collectionListRTId = rtInfoMap.get('Collection_List').getRecordTypeId();
            Calling_List__c oldRecord = oldMap.get(newRecord.Id);
            
            if (newRecord.RecordTypeId != collectionListRTId) {
                continue;
            }
            
            Boolean currentMonthDueZeroed =
                (newRecord.Current_Month_Due__c == null || newRecord.Current_Month_Due__c == 0) &&
                (oldRecord.Current_Month_Due__c != null && oldRecord.Current_Month_Due__c != 0);
            
            Boolean balanceDueZeroed =
                (newRecord.Balance_Due_Collection_Property__c == null || newRecord.Balance_Due_Collection_Property__c == 0) &&
                (oldRecord.Balance_Due_Collection_Property__c != null && oldRecord.Balance_Due_Collection_Property__c != 0);
            
            if (!currentMonthDueZeroed && !balanceDueZeroed) {
                continue;
            }
            
            Boolean processRobo = newRecord.Campaign_Status_Robo__c != 'Campaign Completed' 
                && String.isNotBlank(newRecord.Campaign_Batch_Robo__c);
            Boolean processPreview = newRecord.Campaign_Status_Preview__c != 'Campaign Completed' 
                && String.isNotBlank(newRecord.Campaign_Batch_Preview__c);
            
            if (!processRobo && !processPreview) {
                continue;
            }
            
            recordsToProcess.add(newRecord);
        }
        
        if (recordsToProcess.isEmpty()) {
            return;
        }
        
        Map<String, Map<String, String>> callingListIdToRequestData = new Map<String, Map<String, String>>();
        Set<String> campaignNamesSet = new Set<String>();
        
        for (Calling_List__c record : recordsToProcess) {
            String callingListId = record.Id;
            
            if (record.Campaign_Status_Robo__c != 'Campaign Completed' && String.isNotBlank(record.Campaign_Batch_Robo__c)) {
                String cleanedName = stripDateFromBatchName(record.Campaign_Batch_Robo__c);
                if (String.isNotBlank(cleanedName)) {
                    campaignNamesSet.add(cleanedName);
                    String key = callingListId + '_Robo';
                    callingListIdToRequestData.put(key, new Map<String, String>{
                        'callingListId' => callingListId,
                            'campaignName'  => cleanedName,
                            'campaignType'  => 'Robo'
                            });
                }
            }
            
            if (record.Campaign_Status_Preview__c != 'Campaign Completed' && String.isNotBlank(record.Campaign_Batch_Preview__c)) {
                String cleanedName = stripDateFromBatchName(record.Campaign_Batch_Preview__c);
                if (String.isNotBlank(cleanedName)) {
                    campaignNamesSet.add(cleanedName);
                    String key = callingListId + '_Preview';
                    callingListIdToRequestData.put(key, new Map<String, String>{
                        'callingListId' => callingListId,
                            'campaignName'  => cleanedName,
                            'campaignType'  => 'Preview'
                            });
                }
            }
        }
        
        if (callingListIdToRequestData.isEmpty() || campaignNamesSet.isEmpty()) {
            return;
        }
        
        List<Campaign_Details__c> campaignDetails = [SELECT Campaign_Name__c, Contact_List_Id__c
                                                     FROM Campaign_Details__c
                                                     WHERE Campaign_Name__c IN :campaignNamesSet
                                                     AND Contact_List_Id__c != null];
        
        if (campaignDetails.isEmpty()) {
            return;
        }
        
        Map<String, String> contactListIdByCampaignName = new Map<String, String>();
        for (Campaign_Details__c detail : campaignDetails) {
            contactListIdByCampaignName.put(detail.Campaign_Name__c, detail.Contact_List_Id__c);
        }
        
        Map<String, Map<String, String>> finalRequestData = new Map<String, Map<String, String>>();
        for (String key : callingListIdToRequestData.keySet()) {
            Map<String, String> requestData = callingListIdToRequestData.get(key);
            String campaignName  = requestData.get('campaignName');
            String contactListId = contactListIdByCampaignName.get(campaignName);
            
            if (String.isNotBlank(contactListId)) {
                requestData.put('contactListId', contactListId);
                finalRequestData.put(key, requestData);
            }
        }
        
        if (finalRequestData.isEmpty()) {
            return;
        }
        
        Map<Id, Calling_List__c> recordsToUpdateNow = new Map<Id, Calling_List__c>();
        
        for (Map<String, String> requestData : finalRequestData.values()) {
            Id callingListId    = Id.valueOf(requestData.get('callingListId'));
            String campaignType = requestData.get('campaignType');
            
            if (!recordsToUpdateNow.containsKey(callingListId)) {
                recordsToUpdateNow.put(callingListId, new Calling_List__c(Id = callingListId));
            }
            
            if (campaignType == 'Robo') {
                recordsToUpdateNow.get(callingListId).Campaign_Status_Robo__c = 'Contact Deletion Initiated';
            } else if (campaignType == 'Preview') {
                recordsToUpdateNow.get(callingListId).Campaign_Status_Preview__c = 'Contact Deletion Initiated';
            }
        }
        
        if (!recordsToUpdateNow.isEmpty()) {
            update recordsToUpdateNow.values();
        }
        
        System.enqueueJob(new CallingListDeleteContactsJob(finalRequestData));
    }
    
    public String stripDateFromBatchName(String batchName) {
        if (String.isBlank(batchName)) {
            return null;
        }
        String trimmed = batchName.trim();
        List<String> parts = trimmed.split(' ');
        
        if (parts.size() < 2) {
            return trimmed;
        }
        
        String lastPart = parts[parts.size() - 1];
        
        if (lastPart.contains('/')) {
            parts.remove(parts.size() - 1);
            return String.join(parts, ' ').trim();
        }
        
        return trimmed;
    }
    
}