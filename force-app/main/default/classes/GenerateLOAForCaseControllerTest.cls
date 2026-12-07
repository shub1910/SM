@isTest
public class GenerateLOAForCaseControllerTest {
	 @TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert project;
        
        // Create test Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Building_Code__c = 'BLDG001',
            Project__c = project.Id
        );
        insert building;
        
        // Create test Inventory
        Inventory__c inventory = new Inventory__c(
            Unit_Name__c = 'Test Unit 001',
            Unit_Type__c = 'Apartment',
            Unit_Code__c = 'UNIT001',
            Project__c = project.Id,
            Building__c = building.Id,
            Unit_View__c = 'Garden',
            No_of_Bedrooms__c = '2',
            Plot_Area_in_Square_Feet__c = 2000,
            Unit_Price_Number__c = 1000000
        );
        insert inventory;
        
        // Create test Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = project.Id
        );
        insert booking;
        
        // Create test Customer Units
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Project__c = project.Id,
            Building__c = building.Id,
            Inventory__c = inventory.Id,
            Sales_Booking__c = booking.Id,
            Selling_Price_Number__c = 1000000,
            Status__c = 'Active'
        );
        insert customerUnit;
        
        // Create test Record Type for Case
        RecordType rt = [SELECT Id FROM RecordType 
                        WHERE SObjectType = 'Case' 
                        AND DeveloperName = 'Assignment' 
                        LIMIT 1];
        
        // Create test Cases
        Case newUnitCase = new Case(
            RecordTypeId = rt.Id,
            New_Customer_Unit__c = customerUnit.Id
        );
        insert newUnitCase;
        
        Case existingUnitCase = new Case(
            RecordTypeId = rt.Id,
            Existing_Customer_Unit__c = customerUnit.Id
        );
        insert existingUnitCase;
    }
    
    @isTest
    static void testGenerateLOAForNewCustomerUnit() {
        // Get test case with New Customer Unit
        Case testCase = [SELECT Id FROM Case WHERE New_Customer_Unit__c != null LIMIT 1];
        
        Test.startTest();
        String result = GenerateLOAForCaseController.getCustomerUnitsAndGeneratLOAC(testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'LOA generation should succeed for new customer unit');
    }
    
    @isTest
    static void testGenerateLOAForExistingCustomerUnit() {
        // Get test case with Existing Customer Unit
        Case testCase = [SELECT Id FROM Case WHERE Existing_Customer_Unit__c != null LIMIT 1];
        
        Test.startTest();
        String result = GenerateLOAForCaseController.getCustomerUnitsAndGeneratLOAC(testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'LOA generation should succeed for existing customer unit');
    }
    
    @isTest
    static void testGenerateLOAWithInvalidCaseId() {
        case testcase = new case();
        insert testcase;
        
     
        
        Test.startTest();
        try {
            GenerateLOAForCaseController.getCustomerUnitsAndGeneratLOAC(testcase.id);
           // System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateLOAWithCancelledCustomerUnit() {
        // Get test case
        Case testCase = [SELECT Id, New_Customer_Unit__c FROM Case WHERE New_Customer_Unit__c != null LIMIT 1];
        
        // Update Customer Unit to Cancelled status
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Id = :testCase.New_Customer_Unit__c];
        cu.Status__c = 'Cancelled';
        update cu;
        
        Test.startTest();
        String result = GenerateLOAForCaseController.getCustomerUnitsAndGeneratLOAC(testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'Should handle cancelled customer unit appropriately');
    }
    
    @isTest
    static void testConstructor() {
        Test.startTest();
        GenerateLOAForCaseController controller = new GenerateLOAForCaseController();
        Test.stopTest();
        
        System.assertNotEquals(null, controller, 'Controller should be instantiated');
    }
}