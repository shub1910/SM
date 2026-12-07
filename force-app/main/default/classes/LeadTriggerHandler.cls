/******************************************************************************************************************************
* Classname        : LeadTrigger
* TestClasses      :
* Author           : deepak.patil@dxfuturetech.com
* ==================================================================================================================
* ver      Date            Author              Description
* 1.0      02-Sep-2024     Arundhati           Class Creation and Added the logic for duplicate identification
* 1.1      02-sep-2024     Deepak              Added logic to call LoadBalancing and Round Robin lead assignment
* 1.2      04-Sep-2024     Arundhati           Added Logic for Lead Re-Inquiry
* 2.1      23-Sep-2024     Arundhati           Added Logic for Assigning date to Assigned_Date__c field
* 2.2      08-Oct-2024     Ravi Reddy          Added a selfLookup for duplicate Leads
* 2.2      10-Oct-2024     Ravi Reddy          Added logic for the Lead Assignment with Roster Availability
* 2.3      22-Apr-2025    Arundhati           Added a Logic to Create Saleslead o update of TeleSales Record Type Lead
* 2.4    27-Mar-2026     Prajwal             Added logic to obtain masked phone numbers from Boomi during record creation and updates.
*******************************************************************************************************************************/

public Without sharing class LeadTriggerHandler {
    
    @testvisible private static Boolean hasAlreadyRun = false; 
    @testVisible private static Boolean isTriggerActive = false;
    @testVisible public static Boolean bypassTrigger = System.Label.Bypass_Lead_Trigger == 'true' || getCurrentUserBypassFlag();
    @testVisible public static Boolean bypassLoadBalancing = false;
    @testVisible public static Boolean userBypassFlag;
    
    public static Boolean getCurrentUserBypassFlag() {
        if (userBypassFlag == null) {
            userBypassFlag = [SELECT Bypass_Process__c FROM User WHERE Id = :UserInfo.getUserId()].Bypass_Process__c;
        }
        return userBypassFlag;
    }
    
    public static void setDefaultValues(List<Lead> leadList) {
        if (leadList.isEmpty()) return;
        if (isTriggerActive || bypassTrigger) return;
        
        User currentUser = [SELECT Catogory__c FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        for (Lead ld :leadList) {
            if (String.isNotEmpty(currentUser.Catogory__c)) {
                ld.Sales_Category__c = currentUser.Catogory__c;
            }
            ld.Last_Activity_Date_Time__c = System.now(); 
            if(ld.RecordTypeId != null){        
                ld.Record_Type__c = getRecordTypeDevName(ld.recordtypeId, Lead.SObjectType);
            }
        }
    }
    
    //methood to set initiated by pv -  DXFT
    public static void setInitiatedPV(List<Lead> leadList) {
        Set<Id> createdByIds = new Set<Id>();
        Map<Id, User> userMap = new Map<Id, User>();
        
        for (Lead ld : leadList) {
            if(ld.CreatedById != null) createdByIds.add(ld.CreatedById);
        }
        
        if(!createdByIds.isEmpty()) {
            userMap = new Map<Id, User>([
                SELECT Id, Profile.Name 
                FROM User 
                WHERE Id IN :createdByIds
            ]);
        }
        
        for (Lead ld : leadList) {
            if(userMap.containsKey(ld.CreatedById) && 
               userMap.get(ld.CreatedById).Profile.Name == 'Promotion Venue') {
                   ld.Initiated_By_PV__c = ld.CreatedById;
               }
        }
    }
    
    
    public static void setDefaultValuesBeforeUpdate(List<Lead> updatedLeads, Map<Id, Lead> oldMap) {
        if (updatedLeads.isEmpty()) return;
        
        Set<Id> newOwnerIds = new Set<Id>();
        
        for (Lead ld : updatedLeads) {
            Lead oldLead = oldMap.get(ld.Id);
            if (oldLead == null) continue;
            
            if (oldLead.OwnerId != ld.OwnerId && ld.OwnerId != null) {
                newOwnerIds.add(ld.OwnerId);
            }
        }
        
        Map<Id, User> ownerCategoryMap = new Map<Id, User>();
        if (!newOwnerIds.isEmpty()) {
            ownerCategoryMap = new Map<Id, User>(
                [SELECT Id, Catogory__c FROM User WHERE Id IN :newOwnerIds]
            );
        }
        
        for (Lead ld : updatedLeads) {
            Lead oldLead = oldMap.get(ld.Id);
            if (oldLead == null) continue;
            
            if (ld.RecordTypeId != null && oldLead.RecordTypeId != ld.RecordTypeId) {
                ld.Record_Type__c = getRecordTypeDevName(ld.RecordTypeId, Lead.sObjectType);
            }
            
            if (oldLead.OwnerId != ld.OwnerId && ld.OwnerId != null) {
                User newOwner = ownerCategoryMap.get(ld.OwnerId);
                if (newOwner != null && String.isNotEmpty(newOwner.Catogory__c)) {
                    ld.Sales_Category__c = newOwner.Catogory__c;
                }
            }
        }
    }
    
    
    
    public static void sendLeadsToRR(List<Lead> newLeads ,Map<Id,Lead> leadOldMap,Boolean IsUpdate) {
        if(hasAlreadyRun && IsUpdate) return;
        hasAlreadyRun = true;
        List<Lead> leadToAssign = new List<Lead>();
        List<ID> leadToAssignFuture = new List<Id>();
        
        Id tsaLeadRecordTypeId = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get('Telesales_Leads').getRecordTypeId();
        Id pvLeadRecordTypeId = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get('PV_Leads').getRecordTypeId();
        for (Lead ld : newLeads) {
            Lead oldLead;
            if(IsUpdate) {
                oldLead = leadOldMap.get(ld.Id); 
            }
            
            if ((!IsUpdate && ld.TeleSalesLead__c != null && !ld.RR_Assigned__c && ld.IsTSAtoPcConverted__c == true)) {
                leadToAssign.add(ld);
                continue;
            }
            
            if (IsUpdate && oldLead != null && oldLead.RecordTypeId == pvLeadRecordTypeId && ld.RecordTypeId == tsaLeadRecordTypeId ) {
                leadToAssign.add(ld);
                continue;
            }
            
            if(!IsUpdate && ( ld.Is_Web_to_Lead__c || ld.LeadSource =='Website')){
                leadToAssignFuture.add(ld.Id);
                continue;
            }
            
            
            if(!IsUpdate && LeadQueryUtilDirectSales.RR_LEAD_SOURCE.contains(ld.LeadSource)){
                leadToAssign.add(ld);
                continue;
            }
            
        }
        
        if(!leadToAssignFuture.isEmpty()) {
            callfutureRR(leadToAssignFuture);
        }
        
        if(!leadToAssign.isEmpty()) {
            performLoadBalancedAndRRAssignment(leadToAssign,null);
        }    
    }
    
    
    
    public static void retainOldOwnerReadAccess(List<Lead> updatedLeads, Map<Id, Lead> oldMap) {
        List<Id> leadIds = new List<Id>();
        for (Lead ld : updatedLeads) {
            Lead oldLead = oldMap.get(ld.Id);
            
            if (oldLead != null && ld.RecordTypeId != null && ld.Initiated_By_PV__c != null && oldLead.Record_type__c == 'PV_leads' && oldLead.RecordTypeId != ld.RecordTypeId && ld.Status == 'Qualified') {
                leadIds.add(ld.Id);
            }
        }
        if(!leadIds.isEmpty()) {
            retainOldOwnerReadAccessFuture(leadIds);
        }
    }
    
    
    @future
    public static void retainOldOwnerReadAccessFuture(List<Id> leadIds) {
        List<Lead> leads = [SELECT Id, Initiated_By_PV__c FROM Lead WHERE Id IN :leadIds];
        List<LeadShare> leadSharesToInsert = new List<LeadShare>();
        
        for (Lead ld : leads) {
            LeadShare ls = new LeadShare();
            ls.LeadId = ld.Id;
            ls.UserOrGroupId = ld.Initiated_By_PV__c; 
            ls.LeadAccessLevel = 'Read';
            ls.RowCause = Schema.LeadShare.RowCause.Manual;
            leadSharesToInsert.add(ls);
        }
        
        try {
            if (!leadSharesToInsert.isEmpty()) {
                insert leadSharesToInsert;
            }  
        } catch (Exception e) {
            System.debug('Exception: ' + e.getMessage());
        }
    }
    
    
    
    public static String getRecordTypeDevName(Id recordTypeId, Schema.SObjectType sObjType) {
        return sObjType.getDescribe().getRecordTypeInfosById().get(recordTypeId).getDeveloperName();
    }
    
    
    
    
    // v1.1 Changes start here
    public static void performLoadBalancedAndRRAssignment (List<Lead> leadList, Map<Id, Lead> leadMapFromTrigger) {
        
        if (leadList.isEmpty()) return;
        if (isTriggerActive || bypassTrigger) return;
        
        try {
            Map<String, set<Id>> queueWithLeadIdSet = new Map<String, Set<Id>> ();
            Map<String, Set<Id>> queueWithMembersMap = new Map<String, Set<Id>> ();
            Set<Id> userIds = new Set<Id> ();
            
            queueWithLeadIdSet = LeadAssignmentService.assignLeadsToQueue(leadList);
            System.debug('queueWithLeadIdSet ==>'+ JSON.serialize(queueWithLeadIdSet));
            
            Set<String> asgnmntPoolNameSet = new Set<String> (queueWithLeadIdSet.keySet()) ;
            asgnmntPoolNameSet.add('Default_Queue');
            
            System.debug('asgnmntPoolNameSet ==>'+asgnmntPoolNameSet);
            
            Set<Id> unavailableUserId = new Set<Id>();
            
            Date today = Date.today();
            String currentMonth = String.valueOf(today.month());
            String currentDay =  String.valueOf(today.day());
            
            List<Roster__c> rosterList = [ SELECT Id, User__c  FROM Roster__c  WHERE (Status__c = 'Active' AND (Month__c = :currentMonth AND Leave_Days__c INCLUDES (:currentDay))) ];
            System.debug('rosterList ==>'+ JSON.serialize(rosterList));
            for(Roster__c rs : rosterList ){
                unavailableUserId.add(rs.User__c);
            }
            System.debug('unavailableUserId ==>'+ JSON.serialize(unavailableUserId));
            
            Set<Id> defaultLead = new Set<Id>();
            String defaultQueue =[SELECT Id,DeveloperName FROM Group where DeveloperName = :LeadQueryUtilDirectSales.DEFAULT_QUEUE Limit 1].Id;
            
            for (Lead lead : leadList) {
                if (lead.OwnerId == defaultQueue) {
                    defaultLead.add(lead.Id);
                }
            }
            
            List <GroupMember> groupMembers = new List <GroupMember> ();
            List <GroupMember> defaultMembers = new List <GroupMember> ();
            
            if(isTodayWithinBusinessHours()){
                groupMembers = [SELECT Id, Group.DeveloperName, UserOrGroupId FROM GroupMember WHERE Group.DeveloperName IN:asgnmntPoolNameSet AND UserOrGroupId NOT IN :unavailableUserId AND UserOrGroup.IsActive = True];
            }
            
            System.debug('groupMembers ==>'+ JSON.serialize(groupMembers));
            
            for(GroupMember gpm :groupMembers) {
                userIds.add(gpm.UserOrGroupId);
                if(!queueWithMembersMap.containsKey(gpm.Group.DeveloperName)) {
                    queueWithMembersMap.put(gpm.Group.DeveloperName, new Set<Id>());
                }
                queueWithMembersMap.get(gpm.Group.DeveloperName).add(gpm.UserOrGroupId);
            }
            System.debug('queueWithMembersMap ==>'+ JSON.serialize(queueWithMembersMap));
            
            
            // --- NEW LOGIC: Move leads from queues with no available members to Default_Queue ---
            if(!queueWithLeadIdSet.containsKey('Default_Queue')) {
                queueWithLeadIdSet.put('Default_Queue', new Set<Id>());
            }
            
            for(String queueId : new List<String>(queueWithLeadIdSet.keySet())) {
                if(queueId == 'Default_Queue') continue;
                
                Set<Id> leadIds = queueWithLeadIdSet.get(queueId);
                
                if((!queueWithMembersMap.containsKey(queueId)) || queueWithMembersMap.get(queueId).isEmpty()) {
                    queueWithLeadIdSet.get('Default_Queue').addAll(leadIds);
                    queueWithMembersMap.remove(queueId);
                    queueWithLeadIdSet.remove(queueId);
                }
            }
            
            System.debug('queueWithLeadIdSet ==>'+ JSON.serialize(queueWithLeadIdSet));
            for (String key : new List<String>(queueWithLeadIdSet.keySet())) {
                if (queueWithLeadIdSet.get(key).isEmpty()) {
                    queueWithLeadIdSet.remove(key);
                }
            }
            Map<Id, Integer> allLeadCountMap = new Map<Id, Integer>();
            if (!userIds.isEmpty()) {
                List<AggregateResult> results = [SELECT OwnerId, COUNT(Id) recordCount FROM Lead WHERE OwnerId IN :userIds AND (CreatedDate = TODAY OR Assigned_Date__c = TODAY) GROUP BY OwnerId];
                for (AggregateResult ar : results) {
                    allLeadCountMap.put((Id)ar.get('OwnerId'), (Integer)ar.get('recordCount'));
                }
            }
            
            Map<String, Map<Id, Integer>> queueWithLeadCountMap = new Map<String, Map<Id, Integer>>();
            for (String queueName : queueWithMembersMap.keySet()) {
                Map<Id, Integer> userCountMap = new Map<Id, Integer>();
                for (Id memberId : queueWithMembersMap.get(queueName)) {
                    Integer count = allLeadCountMap.containsKey(memberId) ? allLeadCountMap.get(memberId) : 0;
                    userCountMap.put(memberId, count);
                }
                queueWithLeadCountMap.put(queueName, userCountMap);
            }
            List<Lead> leadToUpdate = new List<Lead> ();
            for(String queueId :queueWithLeadIdSet.keySet()) {
                if(queueWithMembersMap.get(queueId) != null && !queueWithMembersMap.get(queueId).isEmpty() && !queueWithLeadIdSet.get(queueId).isEmpty() && !queueWithMembersMap.isEmpty() &&  queueWithMembersMap.get(queueId).size() > 1) {
                    List<Id> leadIdList = new List<Id>(queueWithLeadIdSet.get(queueId));
                    List<Id> leadOwnerIdList = new List<Id> (queueWithMembersMap.get(queueId)) ;
                    List<lead> leadListToUpdate = new List<Lead> ();
                    if(bypassLoadBalancing) {
                        LeadAssignmentController.byPassLoadBalanceByCode = true;
                    }
                    Map<Id, Integer> leadCountMapForQueue = queueWithLeadCountMap.get(queueId);
                    leadListToUpdate = LeadAssignmentController.assignLeads(leadIdList, leadOwnerIdList, leadCountMapForQueue, leadMapFromTrigger);
                    if(!leadListToUpdate.isEmpty()) {
                        leadToUpdate.addAll(leadListToUpdate);
                    }
                } else if(queueWithMembersMap.get(queueId) != null &&  !queueWithMembersMap.isEmpty() && queueWithMembersMap.get(queueId).size() == 1 && !queueWithLeadIdSet.get(queueId).isEmpty()) {
                    System.debug('Queue has only 1 Member ==>');
                    for(String leadId :queueWithLeadIdSet.get(queueId)) {
                        Lead newLead = new Lead();
                        newLead.Id = leadId;
                        newLead.OwnerId = new List<Id>(queueWithMembersMap.get(queueId))[0];
                        newlead.RR_Assigned__c = true;
                        newLead.Assigned_Date__c = System.now();
                        newLead.Last_Activity_Date_Time__c = System.now();
                        leadToUpdate.add(newLead);
                    }
                } else if(queueWithMembersMap.get(queueId) == null || (queueWithMembersMap.isEmpty() && !queueWithLeadIdSet.get(queueId).isEmpty()) ) {
                    for(String leadId :queueWithLeadIdSet.get(queueId)) {
                        Lead newLead = new Lead();
                        newLead.Id = leadId;
                        newLead.OwnerId = defaultQueue;
                        
                        if(!defaultLead.contains(leadId)) {
                            leadToUpdate.add(newLead);
                        }
                    }
                }
                else {
                    System.debug('Queue Id have no Members or Leads ==>'+ queueId);
                }
            }
            
            System.debug('leadToUpdate ==>'+ JSON.serialize(leadToUpdate));
            if(!leadToUpdate.isEmpty()) {
                Database.SaveResult[] updateResults = Database.update(leadToUpdate, false);
                Map<Id, List<Database.Error>> errorResultsMap = new Map<Id, List<Database.Error>>();
                for (Database.SaveResult sr :updateResults) {
                    if (sr.isSuccess()) {
                        System.debug('Successfully updated record with ID: ');
                    } else {
                        for (Database.Error err : sr.getErrors()) {
                            errorResultsMap.put(sr.getId(), sr.getErrors());
                            try {
                                Logger.exceptionMultipleRecords( errorResultsMap,'Error updating Lead records', 'LeadTriggerHandler','performLoadBalancedAndRRAssignment'  );
                            } catch (Exception e) {
                                System.debug('Exception while logging errors: ' + e.getMessage());
                            }
                        }
                    }
                }
            }
            
            List<Task> openTasks = [SELECT Id, WhoId, Due_Date_Time__c FROM Task WHERE RecordType.Name = 'Lead' AND Status = 'Open'  AND WhoId IN :leadToUpdate];
            
            for(Task t : openTasks){
                t.Status = 'Auto-Closed';
                t.Task_Description__c = 'Task auto closed due to Lead reassignment on '+ System.now().format();
            }
            
            if(!openTasks.isEmpty()){
                Database.SaveResult[] updateResults = Database.update(openTasks, false);
                for (Database.SaveResult sr : updateResults) {
                    if (sr.isSuccess()) {
                        System.debug('Successfully updated Task with ID: ' + sr.getId());
                    } else {
                        for (Database.Error err : sr.getErrors()) {
                            System.debug('Failed to update Task because: ' + err.getMessage());
                        }
                    }
                }
            }
            
            
        } finally {
            isTriggerActive = false;
            LeadAssignmentController.byPassLoadBalanceByCode = false;
            bypassLoadBalancing = false;
        }
    }
    
    public static Boolean isTodayWithinBusinessHours() {
        Id bhId = [SELECT Id FROM BusinessHours WHERE IsActive = true AND Name = 'UAE Business Hours' LIMIT 1].Id;
        
        Datetime startOfDay = Datetime.newInstance(System.today(), Time.newInstance(0, 0, 0, 0));
        Datetime endOfDay   = Datetime.newInstance(System.today(), Time.newInstance(23, 59, 59, 999));
        
        Boolean within = BusinessHours.nextStartDate(bhId, startOfDay) != null 
            && BusinessHours.nextStartDate(bhId, startOfDay) <= endOfDay;
        
        return within;
    }
    
    
    
    
    
    @future
    public static void callfutureRR(List<Id> leadToAssign) {
        List<Lead> leadToAssignR = [SELECT ID,OwnerId,Duplicate_Lead__c,RecordTypeId,Record_Type__c,Preferred_Language__c,Priority__c,LeadSource FROM Lead WHERE ID IN:leadToAssign];
        Id duplicateQueueId = [SELECT Id FROM Group WHERE Type ='Queue' AND DeveloperName =:LeadQueryUtilDirectSales.DUPLICATE_QUEUE LIMIT 1].Id;
        List<Lead> movedToDuplicateQueue =  new List<Lead>();
        List<Lead> movedToRRAssignment =  new List<Lead>();
        for(Lead ld: leadToAssignR) {
            if(ld.Duplicate_Lead__c) {
                system.debug('dupli lead');
                ld.OwnerId = duplicateQueueId;
                movedToDuplicateQueue.add(ld);
            }
            else {
                system.debug('not dupli lead');
                movedToRRAssignment.add(ld);
            }
        }
        
        
        if(!movedToRRAssignment.isEmpty()) {
            performLoadBalancedAndRRAssignment(movedToRRAssignment,null);
            
        }
        if(!movedToDuplicateQueue.isEmpty()) {
            update movedToDuplicateQueue;
        }
    }
    
    public static void createSalesLeadFromTeleSales(list<lead> leadList,Map<Id,Lead> leadOldMap){
        if (leadList.isEmpty()) return;
        if (isTriggerActive || bypassTrigger) return;
        Map<String, Schema.RecordTypeInfo> rtIdMap = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName();
        
        String DirectSalesQUeue =[SELECT Id,DeveloperName FROM Group where DeveloperName = 'Direct_Sales_Queue' Limit 1].Id;
        List<Lead> leadToInsert =new List<Lead>();
        List<LeadShare> leadListtoShare = new List<LeadShare>();
        Map<Id, Id> leadUserId = new Map<Id, Id>();
        for(Lead ld : leadList){
            if(!rtIdMap.isEmpty()){
                if(ld.recordTypeId == rtIdMap.get('Telesales_Leads').getRecordTypeId() && ld.Status != leadOldMap.get(ld.Id).Status && ld.Status=='Qualified'){
                    Lead newSalesLead = ld.clone(false, false);
                    
                    newSalesLead.Id = null;
                    newSalesLead.Status = 'New';
                    newSalesLead.OwnerId = DirectSalesQUeue;
                    newSalesLead.Duplicate_Lead__c = false;
                    newSalesLead.RR_Assigned__c = false;
                    newSalesLead.Last_Activity_Date_Time__c = System.now();
                    newSalesLead.IsTSAtoPcConverted__c = true;
                    newSalesLead.TeleSales_Lead_Agent__c = (ld.OwnerId != null && String.valueOf(ld.OwnerId).startsWith('005')) ? ld.OwnerId : null;
                    
                    if (ld.Company != null) {
                        newSalesLead.RecordTypeId = rtIdMap.get('Business_Lead').getRecordTypeId();
                        newSalesLead.Record_Type__c = 'Business_Lead';
                    } else {
                        newSalesLead.RecordTypeId = rtIdMap.get('Person_Lead').getRecordTypeId();
                        newSalesLead.Record_Type__c = 'Person_Lead';
                    }
                    
                    newSalesLead.TeleSalesLead__c = ld.Id;
                    
                    leadToInsert.add(newSalesLead);
                    
                }
            }
        }
        if(!leadToInsert.isEmpty()){
            insert leadToInsert;
            for(lead ld :leadToInsert){
                if(ld.TeleSales_Lead_Agent__c != null){
                    LeadShare shareRecord = new LeadShare();
                    shareRecord.LeadId = ld.Id; 
                    shareRecord.UserOrGroupId =ld.TeleSales_Lead_Agent__c; 
                    shareRecord.LeadAccessLevel = 'Read';
                    shareRecord.RowCause = Schema.LeadShare.RowCause.Manual;
                    leadListtoShare.add(shareRecord);
                }
            }
        }
        if(!leadListtoShare.isEmpty()){
            insert leadListtoShare;
        } 
    }
    
    Public static void maskPhoneNumbersOnInsert(List<lead> newLeads){
        CTI_PhoneMaskingHelper.processRecords(newLeads, null, 'Lead');
    }
    
    Public static void maskPhoneNumbersOnUpdate(List<Lead> updatedLeads, Map<Id, Lead> oldLeadMap){
        CTI_PhoneMaskingHelper.processRecords(updatedLeads, oldLeadMap, 'Lead');
    }
    
    public static void handleLeadOwnerChanged(List<Lead> newList, Map<Id, Lead> oldMap) {
        Map<Id, String> leadIdToDialerStage = new Map<Id, String>();
        Set<String> campaignNamesSet = new Set<String>();
        
        for (Lead newRecord : newList) {
            Lead oldRecord = oldMap.get(newRecord.Id);
            
            Boolean ownerChanged    = newRecord.OwnerId != oldRecord.OwnerId;
            Boolean statusNotActive = newRecord.Status != 'Active';
            
            if (!ownerChanged || !statusNotActive) {
                continue;
            }
            
            if (String.isBlank(newRecord.Dialer_Stage__c)) {
                continue;
            }
            
            leadIdToDialerStage.put(newRecord.Id, newRecord.Dialer_Stage__c);
            campaignNamesSet.add('Telesales_OB_' + newRecord.Dialer_Stage__c);
        }
        
        if (leadIdToDialerStage.isEmpty()) {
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
        
        Map<Id, Map<String, String>> finalRequestData = new Map<Id, Map<String, String>>();
        
        for (Id leadId : leadIdToDialerStage.keySet()) {
            String dialerStage = leadIdToDialerStage.get(leadId);
            String campaignName = 'Telesales_OB_' + dialerStage;
            String contactListId = contactListIdByCampaignName.get(campaignName);
            
            if (String.isNotBlank(contactListId)) {
                finalRequestData.put(leadId, new Map<String, String>{
                    'contactListId' => contactListId,
                        'campaignName'  => campaignName
                        });
            }
        }
        
        if (finalRequestData.isEmpty()) {
            return;
        }
        system.debug('finalRequestData '+finalRequestData);
        System.enqueueJob(new TelesalesDeletionJob(finalRequestData));
    }
    
    public static void handleCallbackDateChanged(List<Lead> newList, Map<Id, Lead> oldMap) {
        
        Set<Id> leadIdsToProcess = new Set<Id>();
        
        for (Lead newRecord : newList) {
            Lead oldRecord = oldMap.get(newRecord.Id);
            
            Boolean callBackDateChanged = newRecord.Call_Back_Date_Time__c != oldRecord.Call_Back_Date_Time__c;
            
            if (!callBackDateChanged || newRecord.Call_Back_Date_Time__c == null) {
                continue;
            }
            
            leadIdsToProcess.add(newRecord.Id);
        }
        
        if (leadIdsToProcess.isEmpty()) {
            return;
        }
        system.debug('Process call back date process');
        System.enqueueJob(new TelesalesCallBackFlowJob(leadIdsToProcess));
    }
}