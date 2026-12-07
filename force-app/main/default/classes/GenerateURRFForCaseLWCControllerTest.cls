@isTest
public class GenerateURRFForCaseLWCControllerTest {
	@testSetup
    static void setupTestData() {
        // Create a Project
        Project__c testProject = new Project__c(Project_Code__c = 'P123');
        insert testProject;
        
        // Create a Sales Booking related to the Project
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Project__c = testProject.Id);
        insert testSalesBooking;
        
        // Create a Case linked to the Sales Booking
        Case testCase = new Case(Sales_Booking__c = testSalesBooking.Id);
        insert testCase;
        
        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id);
        insert testCustomerUnit;
    }

    @isTest
    static void testGetCustomerUnitsAndGenerateURRF_Success() {
        // Get the test Case ID
        Case testCase = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        String result = GenerateURRFForCaseLWCController.getCustomerUnitsAndGenerateURRF(testCase.Id);
        Test.stopTest();

        System.assertEquals('success', result, 'Expected success when customer unit is linked.');
    }

    @isTest
    static void testGetCustomerUnitsAndGenerateURRF_NoCustomerUnit() {
        // Create a new case without a related Customer Unit
        Case testCase = new Case();
        insert testCase;

        Test.startTest();
        String result = GenerateURRFForCaseLWCController.getCustomerUnitsAndGenerateURRF(testCase.Id);
        Test.stopTest();

        System.assertEquals('success', result, 'Expected success even when no customer unit is found.');
    }

    @isTest
    static void testGetCustomerUnitsAndGenerateURRF_Exception() {
        try {
            Test.startTest();
            String result = GenerateURRFForCaseLWCController.getCustomerUnitsAndGenerateURRF(null);
            Test.stopTest();
            System.assert(false, 'Method should have thrown an exception for a null caseId.');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected an exception message to be thrown.');
        }
    }
}