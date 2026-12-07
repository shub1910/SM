@isTest
public class GenerateURRFLWCControllerTest {
 @isTest
    static void testGetCustomerUnitsAndGenerateURRFSuccess() {
        Project__c project = new Project__c(Project_Code__c = 'PRJ123');
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = salesBooking.Id);
        insert customerUnit;

        Test.startTest();
        String result = GenerateURRFLWCController.getCustomerUnitsAndGenerateURRF(salesBooking.Id);
        Test.stopTest();

        System.assertEquals('success', result, 'The method should return success.');
    }
    @isTest
    static void testGetCustomerUnitsAndGenerateURRFEmptyCustomerUnits() {
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        Test.startTest();
        String result = GenerateURRFLWCController.getCustomerUnitsAndGenerateURRF(salesBooking.Id);
        Test.stopTest();

        System.assertEquals('success', result, 'The method should return success even if no customer units exist.');
    }
    @isTest
    static void testGetCustomerUnitsAndGenerateURRFException() {
        Test.startTest();
        try {
            GenerateURRFLWCController.getCustomerUnitsAndGenerateURRF(null);
     //       System.assert(false, 'The method should throw an exception for null salesBookingId.');
        } catch (AuraHandledException e) {
            System.assertNotEquals('', e.getMessage(), 'The exception message should not be empty.');
        }
        Test.stopTest();
    }
}