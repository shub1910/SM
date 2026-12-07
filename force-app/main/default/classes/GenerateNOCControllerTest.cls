@isTest
public class GenerateNOCControllerTest {
	@isTest
    static void testGenerateNOCController() {
        // Setup Test Data
        // Create a Sales Booking with related Buyer records
        Buyer__c existingBuyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            First_Name_Arabic__c = 'جون',
            Arabic_Last_Name__c = 'دو',
            Primary_Party__c = true
        );
        insert existingBuyer;

        Sales_Booking__c existingSalesBooking = new Sales_Booking__c();
        insert existingSalesBooking;

        // Relate Buyer to Sales Booking
        existingBuyer.Sales_Booking__c = existingSalesBooking.Id;
        update existingBuyer;

        Buyer__c newBuyer = new Buyer__c(
            First_Name__c = 'Jane',
            Last_Name__c = 'Smith',
            First_Name_Arabic__c = 'جين',
            Arabic_Last_Name__c = 'سميث',
            Primary_Party__c = true
        );
        insert newBuyer;

        Sales_Booking__c newSalesBooking = new Sales_Booking__c();
        insert newSalesBooking;

        // Relate Buyer to New Sales Booking
        newBuyer.Sales_Booking__c = newSalesBooking.Id;
        update newBuyer;

        // Create a Case with references to the Sales Bookings
        Case testCase = new Case(
            Sales_Booking__c = existingSalesBooking.Id,
            New_Sales_Booking__c = newSalesBooking.Id
        );
        insert testCase;

        ApexPages.StandardController sc = new ApexPages.StandardController(testCase);
        GenerateNOCController controller = new GenerateNOCController(sc);

        System.assertEquals(testCase.Id, controller.caseRecord.Id, 'Case record should match.');
        System.assertEquals('John Doe', controller.existingBuyerName, 'Existing buyer name should be correct.');
        System.assertEquals('Jane Smith', controller.newBuyerName, 'New buyer name should be correct.');

        Case nullCase = new Case();
        insert nullCase;

        sc = new ApexPages.StandardController(nullCase);
        controller = new GenerateNOCController(sc);

    }
}