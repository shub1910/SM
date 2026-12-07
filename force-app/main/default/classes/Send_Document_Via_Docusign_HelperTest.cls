// Created by suresh
@isTest
private class Send_Document_Via_Docusign_HelperTest {

    @isTest
    static void testGetBuyerTypeWithBuyer() {
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = null 
        );
        insert sb;

        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Buyer_Type__c = 'Individual'
        );
        insert buyer;

        Test.startTest();
        String result = Send_Document_Via_Docusign_Helper.getBuyerType(sb.Id);
        Test.stopTest();

        System.assertEquals('Individual', result, 'Should return Buyer_Type__c from Buyer__c record');
    }

    @isTest
    static void testGetBuyerTypeNoBuyer() {
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = null
        );
        insert sb;

        Test.startTest();
        String result = Send_Document_Via_Docusign_Helper.getBuyerType(sb.Id);
        Test.stopTest();

        System.assertEquals('Unknown', result, 'Should return Unknown for bookings with no buyers');
    }

    @isTest
    static void testGetBuyerTypeNullId() {
        Test.startTest();
        String result = Send_Document_Via_Docusign_Helper.getBuyerType(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when bookingId is null');
    }
}