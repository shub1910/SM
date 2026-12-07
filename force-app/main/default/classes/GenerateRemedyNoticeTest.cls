@IsTest
public class GenerateRemedyNoticeTest {

    @TestSetup
    static void setupTestData() {

        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;

        Inventory__c testInventory = new Inventory__c(
            Unit_Type__c = 'Apartment',
            Unit_Name__c = 'A-101'
        );
        insert testInventory;

        Sales_Booking__c testBooking = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert testBooking;

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = testBooking.Id,
            Inventory__c = testInventory.Id
        );
        insert testUnit;

        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert testCase;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = testUnit.Id
        );
        insert tn;
    }


    @IsTest
    static void testGenerateRemedyNoticeWithCustomerUnit() {

        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        String result = GenerateRemedyNotice.generateRemedyNotice(testUnit.Id);
       
        Test.stopTest();
    }

    @IsTest
    static void testGenerateRemedyNoticeWithCase() {

        Case testCase = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        String result = GenerateRemedyNotice.generateRemedyNotice(testCase.Id);
       
        Test.stopTest();
    }

    @IsTest
    static void testGenerateRemedyNoticeWithInvalidId() {

        Test.startTest();

        try {
            GenerateRemedyNotice.generateRemedyNotice(null);
           
        } catch (AuraHandledException e) {
           
        }

        try {
            GenerateRemedyNotice.generateRemedyNotice('INVALID_ID');
           
        } catch (AuraHandledException e) {
           
        }

        Test.stopTest();
    }


    @IsTest
    static void testGetCustomerUnitId_WithCustomerUnit() {

        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        Id result = GenerateRemedyNotice.getCustomerUnitId(cu.Id);
        Test.stopTest();

      
    }

    @IsTest
    static void testGetCustomerUnitId_WithTerminationNotice() {

        Termination_Notices__c tn =
            [SELECT Id, Customer_Unit__c FROM Termination_Notices__c LIMIT 1];

        Test.startTest();
        Id result = GenerateRemedyNotice.getCustomerUnitId(tn.Id);
        Test.stopTest();

        
    }

    @IsTest
    static void testGetCustomerUnitId_WithUnsupportedObject() {

        Case c = new Case(Subject = 'Unsupported Object');
        insert c;

        Test.startTest();
        Id result = GenerateRemedyNotice.getCustomerUnitId(c.Id);
        Test.stopTest();

       
    }
}