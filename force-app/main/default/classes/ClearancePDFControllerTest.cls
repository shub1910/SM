@isTest
private class ClearancePDFControllerTest {
    @testSetup
    static void setupData() {
        // Create Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
            Account__c = acc.Id,
            SPA_Signed_by_Final_Authority__c = true,
            Title_deed_charges_paid__c = 5000,
            Service_Charges_received__c = 3000,
            Pre_Title_Deed_Charges__c = 2000,
            Penalty_1500_Waived__c = 1500,
            Hand_over_charges__c = 1000
        );
        insert booking;

        // Create Customer Unit
        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'Unit 101',
            Sales_Booking__c = booking.Id,
            Admin_fee__c = 2000,
            DLD_Fee_Number__c = 4000,
            Realise_Collection__c = 50000
        );
        insert unit;

        // Add Other Charges
        List<Customer_Unit_Other_Charges__c> otherCharges = new List<Customer_Unit_Other_Charges__c>{
            new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = unit.Id,
                Charges_Name__c = 'Registration Fees',
                Amount__c = 4000
            ),
            new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = unit.Id,
                Charges_Name__c = 'Administration Fees',
                Amount__c = 2000
            )
        };
        insert otherCharges;
    }

    @isTest
    static void testControllerWithValidId() {
        // Get the booking
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];

        Test.startTest();
        ApexPages.currentPage().getParameters().put('id', booking.Id);
        ClearancePDFController controller = new ClearancePDFController();
        Test.stopTest();
    }

    @isTest
    static void testControllerWithoutId() {
        ApexPages.currentPage().getParameters().clear();
        ClearancePDFController controller = new ClearancePDFController();
    }

    @isTest
    static void testRealizedPercentageNullHandling() {
        // Create Sales Booking with missing fields for percentage calc
        Account acc = new Account(Name = 'No Percent Account');
        insert acc;

        Sales_Booking__c booking = new Sales_Booking__c(
            Account__c = acc.Id,
            SPA_Signed_by_Final_Authority__c = false
        );
        insert booking;

        Customer_Unit__c unit = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            Selling_Price_Number__c = 276789
            // Missing Realise_Collection__c and other % related fields
        );
        insert unit;

        ApexPages.currentPage().getParameters().put('id', booking.Id);
        ClearancePDFController controller = new ClearancePDFController();
    }
}