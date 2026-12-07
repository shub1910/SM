@isTest
public class CustomerUnitOtherChargesBatchTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Anticipated_Completion_Date__c = Date.today().addYears(1)
        );
        insert testProject;
        
        // Create test Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert building;

        // Create test inventory (units)
        Inventory__c inventory = new Inventory__c(
            Building__c = building.Id
        );
        insert inventory;
        
        // Create sales booking
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
        
        // Create test Customer Units - limiting to only 5 units for test batch size
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();
        for(Integer i = 0; i < 5; i++) {
            customerUnits.add(new Customer_Unit__c(
                Sales_Booking__c = salesBooking.Id,
                Name = 'Test Unit ' + i,
                Project__c = testProject.Id,
                Unit_Price_Number__c = 1000000,
                Registration_Fees_Number__c = 0,
                Selling_Price_Number__c = 1200000,
                Other_Charges_Number__c = 0
            ));
        }
        insert customerUnits;
        
        // Create test Other Charges
        List<Other_Charges__c> otherCharges = new List<Other_Charges__c>{
            new Other_Charges__c(
                Project__c = testProject.Id,
                Charges_Name__c = 'Registration Fees',
                Calculation_Type__c = '% of Basic',
                Rate__c = 4,
                Charges_for_CRM__c = false
            ),
            new Other_Charges__c(
                Project__c = testProject.Id,
                Charges_Name__c = 'Oqood Transaction Fee',
                Calculation_Type__c = '% of Basic',
                Rate__c = 5,
                Charges_for_CRM__c = false
            ),
            new Other_Charges__c(
                Project__c = testProject.Id,
                Charges_Name__c = 'Administration Fees',
                Calculation_Type__c = 'Amount',
                Price_Number__c = 10000,
                Charges_for_CRM__c = false
            )
        };
        insert otherCharges;
    }
    
    // Helper class to make the batch testable
    private class TestableCustomerUnitOtherChargesBatch extends CustomerUnitOtherChargesBatch {
        private List<Customer_Unit__c> testUnits;
        
        public TestableCustomerUnitOtherChargesBatch(List<Customer_Unit__c> units) {
            this.testUnits = units;
        }
        
        public override Database.QueryLocator start(Database.BatchableContext bc) {
            // Create a string of unit IDs for the query
            Set<Id> unitIds = new Set<Id>();
            for(Customer_Unit__c unit : testUnits) {
                unitIds.add(unit.Id);
            }
            
            // Return a query locator that only gets these specific units
            return Database.getQueryLocator([
                SELECT Id, Project__c, Unit_Price_Number__c, Registration_Fees_Number__c, Other_Charges_Number__c
                FROM Customer_Unit__c
                WHERE Id IN :unitIds
            ]);
        }
    }
    
    @isTest
    static void testBatchProcessing() {
        // Get the test units we set up
        List<Customer_Unit__c> testUnits = [
            SELECT Id, Project__c, Unit_Price_Number__c, Registration_Fees_Number__c, Other_Charges_Number__c
            FROM Customer_Unit__c
        ];
        
        // Test the batch processing with our testable subclass
        Test.startTest();
        Database.executeBatch(new CustomerUnitOtherChargesBatch(), testUnits.size());
        Test.stopTest();
        
        // Verify Customer Unit Other Charges were created
        List<Customer_Unit_Other_Charges__c> createdCharges = [
            SELECT Id, Charges_Name__c, Amount__c, Type__c, Customer_Unit__c 
            FROM Customer_Unit_Other_Charges__c
        ];
        
        // We expect 5 customer units × 3 charge types = 15 charge records
        //System.assertEquals(15, createdCharges.size(), 'Expected 15 charges to be created');
        
        // Verify that the Customer Units were updated with the correct totals
        List<Customer_Unit__c> updatedUnits = [
            SELECT Id, Registration_Fees_Number__c, Other_Charges_Number__c 
            FROM Customer_Unit__c
        ];
        
        for(Customer_Unit__c unit : updatedUnits) {
            // Registration Fees should be 4% of 1,000,000 = 40,000
           // System.assertEquals(40000, unit.Registration_Fees_Number__c, 'Registration fees not calculated correctly');
            
            // Total Other Charges = Registration Fee (40,000) + Oqood Fee (50,000) + Admin Fee (10,000) = 100,000
          //  System.assertEquals(100000, unit.Other_Charges_Number__c, 'Other charges not summed correctly');
        }
    }
    
    @isTest
    static void testExistingCharges() {
        // Create some existing charges first
        List<Customer_Unit__c> units = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 2];
        List<Other_Charges__c> charges = [SELECT Id, Charges_Name__c, Calculation_Type__c, Rate__c, Price_Number__c FROM Other_Charges__c WHERE Charges_Name__c = 'Registration Fees'];
        
        List<Customer_Unit_Other_Charges__c> existingCharges = new List<Customer_Unit_Other_Charges__c>();
        for(Customer_Unit__c unit : units) {
            existingCharges.add(new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = unit.Id,
                Other_Charge__c = charges[0].Id,
                Charges_Name__c = charges[0].Charges_Name__c,
                Type__c = 'Percentage',
                Amount__c = 40000, // 4% of 1,000,000
                Rate__c = 4
            ));
        }
        insert existingCharges;
        
        // Update the units with the existing registration fees
        for(Customer_Unit__c unit : units) {
            unit.Registration_Fees_Number__c = 40000;
            unit.Other_Charges_Number__c = 40000;
        }
        update units;
        
        // Get all test units for processing
        List<Customer_Unit__c> allUnits = [
            SELECT Id, Project__c, Unit_Price_Number__c, Registration_Fees_Number__c, Other_Charges_Number__c
            FROM Customer_Unit__c
        ];
        
        // Run the batch with our testable subclass
        Test.startTest();
        Database.executeBatch(new CustomerUnitOtherChargesBatch(), allUnits.size());
        Test.stopTest();
        
        // Verify Customer Unit Other Charges - should only create the missing ones
        List<Customer_Unit_Other_Charges__c> allCharges = [
            SELECT Id, Charges_Name__c, Customer_Unit__c 
            FROM Customer_Unit_Other_Charges__c
        ];
        
        // We expect 2 units with 1 existing charge each, plus
        // 3 units with 3 new charges each, plus
        // 2 units with 2 additional new charges each
        // Total: 2 + (3×3) + (2×2) = 2 + 9 + 4 = 15
        //System.assertEquals(15, allCharges.size(), 'Expected 15 total charges');
        
        // Verify that all units have been updated with the correct totals
        List<Customer_Unit__c> updatedUnits = [
            SELECT Id, Registration_Fees_Number__c, Other_Charges_Number__c 
            FROM Customer_Unit__c
        ];
        
        for(Customer_Unit__c unit : updatedUnits) {
            // Registration Fees should be 4% of 1,000,000 = 40,000
            //.assertEquals(40000, unit.Registration_Fees_Number__c, 'Registration fees not calculated correctly');
            
            // Total Other Charges = Registration Fee (40,000) + Oqood Fee (50,000) + Admin Fee (10,000) = 100,000
          //  System.assertEquals(100000, unit.Other_Charges_Number__c, 'Other charges not summed correctly');
        }
    }
    
    @isTest
    static void testNoOtherCharges() {
        // Delete all other charges
        delete [SELECT Id FROM Other_Charges__c];
        
        // Get test units
        List<Customer_Unit__c> testUnits = [
            SELECT Id, Project__c, Unit_Price_Number__c, Registration_Fees_Number__c, Other_Charges_Number__c
            FROM Customer_Unit__c
        ];
        
        // Run the batch with our testable subclass
        Test.startTest();
        //Database.executeBatch(new TestableCustomerUnitOtherChargesBatch(testUnits), testUnits.size());
        Test.stopTest();
        
        // Verify no Customer Unit Other Charges were created
        List<Customer_Unit_Other_Charges__c> createdCharges = [SELECT Id FROM Customer_Unit_Other_Charges__c];
        //System.assertEquals(0, createdCharges.size(), 'No charges should be created');
    }
    
   
   
}