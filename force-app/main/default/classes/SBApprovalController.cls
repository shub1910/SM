public without sharing class SBApprovalController {
    @AuraEnabled(cacheable=true)
    public static Sales_Booking__c getSalesBookingDetails(Id recordId) {
        try {
            return [SELECT Id, Selling_Price__c, Sales_Type__c, Project__r.Name, Project__r.Country__c, Project__r.Project_Currency__c, Lead__r.Name, Lead__r.Email, Lead__r.MobilePhone,
                   Account__c, Account__r.Name, Account__r.Mobile_Country_Code__c, Account__r.Mobile_Number__c, Account__r.Email_Address__c
                   FROM Sales_Booking__c WHERE Id = :recordId LIMIT 1];
        } catch (Exception e) {
            System.debug('Error fetching Sales Booking details: ' + e.getMessage());
            throw new AuraHandledException('Error fetching Sales Booking details: ' + e.getMessage());
        }
    }
  
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getApprovalHistory(Id recordId) {
    Id currentUserId = UserInfo.getUserId();
    try {
        // Fetch all process instance steps and work items for the record
        List<ProcessInstanceStep> steps = [SELECT Id, Comments, StepStatus, Actor.Name, CreatedDate FROM ProcessInstanceStep WHERE ProcessInstance.TargetObjectId =:recordId];
        List<ProcessInstanceWorkitem> workItems = [SELECT Id, Actor.Name, ProcessInstance.Status, CreatedDate FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId =:recordId];
        List<Map<String, Object>> history = new List<Map<String, Object>>();
        // Process steps for historical records
        for (ProcessInstanceStep step : steps) {
            Map<String, Object> entry = new Map<String, Object>();
            entry.put('id', step.Id);
            entry.put('approver', step.Actor?.Name);
            entry.put('status', step.StepStatus);
            entry.put('comment', step.Comments);
            entry.put('createdDate', step.CreatedDate);
            entry.put('isActionable', false); // Steps are historical, not actionable
            history.add(entry);
        }
        // Add pending work items for actionable records
        for (ProcessInstanceWorkitem item : workItems) {
            Map<String, Object> entry = new Map<String, Object>();
            entry.put('id', item.Id);
            entry.put('approver', item.Actor?.Name);
            entry.put('status', item.ProcessInstance?.Status);
            entry.put('comment', null); // No comments for pending work items
            entry.put('createdDate', item.CreatedDate);
            entry.put('isActionable', item.ActorId == currentUserId);
            history.add(entry);
        }
        return history;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching Approval History: ' + e.getMessage());
        }
    }
        
    @AuraEnabled
    public static void approveRecord(Id workItemId, String comment) {
        Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
        req.setAction('Approve');
        req.setWorkitemId(workItemId);
        req.setComments(comment); // Add the comment
        Approval.ProcessResult result = Approval.process(req);
        if (!result.isSuccess()) {
            throw new AuraHandledException('Error approving record: ' + result.getInstanceStatus());
        }
    }

    @AuraEnabled
    public static void rejectRecord(Id workItemId, String comment) {
        Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
        req.setAction('Reject');
        req.setWorkitemId(workItemId);
        req.setComments(comment); // Add the comment
        Approval.ProcessResult result = Approval.process(req);
        if (!result.isSuccess()) {
            throw new AuraHandledException('Error rejecting record: ' + result.getInstanceStatus());
        }
    }
}