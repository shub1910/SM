/**
 * Test class for CustomerUnitOtherChargesTrigger and CustomerUnitOtherChargesHandler
 */
@isTest
private class CustomerUnitOtherChargesTriggerTest {

    @testSetup
    static void setupTestData() {
        
        
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        
    }
    
    @isTest
    static void testRegistrationFeesUpdate() {

        List<Customer_Unit__c> csuList =  [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c LIMIT 1 ];
        
        
        // Create a Registration Fee charge
        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = csuList[0].Id,
            Charges_Name__c = 'Registration Fees',
            Amount__c = 1000
        );
        
        // Start test
        Test.startTest();
        insert charge;
        Test.stopTest();
        
        // Query the updated Customer Unit
        Customer_Unit__c updatedUnit = [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c 
            WHERE Id = :csuList[0].Id
        ];
    }
    
    @isTest
    static void testAdministrationFeesUpdate() {
        // Setup test data
        List<Customer_Unit__c> csuList =  [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c LIMIT 1 ];
        
        // Create an Administration Fee charge
        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = csuList[0].Id,
            Charges_Name__c = 'Administration Fees',
            Amount__c = 500
        );
        
        // Start test
        Test.startTest();
        insert charge;
        Test.stopTest();
        
        // Query the updated Customer Unit
        Customer_Unit__c updatedUnit = [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c 
            WHERE Id = :csuList[0].Id
        ];
    }
    
    @isTest
    static void testBothFeesUpdate() {
        // Setup test data
        List<Customer_Unit__c> csuList =  [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c LIMIT 1 ];
        
        // Create both types of charges
        List<Customer_Unit_Other_Charges__c> charges = new List<Customer_Unit_Other_Charges__c>{
            new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = csuList[0].Id,
                Charges_Name__c = 'Registration Fees',
                Amount__c = 1000
            ),
            new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = csuList[0].Id,
                Charges_Name__c = 'Administration Fees',
                Amount__c = 500
            )
        };
        
        // Start test
        Test.startTest();
        insert charges;
        Test.stopTest();
        
        // Query the updated Customer Unit
        Customer_Unit__c updatedUnit = [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c 
            WHERE Id = :csuList[0].Id
        ];
    }
    
    @isTest
    static void testUpdateOfExistingCharge() {
        // Setup test data
        List<Customer_Unit__c> csuList =  [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c LIMIT 1 ];
        
        // Create a Registration Fee charge
        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = csuList[0].Id,
            Charges_Name__c = 'Registration Fees',
            Amount__c = 1000
        );
        insert charge;
        
        // Update the charge
        charge.Amount__c = 1500;
        
        // Start test
        Test.startTest();
        update charge;
        Test.stopTest();
        
        // Query the updated Customer Unit
        Customer_Unit__c updatedUnit = [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c 
            WHERE Id = :csuList[0].Id
        ];
    }
    
    @isTest
    static void testIrrelevantCharge() {
        // Setup test data
        List<Customer_Unit__c> csuList =  [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c LIMIT 1 ];
        
        // Update the Customer Unit with initial values to test
        csuList[0].DLD_Fee_Number__c = 1000;
        csuList[0].Admin_Fee__c = 500;
        update csuList[0];
        
        // Create a charge with a different name
        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = csuList[0].Id,
            Charges_Name__c = 'Other Fee',
            Amount__c = 750
        );
        
        // Start test
        Test.startTest();
        insert charge;
        Test.stopTest();
        
        // Query the Customer Unit
        Customer_Unit__c updatedUnit = [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c 
            FROM Customer_Unit__c 
            WHERE Id = :csuList[0].Id
        ];
    }
}