public with sharing class UpdateCustomerUnitKeysController {
    
    @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getCustomerUnit(Id caseId) {

        Case c = [
            SELECT Existing_Customer_Unit__c
            FROM Case
            WHERE Id = :caseId
        ];
        
        if (c.Existing_Customer_Unit__c == null) {
            return null;
        }
        
        return [
            SELECT Id,
                   Main_Door_Keys__c,
                   Access_Cards__c,
                   Owner_s_Manual__c,
                   HandOver_Pack__c,
                   Kitchen_Appliance_Warranty__c
            FROM Customer_Unit__c
            WHERE Id = :c.Existing_Customer_Unit__c
        ];
    }
    
    @AuraEnabled
    public static void updateCustomerUnitAndCase(
        Customer_Unit__c unit,
        Id caseId
    ) {

        // Update Customer Unit
        if (unit != null && unit.Id != null) {
            update unit;
        }
        
        Case c = new Case();
        c.Id = caseId;
        Boolean hasCaseUpdates = false;
        
        if (unit != null && unit.Main_Door_Keys__c != null) {
            c.Main_Door_Keys__c = unit.Main_Door_Keys__c;
            hasCaseUpdates = true;
        }
        
        if (unit != null && unit.Access_Cards__c != null) {
            c.Access_Cards__c = unit.Access_Cards__c;
            hasCaseUpdates = true;
        }
        
        if (unit != null && unit.Owner_s_Manual__c != null) {
            c.Owner_s_Manual__c = unit.Owner_s_Manual__c;
            hasCaseUpdates = true;
        }
        
        if (unit != null && unit.HandOver_Pack__c != null) {
            c.HandOver_Pack__c = unit.HandOver_Pack__c;
            hasCaseUpdates = true;
        }
        
        if (unit != null && unit.Kitchen_Appliance_Warranty__c != null) {
            c.Kitchen_Appliance_Warranty__c = unit.Kitchen_Appliance_Warranty__c;
            hasCaseUpdates = true;
        }
        
        if (caseId != null && hasCaseUpdates) {
            update c;
        }
    }
}