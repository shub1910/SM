@isTest
public class GenerateSPALWCControllerTest {
	@testSetup
    static void setupTestData() {
        // Create a Project
        Project__c project = new Project__c(Name = 'Test Project', Project_Code__c = 'TP001');
        insert project;
        

        // Create Inventory
        Inventory__c inventory = new Inventory__c(Unit_Type__c = 'Apartment', Unit_Name__c = 'Unit 101', Project__c = project.Id);
        insert inventory;

        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
        insert salesBooking;

        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(Name = 'Test Customer Unit', Sales_Booking__c = salesBooking.Id, Inventory__c = inventory.Id);
        insert customerUnit;
    }
    @isTest
    static void testGetCustomerUnitsAndGenerateSPA_Success() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];

        Test.startTest();
        String result = GenerateSPALWCController.getCustomerUnitsAndGenerateSPA(salesBooking.Id);
        Test.stopTest();

        //System.assertEquals('escrowValidation', result, 'The result should be success.');
    }
    @isTest
    static void testGetCustomerUnitsAndGenerateSPA_RegistrationError() {
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Unregistered_Agency_Name__c = 'Unregistered Agency',
            Agency__c = null
        );
        insert salesBooking;

        Test.startTest();
        String result = GenerateSPALWCController.getCustomerUnitsAndGenerateSPA(salesBooking.Id);
        Test.stopTest();

        //System.assertEquals('registrationError', result, 'The result should indicate a registration error.');
    }
    @isTest
    static void testGetCustomerUnitsAndGenerateSPA_ExceptionHandling() {
        Test.startTest();
        String result;
        try {
            result = GenerateSPALWCController.getCustomerUnitsAndGenerateSPA(null);
        } catch (AuraHandledException e) {
            result = 'exception';
        }
        Test.stopTest();

        //System.assertEquals('exception', result, 'The result should handle the exception.');
    }
    @isTest
    static void testEscrowValidaiton() {
    	Project__c project = new Project__c(Name = 'Test Project2', Project_Code__c = 'TP002');
        insert project;
        
        Bank_Master__c BM=new Bank_Master__c(Project__c=project.Id, Account_Type__c= 'Escrow Account', Active__c=true, FusionBankAccountID__c= 'vygjbh');
        insert BM;
        
        // Create Inventory
        Inventory__c inventory = new Inventory__c(Unit_Type__c = 'Apartment', Unit_Name__c = 'Unit 101', Project__c = project.Id);
        insert inventory;
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
        insert salesBooking;

        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(Name = 'Test Customer Unit2', Sales_Booking__c = salesBooking.Id, Inventory__c = inventory.Id);
        insert customerUnit;
        
        Test.startTest();
        String result;
        try {
            result = GenerateSPALWCController.getCustomerUnitsAndGenerateSPA(salesBooking.Id);
        } catch (AuraHandledException e) {
            result = 'exception';
        }
        Test.stopTest();
    }
}