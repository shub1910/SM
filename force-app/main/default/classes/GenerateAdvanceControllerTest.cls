@isTest
public class GenerateAdvanceControllerTest {
	    @TestSetup
    static void setupTestData() {
        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST01',
            Address_1__c = 'Test Address 1',
            Address_Line_2__c = 'Test Address 2',
            TRN__c = '123456789'
        );
        insert project;
        
        // Create Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Oracle_Account_Number__c = 'ACC001',
            Address_Line_1__c = 'Account Address 1',
            City__c = 'Dubai',
            Postal_Code__c = '12345',
            TRN__c = '987654321'
        );
        insert testAccount;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id
        );
        insert salesBooking;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Name = 'CU-001',
            Customer_Code__c = 'CUST001',
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;
        
        // Create Advance Record
        Advance__c advance = new Advance__c(
            Sales_Booking__c = salesBooking.Id,
            Customer_Unit__c = customerUnit.Id,
            Currency__c = 'AED',
            Adv_Amount_Number__c = 100000,
            Mode_of_Payment__c = 'Cash',
            Payment_Reference__c = 'REF001',
            Description__c = 'Test Advance',
            Exchange_Rate__c = 1,
            Exchange_Rate_Date__c = Date.today()
        );
        insert advance;
    }
    
    @isTest
    static void testGenerateAdvanceControllerWithSalesBooking() {
        Advance__c advance = [SELECT Id FROM Advance__c LIMIT 1];
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(advance);
        GenerateAdvanceController controller = new GenerateAdvanceController(sc);
        Test.stopTest();
      
    }
    
    @isTest
    static void testGenerateAdvanceControllerWithNoSalesBooking() {
        // Create Advance without Sales Booking
        Advance__c advanceWithoutSB = new Advance__c(
            Currency__c = 'AED',
            Adv_Amount_Number__c = 100000
        );
        insert advanceWithoutSB;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(advanceWithoutSB);
        GenerateAdvanceController controller = new GenerateAdvanceController(sc);
        Test.stopTest();
        
        // Verify that properties are null/empty when no Sales Booking exists
        Assert.isNull(controller.country, 'Country should be null without Sales Booking');
        Assert.isNull(controller.projectCode, 'Project code should be null without Sales Booking');
        Assert.isNull(controller.operatingUnitName, 'Operating unit name should be null without Sales Booking');
        Assert.isNotNull(controller.totalAmountInText, 'Total amount in text should still be populated');
    }
    
    @isTest
    static void testGenerateAdvanceControllerWithNullAmount() {
        Advance__c advance = [SELECT Id FROM Advance__c LIMIT 1];
        advance.Adv_Amount_Number__c = null;
        update advance;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(advance);
        GenerateAdvanceController controller = new GenerateAdvanceController(sc);
        Test.stopTest();
        
        // Verify that totalAmountInText is null when amount is null
        Assert.isNull(controller.totalAmountInText, 'Total amount in text should be null when amount is null');
    }
    
    @isTest
    static void testGenerateAdvanceControllerWithEmptyCustomerUnit() {
        Advance__c advance = [SELECT Id FROM Advance__c LIMIT 1];
        advance.Customer_Unit__c = null;
        update advance;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(advance);
        GenerateAdvanceController controller = new GenerateAdvanceController(sc);
        Test.stopTest();
        
        // Verify handling of null Customer Unit
        Assert.isNull(controller.customerUnitNumber, 'Customer unit number should be null');
        Assert.isNull(controller.customerCode, 'Customer code should be null');
        Assert.isNull(controller.city, 'City should be null');
        Assert.isNull(controller.postalCode, 'Postal code should be null');
    }
}