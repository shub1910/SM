@isTest
public class OtherChargesControllerTest {
	 @IsTest
    static void testGetOtherChargesData() {
        // Set up test data
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id
        );
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = salesBooking.Id,
            Unit_Price_Number__c = 100000.0
        );
        insert customerUnit;

        Other_Charges__c otherCharge = new Other_Charges__c(
            Price_Number__c = 500.0,
            Calculation_Type__c = 'Amount',
            Charges_Name__c = 'Oqood Transaction Fee',
            Project__c = project.Id,
            Rate__c = 5.0
        );
        insert otherCharge;

        // Test with valid salesBookingId
        Test.startTest();
        List<OtherChargesController.otherChargesWrapper> results =
            OtherChargesController.getOtherChargesData(salesBooking.Id);
		Test.stopTest();
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(1, results.size(), 'There should be one charge returned');
        System.assertEquals(500.0, results[0].price, 'Price should match the setup value');
        System.assertEquals(5.0, results[0].rate, 'Rate should match the setup value');

        // Clean up test data
        delete otherCharge;
        delete customerUnit;
        delete salesBooking;
        delete project;
    }
}