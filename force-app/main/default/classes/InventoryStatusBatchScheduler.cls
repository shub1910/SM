public class InventoryStatusBatchScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable {

    private List<Id> inventoryIds = new List<Id>();

    public void execute(SchedulableContext sc) {
        Database.executeBatch(this, 200);
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Datetime twoHoursAgo = Datetime.now().addHours(-2);
        Datetime now = DateTime.now();
        String query = 'SELECT Id, Allocate_end_date_time__c, Inventory_Status__c,prior_generic_inv__c,prior_inv_status__c,Generic_Inventory__c FROM Inventory__c ' +
                       'WHERE (Inventory_Status__c = \'Assigned\' AND Allocate_end_date_time__c <= :now '
                       +'AND Auto_Release__c = true) OR  (der_assigned_end_time__c != null AND  der_assigned_end_time__c <= :now) ' ;
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<Inventory__c> scope) {
        List<Inventory__c> toUpdate = new List<Inventory__c>();

        for (Inventory__c inv : scope) {
            if (inv.Allocate_end_date_time__c != null && inv.Allocate_end_date_time__c <= Datetime.now()) {
                inv.Inventory_Status__c = 'Restricted';
                inv.Restriction_Category__c = 'Inv Control';
                inv.Allocate_start_date_time__c = null;
                inv.Allocate_end_date_time__c = null;
                inv.User__c = null;
                inv.Auto_Released_Date_Time__c = System.now();
                toUpdate.add(inv);
                inventoryIds.add(inv.Id);
            }else if(inv.der_assigned_end_time__c != null && inv.der_assigned_end_time__c <= Datetime.now()){
                inv.Inventory_Status__c = inv.prior_inv_status__c;                inv.Generic_Inventory__c = inv.prior_generic_inv__c;
            }
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    public void finish(Database.BatchableContext bc) {
        if (!inventoryIds.isEmpty()) {
            List<Inventory__share> sharesToDelete = [SELECT Id, RowCause, AccessLevel  FROM Inventory__share WHERE ParentId IN :inventoryIds 
                AND RowCause = :Schema.Inventory__share.RowCause.Manual];

            if (!sharesToDelete.isEmpty()) {
                DELETE sharesToDelete;
            }
        }
    }
}