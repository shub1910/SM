@isTest
private class HandoverUndertakingCtrlTest {

    @isTest
    static void testControllerInitialization() {
        // Create test data
        Account acc = new Account(FirstName = 'John', LastName = 'Doe', Passport_Number__c = 'A1234567', Address_Line_1__c = '123 Test Street');
        insert acc;

        Project__c project = new Project__c(Name = 'Test Project', Service_Charges__c = 1000, Business_Unit__c = 'BU');
        insert project;

        Inventory__c inventory = new Inventory__c(Gross_Area__c = 1200);
        insert inventory;

        // Create Sales_Booking__c record
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Project__c = project.Id
            // Add any other required fields here
        );
        insert sb;

        // Now create the Customer_Unit__c with Sales_Booking__c
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit 101',
            Account__c = acc.Id,
            Project__c = project.Id,
            Inventory__c = inventory.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        Other_Charges__c oc = new Other_Charges__c(Project__c = project.Id, Charges_Name__c = 'Handover Charges', Price_Number__c = 2000);
        insert oc;

        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Customer_Unit__c = cu.Id, Is_Active__c = true);
        insert spp;

        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'Installment 1',
            Percent__c = 10,
            Due_Amount_Number__c = 5000
        );
        insert pli;

        // Set page parameters
        Test.setCurrentPage(Page.generatehandoverundertaking);
        ApexPages.currentPage().getParameters().put('id', cu.Id);

        Test.startTest();
        generatehandoverundertakingController ctrl = new generatehandoverundertakingController();
        Test.stopTest();

        // Optional asserts
        System.assertNotEquals(null, ctrl);
    }
}