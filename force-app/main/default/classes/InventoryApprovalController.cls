/***************************************************************************************************************************************************
 * Author               : Deepak Patil
 * Test Classes         : InventoryApprovalControllerTest
 * Created Date         : 17th OCT 2024
 *************************************************************************************************************************************************
 * Ver      Date            Author                          Description
 * ===========================================================================================================================================
 * 1.0      17-Oct-24       Deepak Patil                    Class Creation
 *
 ****************************************************************************************************************************************************/
public with sharing class InventoryApprovalController {
    
    @AuraEnabled
    public static InventoryApprovalController.ApprovalData getRecordsByStatus(String sObjectName, String projectId,String buildingId, String floorId, String rcdType, String statusValue) {
        try {
            Id currentUserId = UserInfo.getUserId();
            ApprovalData data = new ApprovalData();
            data.DataList = new List<sObject> ();
            data.invWithWorkItemIdMap = new Map<String, String> ();
            data.workItemMap = new Map<String, sObject> ();
            Map<Id,ProcessInstanceWorkitem> piwMap = new Map<Id,ProcessInstanceWorkitem>();
            system.debug('....'+sObjectName+'......'+currentUserId+'...');
            List<ProcessInstanceWorkitem> approvalItems = [SELECT Id, ProcessInstance.TargetObjectId, ActorId, Actor.Name, ProcessInstance.Status 
                                                        FROM ProcessInstanceWorkitem WHERE ActorId =: currentUserId AND ProcessInstance.TargetObject.Type = :sObjectName AND ProcessInstance.Status=:statusValue];
            for(ProcessInstanceWorkitem piw :approvalItems) {
                data.invWithWorkItemIdMap.put(piw.ProcessInstance.TargetObjectId, piw.Id);
                data.workItemMap.put(piw.Id, piw);
            }
            if(statusValue != 'Pending'){
                data.invWithWorkItemIdMap.clear();
                data.workItemMap.clear();
                for(ProcessInstanceStep pis : [SELECT Id, ProcessInstance.TargetObjectId, ActorId, Actor.Name, StepStatus
                                        FROM ProcessInstanceStep WHERE ActorId =: currentUserId AND ProcessInstance.TargetObject.Type = :sObjectName AND StepStatus=:statusValue]){
                    data.invWithWorkItemIdMap.put(pis.ProcessInstance.TargetObjectId, pis.Id);
                    data.workItemMap.put(pis.Id, pis);
                }
            }
            system.debug('projectId...'+projectId);
            data.DataList = getDataList(sObjectName, projectId, data.invWithWorkItemIdMap.keySet(), buildingId, floorId, rcdType,statusValue);
            return data;
        } catch(Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    public static List<sObject> getDataList(String sObjectName, String projectId, Set<String> WorkItemMap, String buildingId, String floorId, String rcdType, String statusValue) {
        system.debug('targetObjectIds: '+WorkItemMap);
        String currentUserId = UserInfo.getUserId();
        List<sObject> data = new List<sObject>();
        if (String.isBlank(sObjectName) || WorkItemMap == null || WorkItemMap.isEmpty()) {
            return data;
        }
        String query;
        try {
            if (sObjectName == 'Inventory__c') {
                query = 'SELECT Id, Name, Floor__r.Name, Unit_Name__c, Unit_Code__c, Project__r.Name, Building__r.Name, Approval_Status__c, Area_sqft__c, '
                    + 'Built_Up_area_sqft__c, Furnished__c, Gross_Area__c, Generic_Inventory__c, Guest_Room__c, Inventory_Status__c, Laundry_Room__c, '
                    + 'Approval_Process_For__c, Maid_s_Room__c, Min_Selling_Price__c,Old_Minimum_Selling_Price__c, Unit_Type__c, Unit_Price_Number__c,Old_Unit_Price__c, Parking_slot__c, Project__c, Building__c, Floor__c '
                    + 'FROM Inventory__c WHERE Id IN :WorkItemMap ';
            } else if (sObjectName == 'Payment_Plan__c') {
                query = 'SELECT Id, Name, End_Date__c, Start_Date__c, Payment_Plan_Type__c, Building__r.Name, Building__r.Project__r.Name, Approval_Step_Status__c, Status__c,Marketing_Name__c,Marketing_Description__c, '
                    +'(SELECT Id, Name, Payment_Plan__c, Discount__c, Due_Type__c, Installment__c, Milestone_Event__c, Percent__c FROM Payment_Schedules__r)'
                    + 'Project__c, Building__c FROM Payment_Plan__c WHERE Id IN :WorkItemMap AND (Building__r.Project__r.Active_Property__c = true) ';
            } else if (sObjectName == 'Eligible_Discount__c') {
                query = 'SELECT Id, Additioanl_Discount_Percent__c, Approval_Status__c, Building__c, Building__r.Name, ' +
                    'Bulk_Discount_Percent__c, Building__r.Project__r.Name, Discount__c,Discount__r.Name, Floor__c, Floor__r.Name, ' +
                    'Inventory__c, Inventory__r.Name, Name, Total_Discount_Percent__c, Standard_Discount_Percent__c, ' +
                    'Building__r.Project__r.Active_Property__c, Building__r.Project__r.End_Date__c ' +
                    'FROM Eligible_Discount__c ' +
                    'WHERE ID IN :WorkItemMap  ' ;
                // ' AND Building__r.Project__r.Active_Property__c = true AND Building__r.Project__r.End_Date__c = Null ';  
            } else if (sObjectName == 'Sales_Booking__c') {
                query = 'SELECT Id, Name, Deal_Status__c, Project__r.Name, Sales_Booking_Number__c, Mode_of_Payment__c, ' +
                    'KYC_Approval_Status__c, Rejection_Reason__c, Rejection_Status__c, No_of_Booked_Units__c ' +
                    'FROM Sales_Booking__c ' +
                     'WHERE ID IN :WorkItemMap  ' ;
                
                query += 'AND Deal_Status__c = \'Booking Under Approval\' ';
                
                if (statusValue == 'Pending') {
                    query += 'AND Approval_Status__c != \'Approved\' AND Approval_Status__c != \'Rejected\' ';
                }

                
                query = projectId != '' ? query + 'AND Project__c =: projectId ' : query;
                List<Sales_Booking__c> salesBookings = Database.query(query);
                System.debug('Fetched Sales Booking Records: ' + salesBookings);
                System.debug('query Salesbooking ' + query);
                System.debug('Project ID: ' + projectId);
            } else if (sObjectName == 'Promotion_Application__c') {
                query = 'SELECT Id, Name, Promotion__r.Name, Project__c, Project__r.Name, Approval_Status__c ' +
                    'FROM Promotion_Application__c '+
					'WHERE ID IN :WorkItemMap  ' ;
                
                query += 'AND Approval_Status__c = \'Under Approval\' ';
                
                 if (statusValue == 'Pending') {
                    query += 'AND Approval_Status__c != \'Approved\' AND Approval_Status__c != \'Rejected\' ';
                }

                query = projectId != '' ? query + 'AND Project__c =: projectId ' : query;
     
            }
            
            system.debug('projectId22...'+projectId);
            system.debug('rcdType: '+rcdType);
            
            if(sObjectName == 'Inventory__c'){
                query = projectId!='' ? query+' AND Project__c =: projectId' : query;
                query = buildingId!='' ? query+' AND Building__c =: buildingId' : query;
                query = floorId!='' ? query+' AND Floor__c =: floorId' : query;
                
            } else if(sObjectName == 'Payment_Plan__c') {
                query = projectId!='' ? query+' AND Building__r.Project__c =:projectId' : query;
                query = buildingId!='' ? query+' AND Building__c =: buildingId' : query;
            } else if(sObjectName == 'Eligible_Discount__c'){
                query = projectId!='' ? query+' AND Building__r.Project__c =:projectId' : query;
                query = (projectId!='' && buildingId!='') ? query+' AND Building__c =: buildingId' : query;
                query = (buildingId!='' && floorId!='') ? query+' AND Floor__c =: floorId' : query;
                query = rcdType!='' ? query+' AND RecordTypeId =: rcdType' : query;
            }
     
            system.debug('query ==>' + query);
            system.debug('query ==>' + query.substring(query.length() - 250));
            data = Database.query(query);
            system.debug('data: '+data.size());
        } catch (Exception e) {
            System.debug('Exception occurred: ' + e.getMessage());
        }
        return data;
    }
    
    @AuraEnabled
    public static String serverApprovalAction(List<Id> workItemIds, String comment, String actionType){
        System.debug('check Ids '+workItemIds);
        Set<Id> workItemIdsSet = new Set<Id>(workItemIds);
        Set<Id> proDefinationIds = new Set<Id>();
        List<Approval.ProcessWorkitemRequest> requests = new List<Approval.ProcessWorkitemRequest>();
        try {
            List<ProcessInstanceWorkitem> piwList = [SELECT Id, ProcessInstanceId, ProcessInstance.TargetObjectId, OriginalActorId, ActorId,ProcessInstance.ProcessDefinitionId 
                                                    FROM ProcessInstanceWorkitem WHERE Id IN: workItemIdsSet];
            
            Set<Id> lstInvIds = new Set<Id>();
                
            for(ProcessInstanceWorkitem piw : piwList){
                proDefinationIds.add(piw.ProcessInstance.ProcessDefinitionId);
                lstInvIds.add(piw.ProcessInstance.TargetObjectId);
            }
            
            
            for (Id workItemId : workItemIdsSet) {
                Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
                req.setComments(comment);
                String setAction = actionType == 'Approval' ? 'Approve' : actionType == 'Rejection' ? 'Reject' : '';
                req.setAction(setAction);
                req.setWorkitemId(workItemId);
                requests.add(req);
            }
            Approval.process(requests);
            sendSingleEmailToApprovers(proDefinationIds);
            
            // SendEmailNotificationToAprrovers.sendEmailForAppRejToRecOwner(lstInvIds, actionType);
            
            return 'Success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @future
    public static void sendSingleEmailToApprovers(Set<Id> proDefinationIds){
        
        List<ProcessInstanceWorkitem> piwList = [SELECT Id, Actor.Email, ProcessInstance.TargetObjectId FROM ProcessInstanceWorkitem WHERE 
                                                ProcessInstance.ProcessDefinitionId IN: proDefinationIds];
        Set<String> emails =  new Set<String>();
        for(ProcessInstanceWorkitem p : piwList){
            emails.add(p.Actor.Email);
            System.debug('Check Inv Id >> '+p.ProcessInstance.TargetObjectId);
        }
        system.debug('email ==>'+emails);
    }
    
    
    public class ApprovalData {
        @AuraEnabled public List<sObject> DataList { get; set; }
        @AuraEnabled public Map<String, String> invWithWorkItemIdMap { get; set; }
        @AuraEnabled public Map<String, sObject> workItemMap { get; set; }
    }
    
}