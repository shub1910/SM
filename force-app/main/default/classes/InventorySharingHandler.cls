public class InventorySharingHandler {
    
    public static void handleInventorySharing(List<Inventory__c> newInventories, Map<Id, Inventory__c> oldInventoriesMap) {
        // Lists to store records for DML operations
        List<Inventory__Share> sharesToInsert = new List<Inventory__Share>();
        List<Inventory__Share> sharesToDelete = new List<Inventory__Share>();
        
        // Find inventories where User__c changed or Inventory_Status__c changed to/from 'Assigned'
        Set<Id> inventoryIdsWithChanges = new Set<Id>();
        Map<Id, Id> inventoryToNewUserMap = new Map<Id, Id>();
        Map<Id, Id> inventoryToOldUserMap = new Map<Id, Id>();
        
        for (Inventory__c newInv : newInventories) {
            Inventory__c oldInv = oldInventoriesMap.get(newInv.Id);
            
            // Check if User__c changed OR status changed to/from 'Assigned'
            boolean userChanged = (newInv.User__c != oldInv.User__c);
           
                                    
            if (userChanged ) {
                inventoryIdsWithChanges.add(newInv.Id);
                
                // Track new and old users
                if (newInv.User__c != null) {
                    inventoryToNewUserMap.put(newInv.Id, newInv.User__c);
                }
                
                if ( oldInv.User__c != null) {
                    inventoryToOldUserMap.put(oldInv.Id, oldInv.User__c);
                }
            }
        }
        
        // If no relevant changes, exit
        if (inventoryIdsWithChanges.isEmpty()) {
            return;
        }
        
        // Query existing sharing records
        Map<String, Inventory__Share> existingShares = new Map<String, Inventory__Share>();
        for (Inventory__Share share : [SELECT Id, ParentId, UserOrGroupId, AccessLevel, RowCause 
                                      FROM Inventory__Share 
                                      WHERE ParentId IN :inventoryIdsWithChanges 
                                      AND RowCause = 'Manual']) {
            // Create a composite key of ParentId + UserOrGroupId
            String key = share.ParentId + '-' + share.UserOrGroupId;
            existingShares.put(key, share);
        }
        
        // Process each inventory that needs sharing changes
        for (Id invId : inventoryIdsWithChanges) {
            // Handle old user - remove sharing if exists
            if (inventoryToOldUserMap.containsKey(invId)) {
                Id oldUserId = inventoryToOldUserMap.get(invId);
                String oldKey = invId + '-' + oldUserId;
                
                if (existingShares.containsKey(oldKey)) {
                    sharesToDelete.add(existingShares.get(oldKey));
                }
            }
            
            // Handle new user - add sharing if needed
            if (inventoryToNewUserMap.containsKey(invId)) {
                Id newUserId = inventoryToNewUserMap.get(invId);
                String newKey = invId + '-' + newUserId;
                
                if (!existingShares.containsKey(newKey)) {
                    Inventory__Share invShare = new Inventory__Share();
                    invShare.ParentId = invId;
                    invShare.UserOrGroupId = newUserId;
                    invShare.AccessLevel = 'Edit';
                    invShare.RowCause = 'Manual';
                    
                    sharesToInsert.add(invShare);
                }
            }
        }
        
        // Execute DML operations with error handling
        if (!sharesToDelete.isEmpty()) {
            try {
                Database.DeleteResult[] deleteResults = Database.delete(sharesToDelete, false);
                logResults(deleteResults, sharesToDelete, 'Delete');
            } catch (Exception e) {
                System.debug('Error deleting sharing records: ' + e.getMessage());
            }
        }
        
        if (!sharesToInsert.isEmpty()) {
            try {
                Database.SaveResult[] insertResults = Database.insert(sharesToInsert, false);
                logResults(insertResults, sharesToInsert, 'Insert');
            } catch (Exception e) {
                System.debug('Error inserting sharing records: ' + e.getMessage());
            }
        }
    }
    
    // Helper method to log results of DML operations
    private static void logResults(Database.SaveResult[] results, List<Inventory__Share> shares, String operation) {
        Integer successCount = 0;
        Integer errorCount = 0;
        
        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult sr = results[i];
            if (sr.isSuccess()) {
                successCount++;
            } else {
                errorCount++;
                Inventory__Share share = shares[i];
                String errorMsg = sr.getErrors()[0].getMessage();
                
                System.debug('ERROR ' + operation + ' sharing: Inventory ID=' + share.ParentId + 
                           ', User/Group ID=' + share.UserOrGroupId + 
                           ', Error=' + errorMsg);
            }
        }
        
        System.debug(operation + ' sharing results: ' + successCount + ' success, ' + errorCount + ' failed');
    }
    
    // Overloaded method for delete results
    private static void logResults(Database.DeleteResult[] results, List<Inventory__Share> shares, String operation) {
        Integer successCount = 0;
        Integer errorCount = 0;
        
        for (Integer i = 0; i < results.size(); i++) {
            Database.DeleteResult dr = results[i];
            if (dr.isSuccess()) {
                successCount++;
            } else {
                errorCount++;
                Inventory__Share share = shares[i];
                String errorMsg = dr.getErrors()[0].getMessage();
                
                System.debug('ERROR ' + operation + ' sharing: Inventory ID=' + share.ParentId + 
                           ', User/Group ID=' + share.UserOrGroupId + 
                           ', Error=' + errorMsg);
            }
        }
        
        System.debug(operation + ' sharing results: ' + successCount + ' success, ' + errorCount + ' failed');
    }
}