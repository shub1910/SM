public with sharing class PendingTasksListTabController {
    
    @AuraEnabled
    public static Map<String, Object> getUserTasks() {
        
        Map<String,Object> returnMap = new Map<String,Object>();
        List<TaskWrapper> taskWrapperList = new List<TaskWrapper>();
        Set<Id> ownerIdSet = new Set<Id>();
        User userRecDetails = [SELECT Id, UserRoleId, UserRole.ParentRoleId FROM User WHERE Id =:UserInfo.getUserId()];
        Set<Id> userRoleId = new Set<Id>();
        userRoleId.add(userRecDetails.UserRoleId);
        userRoleId.add(userRecDetails.UserRole.ParentRoleId);
        Map<Id,Group> groupListForRolesAndSubordinates = new Map<Id,Group>([SELECT Id, RelatedId FROM Group WHERE Type = 'RoleAndSubordinates' AND RelatedId IN :userRoleId]);
        Set<Id> userOrGroupIdSet = new Set<Id>();
        userOrGroupIdSet.add(UserInfo.getUserId());
        userOrGroupIdSet.addAll(groupListForRolesAndSubordinates.keySet());
        ownerIdSet.add(UserInfo.getUserId());
        for (GroupMember member : [SELECT Group.Name, GroupId, Group.RelatedId FROM GroupMember WHERE Group.Type IN ('Queue', 'Regular') AND UserOrGroupId IN :userOrGroupIdSet]){ //UserInfo.getUserId() OR Group.RelatedId =: UserInfo.getUserId()]) {
            ownerIdSet.add(member.GroupId);
        }
        //User usrObj = [select id,User_Type__c from User where id =: UserInfo.getUserId()];
        try {
            /*Map<String,Project_Member_Association__c> projectIdWithMemberMap = new Map<String,Project_Member_Association__c>();
List<Project_Member_Association__c> projMembList = [select id,name,Project__r.Name,Member_Name__c from Project_Member_Association__c where Member_Name__c =: UserInfo.getUserId()];
if(!projMembList.isEmpty()){
for(Project_Member_Association__c projMemb : projMembList){
projectIdWithMemberMap.put(projMemb.Project__r.Name,projMemb);
}
}*/
            
            for (Task taskRecord : [SELECT Id, Subject, WhatId,Priority, Status, OwnerId, CallObject, Owner.FirstName, Owner.LastName,  
                                    Owner.Name, CreatedDate, ActivityDate, Case__c, RecordType.Name, Task_Type__c,Sales_Booking_Number__c,
                                    TYPEOF What 
                                    WHEN Sales_Booking__c THEN Id, SB_Number__c,SalesBooking__c,Name,Sales_Booking_Number__c, Agency__c, Project__c, Project__r.Name, CreatedDate, List_of_Units__c, OwnerId, Owner.Name,/*New change Mo*/ Sales_Executive_1__r.Name,Agency_Name__c,Deal_Type__c,Deal_Submission_Date__c,/*New Addition PR*/ Agency__r.Name, Account__r.Name     
                                    WHEN EOI__c THEN Id, Name,Inventory__r.Name,/*New Addition PR*/Account__r.Name,Project__r.Name,Agency_Name__r.Name
                                    WHEN Case THEN Id, CaseNumber,RecordType.Name,Existing_Customer_Unit__r.Name,Account.Name,Agency__r.Name,Project__c // added by pruthvi to add recordtype column in pending tasks
                                    WHEN Calling_List__c THEN Id, Name,Customer_Unit__r.Name,Account__r.Name,Project__r.Name
                                    WHEN Agency_Onboarding__c THEN Id, Name,Agency_Name__c,Agency__r.Name
                                    WHEN Deal_Exception_Request__c THEN Id, Name, List_of_Units__c, Agency__c, Agency__r.Name,Account__r.Name,Project__r.Name,Owner.Name
                                    WHEN Commission_Detail__c THEN Id, Name,Customer_Unit__r.Name, Sales_Booking__r.Account__r.Name, Sales_Booking__r.Project__r.Name,Agency__r.Name,Deal_Date__c,Type__c                        
                                    END 
                                    FROM Task 
                                    WHERE Status IN ('Open') AND WhatId != null 
                                    AND OwnerId IN :ownerIdSet AND Cancelled__c = false
                                    ORDER BY CreatedDate DESC]) {
                                        String objName = taskRecord.WhatId.getSObjectType().getDescribe().getName();
                                        if(objName == 'Sales_Booking__c' || objName == 'EOI__c' || objName == 'Case' || objName == 'Calling_List__c' || objName == 'Agency_Onboarding__c'  || objName == 'Deal_Exception_Request__c' || objName == 'Commission_Detail__c'){
                                            taskWrapperList.add(new TaskWrapper(taskRecord));
                                        }
                                    }
            returnMap.put('tasks', taskWrapperList);
            return returnMap;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage()+e.getStackTraceString());
        }
    }
    
    
    @AuraEnabled
    public static Map<String, Object> getUserTasksBasedOnTaskStatus( string status) {        
        
        Map<String,Object> returnMap = new Map<String,Object>();
        List<TaskWrapper> taskWrapperList = new List<TaskWrapper>();
        Set<Id> ownerIdSet = new Set<Id>();
        User userRecDetails = [SELECT Id, UserRoleId, UserRole.ParentRoleId FROM User WHERE Id =:UserInfo.getUserId()];
        Set<Id> userRoleId = new Set<Id>();
        userRoleId.add(userRecDetails.UserRoleId);
        userRoleId.add(userRecDetails.UserRole.ParentRoleId);
        Map<Id,Group> groupListForRolesAndSubordinates = new Map<Id,Group>([SELECT Id, RelatedId FROM Group WHERE Type = 'RoleAndSubordinates' AND RelatedId IN :userRoleId]);
        Set<Id> userOrGroupIdSet = new Set<Id>();
        userOrGroupIdSet.add(UserInfo.getUserId());
        userOrGroupIdSet.addAll(groupListForRolesAndSubordinates.keySet());
        ownerIdSet.add(UserInfo.getUserId());
        for (GroupMember member : [SELECT Group.Name, GroupId, Group.RelatedId FROM GroupMember WHERE Group.Type IN ('Queue', 'Regular') AND UserOrGroupId IN :userOrGroupIdSet]){ //UserInfo.getUserId() OR Group.RelatedId =: UserInfo.getUserId()]) {
            ownerIdSet.add(member.GroupId);
        }
        try {
            for (Task taskRecord : [SELECT Id, Subject, WhatId,Priority, Status, OwnerId, CallObject, Owner.FirstName, Owner.LastName,
                                    Owner.Name, CreatedDate, ActivityDate, Case__c, RecordType.Name, Task_Type__c,Sales_Booking_Number__c,
                                    TYPEOF What                                                         //K1
                                    WHEN Sales_Booking__c THEN Id,SB_Number__c,SalesBooking__c, Name,Sales_Booking_Number__c, Agency__c, Project__c, Project__r.Name, CreatedDate, List_of_Units__c, OwnerId, Owner.Name,/*New change Mo*/ Sales_Executive_1__r.Name,Agency_Name__c,Deal_Type__c,Deal_Submission_Date__c,Account__r.Name, Agency__r.Name
                                    WHEN EOI__c THEN Id, Name,Inventory__r.Name,Account__r.Name,Project__r.Name,Agency_Name__r.Name
                                    WHEN Case THEN Id, CaseNumber,RecordType.Name,Existing_Customer_Unit__r.Name,Account.Name,Agency__r.Name,Project__c // added by pruthvi to add recordtype column in pending tasks
                                    WHEN Calling_List__c THEN Id, Name,Customer_Unit__r.Name,Account__r.Name,Project__r.Name
                                    WHEN Agency_Onboarding__c THEN Id, Name, Agency_Name__c,Agency__r.Name
                                    WHEN Deal_Exception_Request__c THEN Id, Name, List_of_Units__c, Agency__c, Agency__r.Name,Account__r.Name,Project__r.Name,Owner.Name
                                    WHEN Commission_Detail__c THEN Id, Name, Agency__r.Name,Customer_Unit__r.Name,Sales_Booking__r.Account__r.Name,Sales_Booking__r.Project__r.Name,Deal_Date__c,Type__c                    
                                    END 
                                    FROM Task 
                                    WHERE Status =:status AND WhatId != null 
                                    AND OwnerId IN :ownerIdSet AND Cancelled__c = false
                                    ORDER BY CreatedDate DESC]) {
                                        String objName = taskRecord.WhatId.getSObjectType().getDescribe().getName();
                                        if(objName == 'Sales_Booking__c' || objName == 'EOI__c' || objName == 'Case' || objName == 'Calling_List__c' || objName == 'Agency_Onboarding__c'  || objName == 'Deal_Exception_Request__c' || objName == 'Commission_Detail__c'){
                                            taskWrapperList.add(new TaskWrapper(taskRecord));
                                        }
                                    }
            returnMap.put('tasks', taskWrapperList);
            return returnMap;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage()+e.getStackTraceString());
        }
    }
    @AuraEnabled
    public static Boolean bulkUpdateTheTask(string taskStatus, string reasonOfChange, string comments , List<id> taskIdLst) {  
        try { 
            Boolean IsUpdateSuccess =False;
            List<Task> taskRecordToUpdateLst = new List<Task>();
            for (Task eachTask : [SELECT Id, Status,Reason_of_status_change__c,Resolution_Comments__c FROM Task  WHERE id IN: taskIdLst]){
                eachTask.Status =taskStatus;
                eachTask.Reason_of_status_change__c =reasonOfChange;
                eachTask.Resolution_Comments__c =comments;
                taskRecordToUpdateLst.add(eachTask);
            }
            
            if(!taskRecordToUpdateLst.IsEmpty()){
                update taskRecordToUpdateLst;
                IsUpdateSuccess =true;
            }
            return IsUpdateSuccess;
        }catch (Exception ex) {
            string error ='Error in PendingTasksListTabController.bulkUpdateTheTask=='+ex.getMessage()+'==ON LINE=='+ex.getLineNumber();
            system.debug(LOGGINGLEVEL.DEBUG,error);
            throw new AuraHandledException(error);
        }
    }
    /*
@AuraEnabled
public static Boolean reassignTasks(List<String> taskIds, String newOwnerId) {
try {
// Query tasks to update
List<Task> tasksToUpdate = [SELECT Id, OwnerId FROM Task WHERE Id IN :taskIds];

// Update owner ID
for(Task task : tasksToUpdate) {
task.OwnerId = newOwnerId;
}

// Update records
update tasksToUpdate;
return true;
} catch(Exception e) {
throw new AuraHandledException('Failed to reassign tasks: ' + e.getMessage());
}
}
*/
    
    @AuraEnabled(cacheable=true)
    public static Boolean getProfileIdsByNames(String profileConstant) {
        List<String> profileNames;
        if(profileConstant == 'commonProfiles'){
            profileNames = Samana_Constants.commonProfiles;
        }else if(profileConstant == 'createLeads'){
            profileNames = Samana_Constants.createLeads;
        }
        /*
else if(profileConstant == 'reAssignTaskProfiles'){
profileNames = Samana_Constants.reAssignTaskProfiles;
}
*/
        if (profileNames == null || profileNames.isEmpty()) {
            return false; // Return an empty list if no names provided
        }
        
        // Query profile IDs based on the provided names
        List<Profile> profiles = [SELECT Id FROM Profile WHERE Name IN :profileNames];
        
        // Convert list of profiles to a list of profile IDs
        List<String> profileIds = new List<String>();
        for (Profile profile : profiles) {
            profileIds.add(profile.Id);
        }
        
        return profileIds.contains(UserInfo.getProfileId());
    }
    
    public class TaskWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public Boolean isTaskSelected; //K1
        @AuraEnabled public String status;
        @AuraEnabled public String priority;
        @AuraEnabled public String subject;
        @AuraEnabled public String relatedToName;
        @AuraEnabled public String relatedToUnits;
        @AuraEnabled public String relatedTolink;
        @AuraEnabled public String tasklink;
        @AuraEnabled public String createdDate;
        @AuraEnabled public String assignedToName;
        @AuraEnabled public String processName;
        @AuraEnabled public String bookingNumber;
        @AuraEnabled public String buildingName;
        @AuraEnabled public String projectName;
        @AuraEnabled public Integer aging;
        @AuraEnabled public String salesBookingOwnerName;
        //mo new change
        @AuraEnabled public String SalesExecuteName;
        @AuraEnabled public String DealType;
        @AuraEnabled public Date ReservationDate;
        //mo new change end starts PR
        @AuraEnabled public String caseRecordType;
        @AuraEnabled public String unitNumber;
        @AuraEnabled public String accountName;
        @AuraEnabled public String agencyName;

        //PR changes Ends
        
        
        public TaskWrapper(Task taskRecord) {
            String objName = taskRecord.WhatId.getSObjectType().getDescribe().getName();
            if(objName == 'Sales_Booking__c'){
                Sales_Booking__c salesBookingRec = (Sales_Booking__c) taskRecord.What;
                this.relatedToUnits = salesBookingRec?.List_of_Units__c;
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm()+'/'+salesBookingRec?.Id;
                this.bookingNumber = salesBookingRec?.Name;
                //this.buildingName = taskRecord.Case__r.Unit_Name__r.Building__r?.Name;
                this.unitNumber  = salesBookingRec?.List_of_Units__c;
                this.accountName = salesBookingRec?.Account__r?.Name;     
                this.agencyName  = salesBookingRec?.Agency__r?.Name;    
                this.projectName = salesBookingRec?.Project__r?.Name;
                this.relatedToName = salesBookingRec?.SB_Number__c;//taskRecord.Sales_Booking_Number__c; // taskRecord.What.Name;  //Impacts home page too //K1
                this.salesBookingOwnerName = salesBookingRec?.Owner.Name;
                this.SalesExecuteName = salesBookingRec?.Sales_Executive_1__r.Name; 
                this.DealType = salesBookingRec?.Deal_Type__c;   
                this.ReservationDate = salesBookingRec?.Deal_Submission_Date__c;   
            } else if(objName == 'EOI__c'){
                EOI__c eoiRec = (EOI__c) taskRecord.What;
                this.relatedToUnits = '';
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm()+'/'+eoiRec?.Id;
                this.bookingNumber = '';
                //this.buildingName = taskRecord.Case__r.Unit_Name__r.Building__r?.Name;
                this.relatedToName = taskRecord.What.Name;    
                this.unitNumber  = eoiRec?.Inventory__r?.Name;         
                this.accountName = eoiRec?.Account__r?.Name;           
                this.projectName = eoiRec?.Project__r?.Name;           
                this.agencyName  = eoiRec?.Agency_Name__r?.Name;       

            } else if(objName == 'Calling_List__c'){
                Calling_List__c clRec = (Calling_List__c) taskRecord.What;
                this.relatedToUnits = '';
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm()+'/'+clRec?.Id;
                this.bookingNumber = '';
                //this.buildingName = taskRecord.Case__r.Unit_Name__r.Building__r?.Name;
                this.relatedToName = taskRecord.What.Name;
                this.salesBookingOwnerName = ''; 
                this.unitNumber  = clRec?.Customer_Unit__r?.Name;       
                this.accountName = clRec?.Account__r?.Name;             
                this.projectName = clRec?.Project__r?.Name;            
                this.agencyName  = '';                                  
 
            } else if(objName == 'Case'){
                Case caseRec = (Case) taskRecord.What;
                this.relatedToUnits = '';
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm()+'/'+caseRec?.Id;
                this.bookingNumber = '';
                //this.buildingName = taskRecord.Case__r.Unit_Name__r.Building__r?.Name;
                this.relatedToName = caseRec.CaseNumber;
                this.salesBookingOwnerName = '';  
                this.caseRecordType = taskRecord.RecordType?.Name;
                this.relatedToUnits = caseRec?.Existing_Customer_Unit__r?.Name;         
                this.accountName = caseRec?.Account?.Name;              
                this.projectName = caseRec?.Project__c;                 
                this.agencyName  = caseRec?.Agency__r?.Name;            

            } else if (objName == 'Agency_Onboarding__c') {
                Agency_Onboarding__c aoRec = (Agency_Onboarding__c) taskRecord.What;
                this.relatedToUnits = '';
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm()+'/'+aoRec?.Id;
                this.relatedToName = taskRecord.What.Name;
                this.agencyName = (aoRec?.Agency__r?.Name != null) ? aoRec?.Agency__r?.Name : aoRec?.Agency_Name__c;
                this.unitNumber = '';
                this.accountName = '';
                this.projectName = '';
  
            }else if(objName == 'Deal_Exception_Request__c'){
                Deal_Exception_Request__c der=(Deal_Exception_Request__c) taskRecord.What;
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm()+'/'+der?.Id;
                this.relatedToName = taskRecord.What.Name;
                this.relatedToUnits = der?.List_of_Units__c;
                this.SalesExecuteName = der?.Owner.Name;    
                this.unitNumber  = der?.List_of_Units__c;               
                this.accountName = der.Account__r?.Name;             
                this.projectName = der.Project__r?.Name;              
                this.agencyName  = der.Agency__r?.Name;                 
            } else if(objName == 'Commission_Detail__c') {
                Commission_Detail__c cd = (Commission_Detail__c) taskRecord.What;
                this.relatedTolink = URL.getOrgDomainUrl().toExternalForm() + '/' + cd?.Id;
                this.relatedToName = taskRecord.What.Name;
                this.relatedToUnits   = cd.Customer_Unit__r?.Name;           
                this.accountName = cd.Sales_Booking__r?.Account__r?.Name; 
                this.projectName = cd.Sales_Booking__r?.Project__r?.Name; 
                this.agencyName  = cd.Agency__r?.Name;
                this.DealType = cd?.Type__c; 
                this.ReservationDate = cd?.Deal_Date__c; 
            }
            this.id = taskRecord.Id;
            this.isTaskSelected =false; //K1
            this.status = taskRecord.status;
            this.priority = taskRecord.priority;
            this.subject = taskRecord.subject;
            this.tasklink = URL.getOrgDomainUrl().toExternalForm()+'/'+taskRecord.Id;
            this.createdDate = taskRecord.CreatedDate.format();
            this.assignedToName = String.valueOf(taskRecord.OwnerId).startsWith('00G')  ? taskRecord.Owner.Name : taskRecord.Owner.FirstName + ' '+taskRecord.Owner.LastName;
            this.processName = (objName == 'Calling_List__c' && taskRecord.RecordType.Name != Null) ? taskRecord.RecordType.Name : (taskRecord.Task_Type__c != null ? taskRecord.Task_Type__c : taskRecord.RecordType.Name);
                this.aging = Date.ValueOf(taskRecord.CreatedDate)?.daysBetween(Date.today()); //K1
        }
    }
}