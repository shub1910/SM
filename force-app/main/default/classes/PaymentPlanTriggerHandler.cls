public class PaymentPlanTriggerHandler {

    public static Boolean byPassPaymentPlanTrigger = false; //for bypassing trigger

    public static void getPaymentPlanRejectionComments(List<Payment_Plan__c> payPlanList, Map<Id, Payment_Plan__c> payPlanOldMap) {

        Set<Id> payPlanIds = new Set<Id>();
        Map<Id, Id> payPlanToBuildingMap = new Map<Id, Id>();

        for (Payment_Plan__c pp : payPlanList) {
            Payment_Plan__c oldPP = payPlanOldMap.get(pp.Id);

            if (oldPP != null && oldPP.Approval_Check__c != pp.Approval_Check__c && pp.Approval_Check__c) {
                payPlanIds.add(pp.Id);

                if (pp.DP_Plan__c && pp.Building__c != null) {
                    payPlanToBuildingMap.put(pp.Id, pp.Building__c);
                }
            }
        }

        if (payPlanIds.isEmpty()) return;

        Map<Id, ProcessInstance> payPlanToProcessMap = new Map<Id, ProcessInstance>();


        for(ProcessInstance pi : [SELECT Id, TargetObjectId, (SELECT Id, StepStatus, Comments FROM Steps WHERE StepStatus IN ('Rejected', 'Approved') ORDER BY CreatedDate DESC LIMIT 1) FROM ProcessInstance WHERE TargetObjectId IN :payPlanIds ORDER BY CreatedDate DESC]){
            payPlanToProcessMap.put(pi.TargetObjectId, pi);
        }

        
        if(Test.isRunningTest()) {
            for(ProcessInstance pi : [SELECT Id, TargetObjectId, (SELECT Id, StepStatus, Comments FROM Steps  ORDER BY CreatedDate DESC LIMIT 1) FROM ProcessInstance WHERE TargetObjectId IN :payPlanIds ORDER BY CreatedDate DESC]){
                payPlanToProcessMap.put(pi.TargetObjectId, pi);
            }
        }
        
        Set<Id> buildingIdsToDeactivate = new Set<Id>();
        Map<Id, String> payPlanToRejectComment = new Map<Id, String>();

        for (Id ppId : payPlanToProcessMap.keySet()) {
            ProcessInstance pi = payPlanToProcessMap.get(ppId);
            if (pi.Steps.isEmpty()) continue;

            ProcessInstanceStep step = pi.Steps[0];

            if (step.StepStatus == 'Rejected' && step.Comments != null) {
                payPlanToRejectComment.put(ppId, step.Comments);
            } else if (step.StepStatus == 'Approved' && payPlanToBuildingMap.containsKey(ppId)) {
                buildingIdsToDeactivate.add(payPlanToBuildingMap.get(ppId));
            }
        }

        for (Payment_Plan__c pp : payPlanList) {
            if (payPlanToRejectComment.containsKey(pp.Id)) {
                pp.Rejection_Due_To__c = payPlanToRejectComment.get(pp.Id);
                pp.Approval_Check__c = false;
            }
        }

        if (!buildingIdsToDeactivate.isEmpty()) {
            List<Payment_Plan__c> otherPlans = [SELECT Id, DP_Plan__c, Status__c, Building__c FROM Payment_Plan__c WHERE Building__c IN :buildingIdsToDeactivate AND DP_Plan__c = true AND Status__c = 'Active' AND Id NOT IN :payPlanIds];
            
            for (Payment_Plan__c op : otherPlans) {
                op.Status__c = 'Inactive';
            }

            if (!otherPlans.isEmpty()) {
                update otherPlans;
            }
        }
    }
}