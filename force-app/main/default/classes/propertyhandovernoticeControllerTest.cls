@isTest
public class propertyhandovernoticeControllerTest {

    @isTest
    static void testControllerWithValidData() {
        // Create test Account
        Account acc = new Account(
            FirstName = 'John',
            MiddleName = 'M',
            LastName = 'Doe'
        );
        insert acc;

        // Create test Project
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Service_Charges__c = 500.0
        );
        insert proj;

        // Create test Sales Booking (required for Customer_Unit__c)
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            //Name = 'SB-001',
            Account__c = acc.Id,
            Project__c = proj.Id
        );
        insert salesBooking;

        // Create Other Charges
        Other_Charges__c otherCharges = new Other_Charges__c(
            Project__c = proj.Id,
            Charges_Name__c = 'Handover Charges',
            Price_Number__c = 1500.0
        );
        insert otherCharges;

        // Create Customer Unit (now with Sales_Booking__c)
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Unit A',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = salesBooking.Id // required field
        );
        insert customerUnit;

        // Simulate a page with parameter
        PageReference dummyPage = new PageReference('/apex/fakePage');
        Test.setCurrentPage(dummyPage);
        ApexPages.currentPage().getParameters().put('id', customerUnit.Id);

        // Run controller
        propertyhandovernoticeController controller = new propertyhandovernoticeController();

        // Debug log only
        System.debug('First Name: ' + controller.firstName);
        System.debug('Middle Name: ' + controller.middleName);
        System.debug('Last Name: ' + controller.lastName);
        System.debug('Project Name: ' + controller.projectName);
        System.debug('Service Charges: ' + controller.serviceCharges);
        System.debug('Customer Unit Name: ' + controller.customerUnitName);
        System.debug('Handover Charges: ' + controller.handOverCharges);
        System.debug('Today Date: ' + controller.todayDate);
    }
}