@isTest
public class GenerateTerminationNoticeTest {
  @TestSetup
    static void setupTestData() {
        // Create test project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
        // Create test inventory
        Inventory__c testInventory = new Inventory__c(
            Unit_Type__c = 'Apartment',
            Unit_Name__c = 'A-101'
        );
        insert testInventory;
        
        // Create test sales booking
        Sales_Booking__c testBooking = new Sales_Booking__c(
             Project__c = testProject.Id
        );
        insert testBooking;
        
        // Create test customer unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = testBooking.Id,
            Inventory__c = testInventory.Id
        );
        insert testUnit;
        
        // Create test case
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert testCase;
    }
    
    @IsTest
    static void testGenerateTerminationNoticeWithCustomerUnit() {
        // Get test customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        
        // Test successful scenario with Customer Unit Id
        String result = GenerateTerminationNotice.generateGenerateTerminationNotice(testUnit.Id);
        System.assertEquals('success', result, 'Expected success response for Customer Unit');
        
        // Test error scenario with invalid Customer Unit Id
        try {
            result = GenerateTerminationNotice.generateGenerateTerminationNotice('500dx00000D8fUkAAJ');
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        
        Test.stopTest();
    }
    
    @IsTest
    static void testGenerateTerminationNoticeWithCase() {
        // Get test case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        
        // Test successful scenario with Case Id
        String result = GenerateTerminationNotice.generateGenerateTerminationNotice(testCase.Id);
        System.assertEquals('success', result, 'Expected success response for Case');
        
        // Create case without customer unit
        Case invalidCase = new Case(
            Subject = 'Invalid Case'
        );
        insert invalidCase;
        
        // Test error scenario with Case having no Customer Unit
        try {
            result = GenerateTerminationNotice.generateGenerateTerminationNotice(invalidCase.Id);
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        
        Test.stopTest();
    }
    
    @IsTest
    static void testGenerateTerminationNoticeWithInvalidId() {
        Test.startTest();
        
        // Test with null
        try {
            String result = GenerateTerminationNotice.generateGenerateTerminationNotice(null);
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        
        // Test with invalid ID
        try {
            String result = GenerateTerminationNotice.generateGenerateTerminationNotice('INVALID_ID');
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        
        Test.stopTest();
    }
}