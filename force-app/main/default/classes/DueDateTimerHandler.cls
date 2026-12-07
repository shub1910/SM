public without sharing class DueDateTimerHandler {
    

    @AuraEnabled
    public static string manageLapsedPayment(String recordId) {
        try {


            if(String.isNotEmpty(recordId)) {
                List<Sales_Booking__c> salesBooking = [SELECT Id, Deal_status__c, 
                                                      (SELECT Id, Status FROM OpenActivities WHERE Status = 'Open'), 
                                                      (SELECT Id, Status__c, Inventory__c FROM Customer_Units__r) 
                                                      FROM Sales_Booking__c 
                                                      WHERE Id =:recordId LIMIT 1];
                System.debug('salesBooking ==>'+ JSON.serialize(salesBooking));

                Set<Id> invSet = new Set<Id> ();
                List<Customer_Unit__c> cuToUpdateList = new List<Customer_Unit__c> ();
                Set<Id> taskToUpdate = new Set<Id> ();
                // Boolean UpdateSB = false;

                for(Sales_Booking__c sb:salesBooking) {
                    if(sb.Deal_Status__c == 'Under Verification') {
                        sb.Deal_Status__c = 'Timed Out';

                        if(!sb.OpenActivities.isEmpty()) {
                            for(OpenActivity sbtask :sb.OpenActivities) {
                                taskToUpdate.add(sbtask.Id);
                            }
                        }

                        // if(!sb.Customer_Units__r.isEmpty()) {
                        //     for(Customer_Unit__c cu :sb.Customer_Units__r) {
                        //         Customer_Unit__c cuToUpdate = new Customer_Unit__c ();
                        //         cuToUpdate.Status__c = 'Timed Out';
                        //         cuToUpdate.Id = cu.Id;
                        //         cuToUpdateList.add(cuToUpdate);
                        //         invSet.add(cu.Inventory__c);
                        //     }
                        // }
                        // UpdateSB = true;
                    }
                }

                // if(UpdateSB) {

                    if(!taskToUpdate.isEmpty()) {
                        List<Task> taskListToUpdate = [SELECT Id, Status, Description FROM Task WHERE ID IN:taskToUpdate];
                        user usr=[SELECT Id,Username,  Profile.Name  FROM user where Name= 'System User' limit 1];
                        System.debug('taskListToUpdate ==>'+ JSON.serialize(taskListToUpdate));
                        for(Task t :taskListToUpdate) {
                            t.OwnerId=usr.Id;
                            t.Status = 'Auto Rejected';
                            t.Description = 'Token Payment Timed Out';
                        }
                        UPDATE taskListToUpdate;
                    }
    
                    UPDATE salesBooking;
    
                    if(!cuToUpdateList.isEmpty()) {
                        UPDATE cuToUpdateList;
                    }
                    
                    // if(!invSet.isEmpty()) {
                    //     List<Inventory__c> inventoryList = [SELECT Id, Inventory_Status__c FROM Inventory__c WHERE Id IN:invSet];
                    //     System.debug('inventoryList ==>'+ JSON.serialize(inventoryList));
                    //     for (Inventory__c inv :inventoryList) {
                    //         inv.Inventory_Status__c = 'Available';
                    //     }
                    //     UPDATE inventoryList; 
                    // }
                // }
            }
            return 'Success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

}