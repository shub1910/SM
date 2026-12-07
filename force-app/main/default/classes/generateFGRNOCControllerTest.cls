@isTest
private class generateFGRNOCControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create test Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create test Customer Units
        Customer_Unit__c existingCU = new Customer_Unit__c(Name = 'Existing CU', Sales_Booking__c = testSalesBooking.Id, Account__c = testAccount.Id);
        insert existingCU;
        
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Sales_Booking__c = testSalesBooking.Id,
            Account__c = testAccount.Id,
            Customer_Unit__c = existingCU.Id
        );
        INSERT fgr;
    }
    @isTest
    static void testFGRNOC(){
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        GenerateFGRNOCController.getCustomerUnitsAndGenerateFGRNOC(sb.Id);
        Test.stopTest();
    }
    @isTest
    static void testFGRAgreement(){
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        GenerateFGRAgreementController.getCustomerUnitsAndGenerateFGRAgreement(sb.Id);
        Test.stopTest();
    }
}