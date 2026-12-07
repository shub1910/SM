// Batch class for processing customer unit other charges for ALL customer units
public virtual class CustomerUnitOtherChargesBatch implements Database.Batchable<sObject>, Database.Stateful {
    private Integer totalProcessed = 0;
    private Integer totalInserted = 0;
    private Integer totalUpdated = 0;
    
    public virtual Database.QueryLocator start(Database.BatchableContext bc) {
        // Query all customer units regardless of booking
        return Database.getQueryLocator([
            SELECT Id, Project__c, Unit_Price_Number__c, Registration_Fees_Number__c, Other_Charges_Number__c, Selling_Price_Number__c
            FROM Customer_Unit__c
            WHERE Project__c != null
        ]);
    }
    
    public void execute(Database.BatchableContext bc, List<Customer_Unit__c> scope) {
        // Get all the project IDs from the customer units
        Set<Id> projectIds = new Set<Id>();
        Map<Id, List<Customer_Unit__c>> projectToUnitsMap = new Map<Id, List<Customer_Unit__c>>();
        
        for(Customer_Unit__c unit : scope) {
            if(unit.Project__c != null) {
                projectIds.add(unit.Project__c);
                
                if(!projectToUnitsMap.containsKey(unit.Project__c)) {
                    projectToUnitsMap.put(unit.Project__c, new List<Customer_Unit__c>());
                }
                projectToUnitsMap.get(unit.Project__c).add(unit);
            }
        }
        
        // Get the Other Charges for these projects
        Map<Id, List<Other_Charges__c>> projectToChargesMap = getOtherCharges(projectIds);
        
        // Get existing Customer Unit Other Charges to avoid duplicates
        Set<Id> unitIds = new Set<Id>();
        for(Customer_Unit__c unit : scope) {
            unitIds.add(unit.Id);
        }
        
        // Map to store existing charges for each unit
        Map<Id, Set<Id>> unitToExistingChargesMap = new Map<Id, Set<Id>>();
        
        // Maps to store registration fees and sum of other charges by unit
        Map<Id, Decimal> unitToRegistrationFeesMap = new Map<Id, Decimal>();
        Map<Id, Decimal> unitToOtherChargesSumMap = new Map<Id, Decimal>();
        
        // Query existing charges and calculate sums
        for(Customer_Unit_Other_Charges__c existingCharge : [
            SELECT Id, Customer_Unit__c, Other_Charge__c, Amount__c, Charges_Name__c
            FROM Customer_Unit_Other_Charges__c
            WHERE Customer_Unit__c IN :unitIds
        ]) {
            // Track existing charges to avoid duplicates
            if(!unitToExistingChargesMap.containsKey(existingCharge.Customer_Unit__c)) {
                unitToExistingChargesMap.put(existingCharge.Customer_Unit__c, new Set<Id>());
                unitToRegistrationFeesMap.put(existingCharge.Customer_Unit__c, 0);
                unitToOtherChargesSumMap.put(existingCharge.Customer_Unit__c, 0);
            }
            unitToExistingChargesMap.get(existingCharge.Customer_Unit__c).add(existingCharge.Other_Charge__c);
            
            // Calculate sums for each unit
            if(existingCharge.Charges_Name__c == 'Registration Fees') {
                Decimal currentValue = unitToRegistrationFeesMap.get(existingCharge.Customer_Unit__c) ?? 0;
                unitToRegistrationFeesMap.put(existingCharge.Customer_Unit__c, (currentValue + existingCharge.Amount__c).setScale(2));
            } else {
                // Add to total other charges (excluding registration fees)
                Decimal currentTotal = unitToOtherChargesSumMap.get(existingCharge.Customer_Unit__c) ?? 0;
                unitToOtherChargesSumMap.put(existingCharge.Customer_Unit__c, (currentTotal + existingCharge.Amount__c).setScale(2));
            }
        }
        
        // Create Customer Unit Other Charges for units that don't have them
        List<Customer_Unit_Other_Charges__c> chargesToInsert = new List<Customer_Unit_Other_Charges__c>();
        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
        
        // Track new registration fees and other charges from newly created charges
        Map<Id, Decimal> newRegistrationFeesMap = new Map<Id, Decimal>();
        Map<Id, Decimal> newOtherChargesSumMap = new Map<Id, Decimal>();
        
        for(Id projectId : projectToUnitsMap.keySet()) {
            List<Other_Charges__c> otherCharges = projectToChargesMap.get(projectId);
            if(otherCharges == null || otherCharges.isEmpty()) continue;
            
            for(Customer_Unit__c unit : projectToUnitsMap.get(projectId)) {
                // Initialize tracking maps for this unit if needed
                if(!unitToExistingChargesMap.containsKey(unit.Id)) {
                    unitToExistingChargesMap.put(unit.Id, new Set<Id>());
                }
                if(!unitToRegistrationFeesMap.containsKey(unit.Id)) {
                    unitToRegistrationFeesMap.put(unit.Id, 0);
                }
                if(!unitToOtherChargesSumMap.containsKey(unit.Id)) {
                    unitToOtherChargesSumMap.put(unit.Id, 0);
                }
                if(!newRegistrationFeesMap.containsKey(unit.Id)) {
                    newRegistrationFeesMap.put(unit.Id, 0);
                }
                if(!newOtherChargesSumMap.containsKey(unit.Id)) {
                    newOtherChargesSumMap.put(unit.Id, 0);
                }
                
                Set<Id> existingChargeIds = unitToExistingChargesMap.get(unit.Id);
                
                for(Other_Charges__c oc : otherCharges) {
                    // Skip if this charge already exists for this unit
                    if(existingChargeIds.contains(oc.Id)) continue;
                    
                    // Create the charge using the existing logic
                    Customer_Unit_Other_Charges__c newCharge = createCustomerUnitOtherCharge(unit, oc);
                    if(newCharge != null) {
                        // Ensure amount has scale of 2
                        newCharge.Amount__c = newCharge.Amount__c.setScale(2);
                        
                        chargesToInsert.add(newCharge);
                        
                        // Track the charge amounts for fields to update
                        if(oc.Charges_Name__c == 'Registration Fees') {
                            Decimal currentValue = newRegistrationFeesMap.get(unit.Id);
                            newRegistrationFeesMap.put(unit.Id, (currentValue + newCharge.Amount__c).setScale(2));
                        } else {
                            // Add to total other charges (excluding registration fees)
                            Decimal currentTotal = newOtherChargesSumMap.get(unit.Id);
                            newOtherChargesSumMap.put(unit.Id, (currentTotal + newCharge.Amount__c).setScale(2));
                        }
                    }
                }
            }
        }
        
        // Insert the new charges
        if(!chargesToInsert.isEmpty()) {
            insert chargesToInsert;
            totalInserted += chargesToInsert.size();
            System.debug('Inserted ' + chargesToInsert.size() + ' Customer Unit Other Charges');
        }
        
        // Now update the customer units with the registration fees and other charges sum
        for(Customer_Unit__c unit : scope) {
            Decimal existingRegistrationFees = unitToRegistrationFeesMap.get(unit.Id) ?? 0;
            Decimal newRegistrationFees = newRegistrationFeesMap.get(unit.Id) ?? 0;
            Decimal existingOtherCharges = unitToOtherChargesSumMap.get(unit.Id) ?? 0;
            Decimal newOtherCharges = newOtherChargesSumMap.get(unit.Id) ?? 0;
            
            // Calculate the total registration fees and other charges
            Decimal totalRegistrationFees = (existingRegistrationFees + newRegistrationFees).setScale(2);
            Decimal totalOtherCharges = (existingOtherCharges + newOtherCharges).setScale(2);
            
            // Check if we need to update this unit
            if(unit.Registration_Fees_Number__c != totalRegistrationFees || 
               unit.Other_Charges_Number__c != totalOtherCharges) {
                
                unit.Registration_Fees_Number__c = totalRegistrationFees;
                unit.Other_Charges_Number__c = totalOtherCharges;
                unitsToUpdate.add(unit);
            }
        }
        
        // Update units
        if(!unitsToUpdate.isEmpty()) {
            update unitsToUpdate;
            totalUpdated += unitsToUpdate.size();
            System.debug('Updated ' + unitsToUpdate.size() + ' Customer Units with registration fees and other charges');
        }
        
        totalProcessed += scope.size();
    }
    
    public void finish(Database.BatchableContext bc) {
        System.debug('CustomerUnitOtherChargesBatch completed. Processed ' + totalProcessed + 
                    ' units. Inserted ' + totalInserted + ' charges. Updated ' + totalUpdated + ' units.');
        
        // Create a task for the user who ran the batch
        Task t = new Task(
            Subject = 'Customer Unit Other Charges Processing Complete',
            Description = 'Processed ' + totalProcessed + ' customer units.\n' +
                         'Created ' + totalInserted + ' other charges.\n' +
                         'Updated ' + totalUpdated + ' customer units with registration fees and other charges.',
            Status = 'Completed',
            Priority = 'Normal',
            OwnerId = UserInfo.getUserId()
        );
        insert t;
    }
    
    // Helper methods
    private static Map<Id, List<Other_Charges__c>> getOtherCharges(Set<Id> projectIds) {
        Map<Id, List<Other_Charges__c>> projectToChargesMap = new Map<Id, List<Other_Charges__c>>();
        
        for(Other_Charges__c charge : [
            SELECT Id, Charges_for_CRM__c, CRM_Process__c, Charges_Name__c,
                   Calculation_Type__c, Rate__c, Price_Number__c, Project__c
            FROM Other_Charges__c
            WHERE Project__c IN :projectIds
            AND Charges_for_CRM__c = false
        ]) {
            if(!projectToChargesMap.containsKey(charge.Project__c)) {
                projectToChargesMap.put(charge.Project__c, new List<Other_Charges__c>());
            }
            projectToChargesMap.get(charge.Project__c).add(charge);
        }
        
        return projectToChargesMap;
    }
    
    private static Customer_Unit_Other_Charges__c createCustomerUnitOtherCharge(
        Customer_Unit__c unit,
        Other_Charges__c oc
    ) {
        // Skip if percentage calculation and rate is null
        if((oc.Calculation_Type__c == 'Percentage' || 
            oc.Calculation_Type__c == '% of Basic' || 
            (oc.Calculation_Type__c != null && oc.Calculation_Type__c.contains('%'))) && 
           oc.Rate__c == null) {
            return null;
        }
        
        // Calculate charge amount based on calculation type
        Decimal chargeAmount;
        
        if(oc.Calculation_Type__c == 'Percentage' || 
           oc.Calculation_Type__c == '% of Basic' || 
           (oc.Calculation_Type__c != null && oc.Calculation_Type__c.contains('%'))) {
            chargeAmount = (unit.Selling_Price_Number__c * oc.Rate__c / 100).setScale(2);
        } else {
            chargeAmount = oc.Price_Number__c != null ? oc.Price_Number__c.setScale(2) : 0.00;
        }
            
        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Charges_Name__c = oc.Charges_Name__c,
            Other_Charge__c = oc.Id,
            Amount__c = chargeAmount,
            Type__c = oc.Calculation_Type__c,
            Rate__c = oc.Rate__c,
            Customer_Unit__c = unit.Id
        );
        
        // Ensure the Type__c field is set correctly
        if(oc.Calculation_Type__c == 'Amount') {
            charge.Type__c = 'Amount';
        } else {
            charge.Type__c = 'Percentage';
        }
        
        return charge;
    }
}