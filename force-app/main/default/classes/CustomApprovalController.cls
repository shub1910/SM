public with sharing class CustomApprovalController {
    
    public class ApprovalStep {
        @AuraEnabled public Id Id;
        @AuraEnabled public String stepName;
        @AuraEnabled public Datetime dateAssigned;
        @AuraEnabled public String status;
        @AuraEnabled public String approver;
        @AuraEnabled public Id approverId;
        @AuraEnabled public String comments;
        @AuraEnabled public Boolean isCurrent;
    }

    public class ApprovalWrapper {
        @AuraEnabled public List<ApprovalStep> steps;
        @AuraEnabled public Boolean canApproveOrReject;
    }

    @AuraEnabled(cacheable=true)
    public static ApprovalWrapper getApprovalData(Id recId) {
        ApprovalWrapper wrap = new ApprovalWrapper();
    
        List<ProcessInstance> instances = [
            SELECT Id, Status,
                   (SELECT Id, StepStatus, Comments, ActorId, Actor.Name,
                           CreatedDate, StepNodeId
                    FROM Steps ORDER BY CreatedDate DESC)
            FROM ProcessInstance
            WHERE TargetObjectId = :recId
            ORDER BY CreatedDate DESC
        ];

        if (instances.isEmpty()) return wrap;

        Set<Id> stepNodeIds = new Set<Id>();
        for (ProcessInstance pi : instances)
            for (ProcessInstanceStep s : pi.Steps)
                if (s.StepNodeId != null) stepNodeIds.add(s.StepNodeId);

        Map<Id, String> nodeNameMap = new Map<Id, String>();
        if (!stepNodeIds.isEmpty()) {
            for (ProcessNode pn : [
                SELECT Id, Name FROM ProcessNode WHERE Id IN :stepNodeIds
            ]) {
                nodeNameMap.put(pn.Id, pn.Name);
            }
        }

        // current approval step
        Map<Id, ProcessInstanceWorkitem> workItemsByInstance = new Map<Id, ProcessInstanceWorkitem>();
        for (ProcessInstanceWorkitem wi : [
            SELECT Id, ProcessInstanceId, ActorId, Actor.Name, CreatedDate 
            FROM ProcessInstanceWorkitem
            WHERE ProcessInstance.TargetObjectId = :recId
        ]) {
            workItemsByInstance.put(wi.ProcessInstanceId, wi);
        }

        List<ApprovalStep> stepList = new List<ApprovalStep>();
        Boolean canApprove = false;

        for (ProcessInstance pi : instances) {

            ProcessInstanceWorkitem wi = workItemsByInstance.get(pi.Id);
            system.debug('***ProcessInstanceWorkitem wi : ' +wi);

            // If process is still pending but no completed steps yet, ensure we show the pending row
            if (pi.Status == 'Pending') {
                ApprovalStep current = new ApprovalStep();
                current.stepName = 'Current Pending Step';
                current.dateAssigned = wi.CreatedDate;
                current.status = 'Pending';
                current.approver = wi.Actor.Name;
                current.approverId = wi.ActorId;
                current.isCurrent = true;
                stepList.add(current);
            }

            for (ProcessInstanceStep s : pi.Steps) {
                ApprovalStep dto = new ApprovalStep();
                dto.Id = s.Id;
                dto.stepName = nodeNameMap.get(s.StepNodeId);
                dto.dateAssigned = s.CreatedDate;
                dto.status = s.StepStatus;
                dto.approver = s.Actor != null ? s.Actor.Name : '—';
                dto.approverId = s.ActorId;
                dto.comments = s.Comments;
                dto.isCurrent = (wi != null && wi.ActorId == s.ActorId && s.StepStatus == 'Pending');

                if (dto.isCurrent && wi.ActorId == UserInfo.getUserId()) {
                    canApprove = true;
                }
                stepList.add(dto);
            }
        }

        system.debug('***stepList : ' +stepList);
        wrap.steps = stepList;
        wrap.canApproveOrReject = canApprove;
        return wrap;
    }

    // Approve / Reject Action
    @AuraEnabled
    public static void processApprovalAction(Id recId, String actionType, String comments) {
        if (String.isBlank(comments)) {
            throw new AuraHandledException('Comments are mandatory when approving or rejecting.');
        }

        ProcessInstanceWorkitem wi = [
            SELECT Id, ActorId 
            FROM ProcessInstanceWorkitem
            WHERE ProcessInstance.TargetObjectId = :recId
            LIMIT 1
        ];
        
        string ActorId = wi.ActorId;
        boolean userMatched = FALSE;
        Id currentUserId = UserInfo.getUserId();

        List<User> userRecList = [SELECT Id, Profile.Name FROM User WHERE Id = :currentUserId AND Profile.Name = 'System administrator'];
        if(userRecList != null && userRecList.size() > 0 && userRecList[0].Id != null)
        {
            userMatched = true;
        }
        else if(ActorId == currentUserId){
            userMatched = true;
        }
        else if(ActorId.startsWith('00G')) {
                List<GroupMember> groupMembers = [SELECT UserOrGroupId FROM GroupMember WHERE GroupId = :ActorId];
             
                for(GroupMember loopgp : groupMembers)
                { if(loopgp.UserOrGroupId == currentUserId) userMatched = true; }
        }
        system.debug('*** userMatched log: ' +ActorId +'-'+currentUserId);
        if(!userMatched) throw new AuraHandledException('You are not assigned to approve or reject this record.');

        Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
        req.setWorkitemId(wi.Id);
        req.setComments(comments);
        req.setAction(actionType);

        system.debug('***req : ' +req);

        Approval.ProcessResult result = Approval.process(req);
        if (!result.isSuccess()) {
            throw new AuraHandledException('Approval action failed.');
        }
    }
}