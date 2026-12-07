/*
Class Name: LeadReassignmentController
Class Description: Controller class for leadReassignmentLwc
Author : Amay Sharma
Created Date : 15/12/2023
*/
public with sharing class LeadReassignmentController {
    
    public static final Map<String, String> mapRatingAndPriority = new Map<String, String>{'Hot' => 'P1', 'Warm' => 'P2',
        																				'Cold' => 'P3'};

 	/*public static final Map<String, Boolean> mapAutoReassignment = new Map<String, Boolean>{'Walk-In' => false,
        'Agents' => true, 'Prospect DB'=>false, 'Stand'=>true,'Referral'=>false,'Call Center'=>true, 'Digital'=>true,
        'Conventional'=>true, 'CRM'=>true, 'Roadshow'=>true, 'Self'=>false, 'Other'=>true, 'Event'=>false};        */                                                                                   
    
    @AuraEnabled(cacheable=true)
    public static List<PicklistFieldDetails> getPicklistFieldsValueset(){        
        List<PicklistFieldDetails> lstPicklistField = new List<PicklistFieldDetails>();
        
        Schema.DescribeFieldResult fieldResult; 
        List<Schema.PicklistEntry> ple; 
        
        PicklistFieldDetails leadSource = new PicklistFieldDetails('LeadSource');
        fieldResult = Lead.LeadSource.getDescribe();
        ple = fieldResult.getPicklistValues();
        leadSource.picklistValueSet.add(new pickListValueSet('None', ''));
        for( Schema.PicklistEntry pe : ple) {
            leadSource.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(leadSource);
        
        
        PicklistFieldDetails rating = new PicklistFieldDetails('Rating');
        fieldResult = Lead.Rating.getDescribe();
        ple = fieldResult.getPicklistValues();
        rating.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            rating.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(rating);
        
        
        PicklistFieldDetails nationality = new PicklistFieldDetails('Nationality');
        fieldResult = Lead.Nationality__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        nationality.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            nationality.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(nationality);
        
        PicklistFieldDetails cntryOfResid = new PicklistFieldDetails('CountryOfResidence');
        fieldResult = Lead.Country_of_Residence__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        cntryOfResid.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            cntryOfResid.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(cntryOfResid);
        
        PicklistFieldDetails user = new PicklistFieldDetails('User');
        
        //Id headOfSalesId = [Select Id from userRole where name ='Head Of Sales'][0].Id;
        String query = 'SELECT Id FROM userRole';
        String whereString = ' WHERE ';
        List<String> includeRootUserconditions = new List<String>();
        List<String> excludeRootUserconditions = new List<String>();
        for(LeadReassignment_Role__mdt role : [Select Id, label, Include_Root_User__c from LeadReassignment_Role__mdt]){
            if(role.Include_Root_User__c){
                System.debug('in if'+ role.Label);
                includeRootUserconditions.add(' Name LIKE \'' + role.Label + '%\' ');
            }else{
                excludeRootUserconditions.add(' Name LIKE \'' + role.Label + '%\' ');
            }
        }
        System.debug(query + String.join(includeRootUserconditions, ' OR '));
        Set<Id> setIncludeRootUsersIds = new Set<Id>();
        if(!includeRootUserconditions.isEmpty()) {
            for(UserRole role : Database.query(query + whereString + String.join(includeRootUserconditions, ' OR '))){
                setIncludeRootUsersIds.add(role.Id);
            }
        } else {
            for(UserRole role : Database.query(query)){
                setIncludeRootUsersIds.add(role.Id);
            }
        }
        
        
        Set<Id> setExcludeRootUsersIds = new Set<Id>();
        if(!excludeRootUserconditions.isEmpty()) {
            for(UserRole role : Database.query(query + whereString + String.join(excludeRootUserconditions, ' OR '))){
                setExcludeRootUsersIds.add(role.Id);
            }
        } else {
            for(UserRole role : Database.query(query)){
                setExcludeRootUsersIds.add(role.Id);
            }
        }
        
        
        Map<Id, UserRole> mapUserRole = new Map<Id, UserRole>([Select Id, name, parentRoleId from userRole]);
        Set<Id> userRoleIds = new Set<Id>();
        for(UserRole ur : mapUserRole.values()){
            if(LeadReassignmentController.isGenerationOf(ur.Id, mapUserRole, setExcludeRootUsersIds, false)){
                userRoleIds.add(ur.Id);
            }
        }
        for(UserRole ur : mapUserRole.values()){
            if(LeadReassignmentController.isGenerationOf(ur.Id, mapUserRole, setIncludeRootUsersIds, true)){
                userRoleIds.add(ur.Id);
            }
        }
        for(User u : [Select Id, name from User Where userRoleId in : userRoleIds AND IsActive = true]){
            user.picklistValueSet.add(new pickListValueSet(u.name, u.id));
        }
        lstPicklistField.add(user);
        
        PicklistFieldDetails queue = new PicklistFieldDetails('Queue');
        for(QueueSobject q : [SELECT QueueId, Queue.Name, SobjectType FROM QueueSobject Where SobjectType = 'Lead' ]){
            queue.picklistValueSet.add(new pickListValueSet(q.Queue.Name == null? 'no name': q.Queue.Name , q.QueueId));
        }
        lstPicklistField.add(queue);
        
        PicklistFieldDetails platformSource = new PicklistFieldDetails('PlatformSource');
        fieldResult = Lead.Platform_Source__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        platformSource.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            platformSource.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(platformSource);
        
        PicklistFieldDetails priority = new PicklistFieldDetails('Priority');
        fieldResult = Lead.Priority__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        priority.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            priority.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(priority);
        
        PicklistFieldDetails status = new PicklistFieldDetails('Status');
        fieldResult = Lead.Status.getDescribe();
        ple = fieldResult.getPicklistValues();
        status.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            status.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(status);
            
        PicklistFieldDetails subStatus = new PicklistFieldDetails('Sub Status');
        fieldResult = Lead.Lead_Sub_Status__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        subStatus.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            if( pe.getValue() != 'Deal Won'){
                subStatus.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
            }
        }
        lstPicklistField.add(subStatus);
        
        return lstPicklistField;
    }
    
    public static Boolean isGenerationOf(Id childId, Map<Id, userRole> mapUserRole, Set<Id> setHeadOfSalesIds, Boolean includeRootUser){
        userRole temp = mapUserRole.get(childId);
        if(includeRootUser){
            if((temp.parentRoleId != null && setHeadOfSalesIds.contains(temp.parentRoleId)) || setHeadOfSalesIds.contains(temp.Id)){
                return true;
            }else if(temp.parentRoleId != null && !setHeadOfSalesIds.contains(temp.parentRoleId)){
                return isGenerationOf(temp.parentRoleId , mapUserRole, setHeadOfSalesIds, includeRootUser);
            }
            return false;
        }else{
            if((temp.parentRoleId != null && setHeadOfSalesIds.contains(temp.parentRoleId))){
                return true;
            }else if(temp.parentRoleId != null && !setHeadOfSalesIds.contains(temp.parentRoleId)){
                return isGenerationOf(temp.parentRoleId , mapUserRole, setHeadOfSalesIds, includeRootUser);
            }
            return false;
        }
        
    }
    
    @AuraEnabled
    public static List<Lead> getFilteredList(Filter filterObj){
        System.debug('Check filtered obj '+ filterObj);
        String query = 'Select Id, Name, LeadSource, Rating, Email_Address_Masked__c, Mobile_Number_Masked__c, Mobile_Country_Code__c, Status, ';
        query+= ' Duplicate_Lead__c, Nationality__c, Country_Of_Residence__c, Unregistered_Broker_Name__c, Agency__c, Assigned_Date__c, ';
        query+= ' Agency__r.Name, Preferred_Language__c, Owner.Name, OwnerId from Lead'; 
        
        List<String> conditions = new List<String>();
        
        if(!String.isBlank(filterObj.Leadsource)){
            String cnd = 'LeadSource = \'' + filterObj.Leadsource + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Rating)){
            String cnd = ' Rating =  \'' + filterObj.Rating + '\'';
            conditions.add(cnd);
        }
        if(filterObj.Owners != null && filterObj.Owners.size() > 0){
            Set<String> setOwnerIds = new Set<String>(filterObj.Owners);
            
            String cnd = ' OwnerId in : setOwnerIds ' ;//+ filterObj.Owners + '';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Nationality)){
            String cnd = ' Nationality__c =  \'' + filterObj.Nationality + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.CountryOfResidence)){
            String cnd = ' Country_of_Residence__c =  \'' + filterObj.CountryOfResidence + '\'';
            conditions.add(cnd);
        }
        if(filterObj.FromDate != null){
            //DateTime frmdt = DateTime.valueOf(filterObj.FromDate + ' 00:00:00');
            Date frmdt = Date.valueOf(filterObj.FromDate);
            String cnd = ' Inquiry_Date__c >= : frmdt';
            conditions.add(cnd);
        }
        if(filterObj.ToDate != null){
            System.debug('dat '+filterObj.FromDate);
            //DateTime todt = DateTime.valueOf(filterObj.ToDate + ' 23:59:59');
            Date todt = Date.valueOf(filterObj.ToDate);
            String cnd = ' Inquiry_Date__c <= : todt';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Timeline)){
            String cnd = ' CreatedDate = '+ filterObj.Timeline;
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Priority)){
            String cnd = ' Priority__c =  \'' + filterObj.Priority + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.PlatformSource)){
            String cnd = ' Platform_Source__c =  \'' + filterObj.PlatformSource + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Status)){
            String cnd = ' Status =  \'' + filterObj.Status + '\'';
            conditions.add(cnd);
        }
        if(filterObj.DuplicateLead != null){
            String cnd = ' Duplicate_Lead__c = ' + filterObj.DuplicateLead + ' ';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Project)){
            String cnd = ' Interested_Project__c =  \'' + filterObj.Project + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.SubStatus)){
            String cnd = ' Lead_Sub_Status__c =  \'' + filterObj.SubStatus + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.LeadId)){
            String cnd = ' Lead_Id__c like  \'%' + String.escapeSingleQuotes(filterObj.LeadId) + '%\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.AssignedDate)){
            Date assignedDt = Date.valueOf(filterObj.AssignedDate);
            String cnd = ' DAY_ONLY(Assigned_Date__c) != : assignedDt ';
            conditions.add(cnd);
        }
        conditions.add(' Lead_Sub_Status__c != \'Deal Won\' ');
        System.debug( String.join(conditions, ' AND '));
        query += conditions.size() > 0 ? ' Where ' + String.join(conditions, ' AND ') : '';
        System.debug((query));
        
        return Database.query(query);
    }
    
    @AuraEnabled
    public static void updateLeadsOwner(List<LeadWrapper> lstLeadWrapper, Id newOwnerId){
        System.debug(lstLeadWrapper.size() + ' '+newOwnerId);
        // for lead trigger handler functionality
        Recursion_Controller.leadUpdateFromLwc = true;
        
        Map<Id, Assignment_Resource__c> mapAssignmentResource = new Map<Id, Assignment_Resource__c>(
        						[Select Id, Current_Workload__c, Capacity__c, User__c, User__r.Name from  Assignment_Resource__c where is_Active__c = true]);
        
        Map<Id, Assignment_Resource__c> mapUserToAssignmentResource = new Map<Id, Assignment_Resource__c>();
        
        for(Assignment_Resource__c a : mapAssignmentResource.values()){
            mapUserToAssignmentResource.put(a.User__c, a);
        }
        
        Map<Id, Assignment_Resource__c> mapResourceToUpdate = new Map<Id, Assignment_Resource__c>();
        
       /* List<Assignment_Resource__c> lstAssignmentResourceForOwner;
        if(newOwnerId.getSObjectType().getDescribe().getName() == 'User'){
            lstAssignmentResourceForOwner = [Select Id  from Assignment_Resource__c
                                             where User__c = : newOwnerId];
        }*/
            
        Set<Id> leadId = new Set<Id>();
        for(LeadWrapper rec : lstLeadWrapper){
            leadId.add(rec.Id);
        }
        
        // map for reassignment of lead as per leadSource
        Map<String, Boolean> mapAutoReassignment = new Map<String, Boolean>();
        for(LeadSourceAndReAssignmentMapping__mdt rec : [Select Id, Label, Reassign__c from LeadSourceAndReAssignmentMapping__mdt]){
            mapAutoReassignment.put(rec.label, rec.Reassign__c);
        }
        
        Map<Id, Lead> mapLead = new Map<Id, Lead>([Select Id, LeadSource, name, OwnerId, Assigned_to__c, Rating from Lead where Id in : leadId]);
        List<Lead> leadsToUpdate = new List<Lead>();
        System.debug('Above the loop ');
        for(LeadWrapper rec : lstLeadWrapper){
            System.debug(rec);
            if(rec.OwnerId != newOwnerId){
                Lead leadRec = new Lead();
                leadRec.Id = rec.Id;
                leadRec.OwnerId = newOwnerId;
                leadRec.Comments__c = rec.reason;
                leadRec.Assigned_Date__c = System.now();
                leadRec.New_Reassigned_Lead__c=true;
                // leadRec.Remarks_Box__c = '';
                //lead.LeadSource = mapLead.get(rec.Id).LeadSource;
                leadRec.Assigned_to__c = mapLead.get(rec.Id).Assigned_to__c;
                //leadRec.Reassignment_Counter__c = mapLead.get(rec.Id).Reassignment_Counter__c == null ? 1 : mapLead.get(rec.Id).Reassignment_Counter__c + 1;
                leadRec.Priority__c = mapLead.get(rec.Id).Rating != null ? mapRatingAndPriority.get(mapLead.get(rec.Id).Rating) : '';
                
                //Added by amay on 29 March for Reassignment Update
                System.debug('New functionaility 1');
                
                if(mapAutoReassignment.containsKey(mapLead.get(rec.Id).LeadSource) && newOwnerId.getSObjectType().getDescribe().getName() == 'User'){
                    System.debug('New functionaility');
                    if(mapAutoReassignment.get(mapLead.get(rec.Id).LeadSource) ){
                        if(mapUserToAssignmentResource.containsKey(newOwnerId)){
                            
                            Assignment_Resource__c ar = mapUserToAssignmentResource.get(newOwnerId);
                            // logic for increasing workload to new assignd resource
                            System.debug('ar 1 '+ar.User__r.Name + ' Current Workload '+ar.Current_Workload__c);
                            if(mapResourceToUpdate.containsKey(ar.Id)){
                                mapResourceToUpdate.get(ar.Id).Current_Workload__c =  mapResourceToUpdate.get(ar.Id).Current_Workload__c +1;
                            }else{
                                ar.Current_Workload__c = ar.Current_Workload__c +1;
                                mapResourceToUpdate.put(ar.Id, ar);
                            }
                            System.debug('ar 2 '+ar.User__r.Name + ' Current Workload '+ar.Current_Workload__c);
                            // logic for decreasing workload to old assignd resource
                            System.debug('Assigned to check '+leadRec.Assigned_to__c);
                            if(leadRec.Assigned_to__c != null){
                                Assignment_Resource__c oldAr = mapAssignmentResource.get(leadRec.Assigned_to__c);
                                System.debug('Old Name 1 '+oldAr.User__r.Name +'Current Workload '+oldAr.Current_Workload__c);
                                if(mapResourceToUpdate.containsKey(oldAr.Id)){
                                    System.debug('Check aritmetic '+mapResourceToUpdate.get(oldAr.Id).Current_Workload__c +'');
                                    mapResourceToUpdate.get(oldAr.Id).Current_Workload__c =  mapResourceToUpdate.get(oldAr.Id).Current_Workload__c -1;
                                    System.debug('after aritmetic '+mapResourceToUpdate.get(oldAr.Id).Current_Workload__c +' ');
                                }else{
                                    System.debug('Fine level ol 1 '+oldAr.Current_Workload__c);
                                    oldAr.Current_Workload__c = oldAr.Current_Workload__c -1;
                                    System.debug('Fine level ol 2 '+oldAr.Current_Workload__c);
                                    mapResourceToUpdate.put(oldAr.Id, oldAr);
                                }
                                System.debug('Old Name 2 '+oldAr.User__r.Name +'Current Workload '+oldAr.Current_Workload__c);
                            } 
                            
                            leadRec.Assigned_to__c =  ar.Id;
                        }
						              
                    }else if(!mapAutoReassignment.get(mapLead.get(rec.Id).LeadSource)){
                        // leadRec.Not_to_Trigger_Auto_Assignment_Rule__c = true;
                        
                        // code for increasing and decresing work load
                        Assignment_Resource__c ar = mapUserToAssignmentResource.get(newOwnerId);
                        // logic for increasing workload to new assignd resource
                         System.debug('Fine till here 1');
                        System.debug('ar 1 '+ar.User__r.Name + ' Current Workload '+ar.Current_Workload__c);
                        if(mapResourceToUpdate.containsKey(ar.Id)){
                            mapResourceToUpdate.get(ar.Id).Current_Workload__c =  mapResourceToUpdate.get(ar.Id).Current_Workload__c +1;
                        }else{
                            ar.Current_Workload__c = ar.Current_Workload__c +1;
                            mapResourceToUpdate.put(ar.Id, ar);
                        }
                       // System.debug('ar 2 '+ar.User__r.Name + ' Current Workload '+ar.Current_Workload__c);
                        
                        // logic for decreasing workload to old assignd resource
                        System.debug('Assigned to check '+leadRec.Assigned_to__c);
                        if(leadRec.Assigned_to__c != null){
                            Assignment_Resource__c oldAr = mapAssignmentResource.get(leadRec.Assigned_to__c);
                            System.debug('Old Name 1 '+oldAr.User__r.Name +'Current Workload '+oldAr.Current_Workload__c);
                            if(mapResourceToUpdate.containsKey(oldAr.Id)){
                                System.debug('Check aritmetic '+mapResourceToUpdate.get(oldAr.Id).Current_Workload__c +'');
                                mapResourceToUpdate.get(oldAr.Id).Current_Workload__c =  mapResourceToUpdate.get(oldAr.Id).Current_Workload__c -1;
                                System.debug('after aritmetic '+mapResourceToUpdate.get(oldAr.Id).Current_Workload__c +' ');
                            }else{
                                System.debug('Fine level ol 1 '+oldAr.Current_Workload__c);
                                oldAr.Current_Workload__c = oldAr.Current_Workload__c -1;
                                System.debug('Fine level ol 2 '+oldAr.Current_Workload__c);
                                mapResourceToUpdate.put(oldAr.Id, oldAr);
                            }
                        }
                        leadRec.Assigned_to__c =  ar.Id;
                        
                    }
                }
                
                
                if(!String.isBlank(rec.Reason) && rec.OwnerName == 'Duplicate Queue'){
                    //leadRec.Reassigned_from_Duplicate_Queue__c =true;
                    //leadRec.Duplicate_Reason__c = rec.Reason;
                }else{
                    //leadRec.Reassigned_from_Duplicate_Queue__c =false;
                    //leadRec.Duplicate_Reason__c = null;
                }
                leadsToUpdate.add(leadRec);
            }
        } 
        if(leadsToUpdate.size() > 0){
            try{
                Database.update(leadsToUpdate);
            }catch(Exception e){
                System.debug('Exception arised '+e.getMessage());
            }
        }
        
        if(mapResourceToUpdate.values().size() > 0){
            try{
                Database.update(mapResourceToUpdate.values());
            }catch(Exception e){
                System.debug('Exception arised '+e.getMessage());
            }
        }
    }
    
    public class PicklistFieldDetails{
        @AuraEnabled
        public String fieldLabel;
        @AuraEnabled
        public List<pickListValueSet> picklistValueSet= new List<pickListValueSet>();
        
        public PicklistFieldDetails(String fieldLabel){
            this.fieldLabel = fieldLabel;
        } 
    }
    
    public class pickListValueSet{
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String value;
        
        public pickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
    
    public class Filter{
        @AuraEnabled
        public String Leadsource{get;set;}
        @AuraEnabled
        public String Rating{get;set;}
        @AuraEnabled
        public List<String> Owners{get;set;}
        @AuraEnabled
        public String Nationality{get;set;}
        @AuraEnabled
        public String FromDate{get;set;}
        @AuraEnabled
        public String ToDate{get;set;}
        @AuraEnabled
        public String Timeline{get;set;}
        @AuraEnabled
        public String CountryOfResidence{get;set;}
        @AuraEnabled
        public String Priority{get;set;}
        @AuraEnabled
        public String PlatformSource{get;set;}
        @AuraEnabled
        public String Status{get;set;}
        @AuraEnabled
        public Boolean DuplicateLead{get;set;}
        @AuraEnabled
        public String Project{get;set;}
        @AuraEnabled
        public String SubStatus{get;set;}
        @AuraEnabled
        public String LeadId{get;set;}
        @AuraEnabled
        public String AssignedDate{get;set;}
    }
    
    public class LeadWrapper{
        @AuraEnabled public Id Id{get;set;}
        @AuraEnabled public Id OwnerId{get;set;}
        @AuraEnabled public String OwnerName{get;set;}
        @AuraEnabled public String reason{get;set;}
    }
}