@isTest
public class AmountToWordsFlowHelperTest {
    @testSetup
    static void setupTestData() {
        
        Sales_Booking__c booking = new Sales_Booking__c();
         insert booking;
        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 5; i++) {
            Customer_Unit__c unit = new Customer_Unit__c(
                Selling_Price_Number__c = 1000 * (i + 1), Sales_Booking__c = booking.Id
            );
            units.add(unit);
        }
        insert units;
    }
    
    @isTest
    static void testConvertAmountToWordsFlow() {
        // Fetch test records
        List<Customer_Unit__c> testUnits = [SELECT Id FROM Customer_Unit__c LIMIT 3];
        List<Id> recordIds = new List<Id>();
        for (Customer_Unit__c unit : testUnits) {
            recordIds.add(unit.Id);
        }
        
        Test.startTest();
        AmountToWordsFlowHelper.convertAmountToWordsFlow(recordIds);
        Test.stopTest();
        
        // Validate records are updated
        List<Customer_Unit__c> updatedUnits = [SELECT Id, Selling_price_in_words__c FROM Customer_Unit__c WHERE Id IN :recordIds];
        for (Customer_Unit__c unit : updatedUnits) {
            System.assertNotEquals(null, unit.Selling_price_in_words__c, 'Selling_price_in_words__c should be updated');
        }
    }
    
    @isTest
    static void testConvertAmountToWordsFlowWithNullPrice() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = new Customer_Unit__c(Selling_Price_Number__c = null, Sales_Booking__c = sb.Id);
        insert unit;
        
        Test.startTest();
        AmountToWordsFlowHelper.convertAmountToWordsFlow(new List<Id>{unit.Id});
        Test.stopTest();
        
        Customer_Unit__c updatedUnit = [SELECT Selling_price_in_words__c FROM Customer_Unit__c WHERE Id = :unit.Id];
        System.assertEquals(null, updatedUnit.Selling_price_in_words__c, 'Selling_price_in_words__c should not be updated for null price');
    }
    
    @isTest
    static void testConvertAmountToWordsFlowException() {
        Test.startTest();
        try {
            AmountToWordsFlowHelper.convertAmountToWordsFlow(null);
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error updating Amount in Words'), 'Expected FlowException message');
        }
        Test.stopTest();
    }
}