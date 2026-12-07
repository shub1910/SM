@isTest
private class FinanceUtilityTest {

    @isTest
    static void testNullOrNegativeCaseAmount() {
        // Test null case amount
        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>{
            new Payment_Line_Item__c(Due_Amount_Number__c = 100)
        };
        
        List<String> resultNull = FinanceUtility.getRequiredPaymentLineItemIds(null, plis);
        System.assertEquals(0, resultNull.size(), 'Result should be empty when case amount is null');

        // Test negative case amount
        List<String> resultNegative = FinanceUtility.getRequiredPaymentLineItemIds(-50, plis);
        System.assertEquals(0, resultNegative.size(), 'Result should be empty when case amount is negative');

        // Test zero case amount
        List<String> resultZero = FinanceUtility.getRequiredPaymentLineItemIds(0, plis);
        System.assertEquals(0, resultZero.size(), 'Result should be empty when case amount is zero');
    }

    @isTest
    static void testNullOrEmptyPaymentLineItems() {
        // Test null PLI list
        List<String> resultNull = FinanceUtility.getRequiredPaymentLineItemIds(100, null);
        System.assertEquals(0, resultNull.size(), 'Result should be empty when payment line items list is null');

        // Test empty PLI list
        List<String> resultEmpty = FinanceUtility.getRequiredPaymentLineItemIds(100, new List<Payment_Line_Item__c>());
        System.assertEquals(0, resultEmpty.size(), 'Result should be empty when payment line items list is empty');
    }

    @isTest
    static void testPaymentLineItemSkipping() {
        // Create mock Payment_Line_Item__c with standard Id field population
        // Since we only need IDs, we can use fake IDs.
        String fakeId1 = 'a1E000000000001AAA';
        String fakeId2 = 'a1E000000000002AAA';
        String fakeId3 = 'a1E000000000003AAA';
        
        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>();
        plis.add((Payment_Line_Item__c)JSON.deserialize('{"Id":"' + fakeId1 + '","Due_Amount_Number__c":null}', Payment_Line_Item__c.class));
        plis.add((Payment_Line_Item__c)JSON.deserialize('{"Id":"' + fakeId2 + '","Due_Amount_Number__c":0}', Payment_Line_Item__c.class));
        plis.add((Payment_Line_Item__c)JSON.deserialize('{"Id":"' + fakeId3 + '","Due_Amount_Number__c":100}', Payment_Line_Item__c.class));

        List<String> result = FinanceUtility.getRequiredPaymentLineItemIds(50, plis);
        
        System.assertEquals(1, result.size(), 'Result should only contain the valid payment line item');
        System.assertEquals(fakeId3, result[0], 'Result should contain the ID of the item with positive amount');
    }

    @isTest
    static void testAccumulationAndBreak() {
        String fakeId1 = 'a1E000000000001AAA';
        String fakeId2 = 'a1E000000000002AAA';
        String fakeId3 = 'a1E000000000003AAA';
        
        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>();
        plis.add((Payment_Line_Item__c)JSON.deserialize('{"Id":"' + fakeId1 + '","Due_Amount_Number__c":50}', Payment_Line_Item__c.class));
        plis.add((Payment_Line_Item__c)JSON.deserialize('{"Id":"' + fakeId2 + '","Due_Amount_Number__c":75}', Payment_Line_Item__c.class));
        plis.add((Payment_Line_Item__c)JSON.deserialize('{"Id":"' + fakeId3 + '","Due_Amount_Number__c":100}', Payment_Line_Item__c.class));

        // Case Amount exactly matching sum of first two
        List<String> resultExact = FinanceUtility.getRequiredPaymentLineItemIds(125, plis);
        System.assertEquals(2, resultExact.size(), 'Result should contain exactly two items');
        System.assertEquals(fakeId1, resultExact[0]);
        System.assertEquals(fakeId2, resultExact[1]);

        // Case Amount less than the sum of first two, but greater than first one
        List<String> resultLess = FinanceUtility.getRequiredPaymentLineItemIds(100, plis);
        System.assertEquals(2, resultLess.size(), 'Result should contain exactly two items');
        System.assertEquals(fakeId1, resultLess[0]);
        System.assertEquals(fakeId2, resultLess[1]);
        
        // Case amount exceeding all items
        List<String> resultExceeds = FinanceUtility.getRequiredPaymentLineItemIds(500, plis);
        System.assertEquals(3, resultExceeds.size(), 'Result should contain all items');
    }
}