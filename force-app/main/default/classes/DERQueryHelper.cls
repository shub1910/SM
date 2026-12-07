public without sharing class DERQueryHelper {

    public static List<Inventory__c> getInventories(Set<String> inventoryIds) {
        if(inventoryIds == null || inventoryIds.isEmpty()) return new List<Inventory__c>();
        
        return [SELECT Id, Inventory_Status__c, Unit_Name__c, User__c FROM Inventory__c WHERE Id IN :inventoryIds FOR UPDATE];
        
     }

}