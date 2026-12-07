public class InventoryApprovalEmailJob implements Queueable {
    private Set<Id> inventoryIds;

    public InventoryApprovalEmailJob(Set<Id> inventoryIds) {
        this.inventoryIds = inventoryIds;
    }

    public void execute(QueueableContext context) {
    
        List<ProcessInstanceWorkitem> workitems = [
            SELECT Id, ProcessInstance.TargetObjectId, ActorId, Actor.Name
            FROM ProcessInstanceWorkitem
            WHERE ProcessInstance.TargetObjectId IN :inventoryIds
        ];

        System.debug('Workitems ' + workitems);

        Map<Id, Id> invIdToActorIdMap = new Map<Id, Id>();
        for (ProcessInstanceWorkitem item : workitems) {
            invIdToActorIdMap.put(item.ProcessInstance.TargetObjectId, item.ActorId);
        }
        System.debug('invIdToActorIdMap ' + invIdToActorIdMap);

        if (!invIdToActorIdMap.isEmpty()) {
            SendEmailNotifyAprrovers.SendEmailToAprrovers(invIdToActorIdMap);
        }
    }
}