@isTest
public class GenerateUnderTakingLetterForCaseTest {
 @TestSetup
    static void setupTestData() {
        // Create test project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TP001'
        );
        insert project;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        // Create test building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Building_Code__c = 'TB001',
            Project__c = project.Id
        );
        insert building;
        
        // Create test inventory
        Inventory__c inventory = new Inventory__c(
            Unit_Type__c = 'Apartment',
            Unit_Name__c = 'Test Unit',
            Unit_Code__c = 'TU001',
            Project__c = project.Id,
            No_of_Bedrooms__c = '2',
            Unit_View__c = 'Sea View',
            Unit_Price_Number__c = 1000000
        );
        insert inventory;
        
        // Create test customer unit for existing case
        Customer_Unit__c existingCustomerUnit = new Customer_Unit__c(
            Project__c = project.Id,
            Building__c = building.Id,
            Inventory__c = inventory.Id,
            Status__c = 'Sold',
            Sales_Booking__c = sb.Id
        );
        insert existingCustomerUnit;
        
        // Create test customer unit for new case
        Customer_Unit__c newCustomerUnit = new Customer_Unit__c(
            Project__c = project.Id,
            Building__c = building.Id,
            Inventory__c = inventory.Id,
            Status__c = 'Sold',
             Sales_Booking__c = sb.Id
        );
        insert newCustomerUnit;
        
        // Create test record type for Assignment
        RecordType assignmentRT = [SELECT Id FROM RecordType 
                                 WHERE SObjectType = 'Case' 
                                 AND DeveloperName = 'Assignment' 
                                 LIMIT 1];
        
        // Create test cases
        Case existingCase = new Case(
            Existing_Customer_Unit__c = existingCustomerUnit.Id,
            RecordType = assignmentRT
        );
        insert existingCase;
        
        Case newCase = new Case(
            New_Customer_Unit__c = newCustomerUnit.Id,
            RecordType = assignmentRT
        );
        insert newCase;
    }
    
    @isTest
    static void testGenerateUnderTakingLetterForExistingCase() {
        // Get test case
        Case testCase = [SELECT Id FROM Case 
                        WHERE Existing_Customer_Unit__c != NULL 
                        LIMIT 1];
        
        Test.startTest();
        String result = GenerateUnderTakingLetterForCase.generateUnderTakingLetter(testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'Letter generation should succeed for existing case');
    }
    
    @isTest
    static void testGenerateUnderTakingLetterForNewCase() {
        // Get test case
        Case testCase = [SELECT Id FROM Case 
                        WHERE New_Customer_Unit__c != NULL 
                        LIMIT 1];
        
        Test.startTest();
        String result = GenerateUnderTakingLetterForCase.generateUnderTakingLetter(testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'Letter generation should succeed for new case');
    }
    
    @isTest
    static void testGenerateUnderTakingLetterWithInvalidId() {
        String invalidId = '001D700001VGOkGIAX';
        
        Test.startTest();
        try {
            GenerateUnderTakingLetterForCase.generateUnderTakingLetter(invalidId);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateUnderTakingLetterWithCancelledCustomerUnit() {
        // Get test case and update related customer unit to cancelled
        Case testCase = [SELECT Id, Existing_Customer_Unit__c 
                        FROM Case 
                        WHERE Existing_Customer_Unit__c != NULL 
                        LIMIT 1];
        
        Customer_Unit__c customerUnit = [SELECT Id 
                                       FROM Customer_Unit__c 
                                       WHERE Id = :testCase.Existing_Customer_Unit__c];
        customerUnit.Status__c = 'Cancelled';
        update customerUnit;
        
        Test.startTest();
        String result = GenerateUnderTakingLetterForCase.generateUnderTakingLetter(testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'Letter generation should succeed even with cancelled customer unit');
    }
}