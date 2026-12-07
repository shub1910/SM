public without sharing class DERTriggerHandler {
    
    /**
     * Handles logic after a Deal_Exception_Request__c record is updated
     * @param newDERs The list of new Deal_Exception_Request__c records
     * @param oldDERMap The map of old Deal_Exception_Request__c records
     */
    public static void handleAfterUpdate(List<Deal_Exception_Request__c> newDERs, Map<Id, Deal_Exception_Request__c> oldDERMap) {
        // Collect DERs that have been approved by VP or CEO
        Map<Id, String> approvedDERIdsWithType = new Map<Id, String>();
        
        for (Deal_Exception_Request__c der : newDERs) {
            Deal_Exception_Request__c oldDER = oldDERMap.get(der.Id);
            
            // Check if status changed to 'Pending for DER Team Approval' (VP approved)
            if (der.Status__c == 'Pending for DER Team Approval' && oldDER.Status__c != 'Pending for DER Team Approval') {
                approvedDERIdsWithType.put(der.Id, 'DER_VP_Approve');
            }
            
            // Check if status changed to 'Approved' (CEO approved)
            if (der.Status__c == 'Approved' && oldDER.Status__c != 'Approved') {
                approvedDERIdsWithType.put(der.Id, 'DER_CEO_Approve');
            }
        }
        
        // If we have approved DERs, update the associated inventory records
        if (!approvedDERIdsWithType.isEmpty()) {
            updateInventoryAllocateEndTime(approvedDERIdsWithType);
        }
    }

    // MS - V 1.1
    public static void handleBeforeInsert(List<Deal_Exception_Request__c> newDERs) {

        for (Deal_Exception_Request__c der : newDERs) {
            der.Sales_Executive__c = UserInfo.getUserId();
        }

        if(!newDERs.isEmpty()){
             updateSalesExecutives(newDERs);
        }

    }

    // MS - V 1.1
    public static void handleBeforeUpdate(List<Deal_Exception_Request__c> newDERs, Map<Id, Deal_Exception_Request__c> oldDERMap) {

        List<Deal_Exception_Request__c> changedRecords = new List<Deal_Exception_Request__c>();
        for (Deal_Exception_Request__c newRec : newDERs) {
            Deal_Exception_Request__c oldRec = oldDERMap.get(newRec.Id);


            if ( newRec.Sales_Executive__c != oldRec.Sales_Executive__c  ) {

                newRec.Chief_Sales_Officer__c = null;
                changedRecords.add(newRec);
            }
        }
    

        if (!changedRecords.isEmpty()) {
            updateSalesExecutives(changedRecords);
        }
    }
    
    // MS - V 1.1
    private static void updateSalesExecutives( List<Deal_Exception_Request__c> ders){

        Set<Id> userIds = new Set<Id>();
        for (Deal_Exception_Request__c s : ders) {
            if (s.Sales_Executive__c != null) userIds.add(s.Sales_Executive__c);
        }
    
        Map<Id, User> userMap = new Map<Id, User>((List<User>)Database.query(BookingCreatorConstants.USER_HIERARCHY_QUERY));

        for (Deal_Exception_Request__c der : ders) {

            if (der.Sales_Executive__c != null) {
                User u = userMap.get(der.Sales_Executive__c);
                BookingCreatorConstants.RoleHierarchy h = BookingCreatorConstants.getHierarchy(u);

                der.Director__c           = h.salesManager;
                der.Sales_VP__c           = h.headOfSales;
                der.Chief_Sales_Officer__c = h.cso != null ? h.cso : der.Chief_Sales_Officer__c;

            } else {
                der.Director__c           = null;
                der.Sales_VP__c           = null;
            }
        }
    }

    
    /**
     * Updates the Allocate_end_date_time__c on Inventory records related to approved DERs
     * @param approvedDERIdsWithType Map of Deal Exception Request IDs to approval type
     */
    private static void updateInventoryAllocateEndTime(Map<Id, String> approvedDERIdsWithType) {
        // Get all DER Units related to the approved DERs
        List<DER_Units__c> derUnits = [
            SELECT Id, Inventory__c, Deal_Exception_Request__c
            FROM DER_Units__c
            WHERE Deal_Exception_Request__c IN :approvedDERIdsWithType.keySet()
        ];
        
        // Create a map of DER ID to related inventory IDs
        Map<Id, Set<Id>> derToInventoryMap = new Map<Id, Set<Id>>();
        for (DER_Units__c unit : derUnits) {
            if (!derToInventoryMap.containsKey(unit.Deal_Exception_Request__c)) {
                derToInventoryMap.put(unit.Deal_Exception_Request__c, new Set<Id>());
            }
            derToInventoryMap.get(unit.Deal_Exception_Request__c).add(unit.Inventory__c);
        }
        
        // Get the hours values from custom metadata
        Map<String, DER_Release_Matrix__mdt> derReleaseMatrixByLabel = getDERReleaseMatrix();
        
        // Get current inventory records to compare values
        Set<Id> allInventoryIds = new Set<Id>();
        for (Set<Id> inventoryIds : derToInventoryMap.values()) {
            allInventoryIds.addAll(inventoryIds);
        }
        
        Map<Id, Inventory__c> currentInventoryMap = new Map<Id, Inventory__c>([
            SELECT Id, Allocate_end_date_time__c, Auto_Release__c
            FROM Inventory__c
            WHERE Id IN :allInventoryIds
        ]);
        
        // Update inventory records
        List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();
        
        for (Id derId : approvedDERIdsWithType.keySet()) {
            // Get the appropriate hours based on approval type
            String approvalType = approvedDERIdsWithType.get(derId);
            Integer releaseHours = 24; // Default to 24 hours
            
            if (derReleaseMatrixByLabel.containsKey(approvalType)) {
                releaseHours = (Integer)derReleaseMatrixByLabel.get(approvalType).Hrs__c;
            }
            
            // Get all inventory IDs for this DER
            if (derToInventoryMap.containsKey(derId)) {
                for (Id invId : derToInventoryMap.get(derId)) {
                    Inventory__c currentInv = currentInventoryMap.get(invId);
                    Inventory__c inventoryRec = new Inventory__c(Id = invId);
                   
                    // Update inventory status based on approval type
                    if (approvalType == 'DER_VP_Approve') {  
                        inventoryRec.Auto_Release__c = false; 
                        inventoryRec.Allocate_end_date_time__c = null;
                    } else if (approvalType == 'DER_CEO_Approve') { 
                        inventoryRec.Auto_Release__c = true;
                        
                        // Calculate new allocate end time
                        DateTime newEndTime = System.now().addHours(releaseHours);
                        
                        // If current end time exists and is later than our new calculated time, keep it
                        if (currentInv.Allocate_end_date_time__c != null && 
                            currentInv.Allocate_end_date_time__c > newEndTime) {
                            inventoryRec.Allocate_end_date_time__c = currentInv.Allocate_end_date_time__c;
                        } else {
                            inventoryRec.Allocate_end_date_time__c = newEndTime;
                        }
                        
                        inventoryRec.der_assigned_end_time__c = newEndTime;
                    }
                  
                    inventoriesToUpdate.add(inventoryRec);
                }
            }
        }
        
        // Perform update with partial success allowed
        if (!inventoriesToUpdate.isEmpty()) {
            try {
                Database.SaveResult[] results = Database.update(inventoriesToUpdate, false);
                
                // Log any errors for review
                for (Integer i = 0; i < results.size(); i++) {
                    if (!results[i].isSuccess()) {
                        System.debug('Error updating inventory: ' + results[i].getErrors());
                    }
                }
            } catch (Exception e) {
                System.debug('Exception occurred updating inventories: ' + e.getMessage());
            }
        }
    }
    
    /**
     * Gets DER Release Matrix custom metadata
     * @return Map of DER_Release_Matrix__mdt records by MasterLabel
     */
    private static Map<String, DER_Release_Matrix__mdt> getDERReleaseMatrix() {
        List<DER_Release_Matrix__mdt> lstDRM = [
            SELECT Id, MasterLabel, Hrs__c 
            FROM DER_Release_Matrix__mdt
        ];
        
        // Create a map with MasterLabel as the key
        Map<String, DER_Release_Matrix__mdt> derReleaseMatrixByLabel = new Map<String, DER_Release_Matrix__mdt>();
        
        // Populate the map
        for (DER_Release_Matrix__mdt derRecord : lstDRM) {
            derReleaseMatrixByLabel.put(derRecord.MasterLabel, derRecord);
        }
        
        return derReleaseMatrixByLabel;
    }
}