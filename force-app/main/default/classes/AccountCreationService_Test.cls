/**
*
* See the Apex Language Reference for more information about Testing and Code Coverage.
*/
@isTest
public class AccountCreationService_Test {
    @TestSetup
    static void setupTestData() {
        // Create test accounts
        Account testAccount = new Account(
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId(),
            FirstName = 'John',
            LastName = 'Doe',
            Mobile_Number__c = '501234567',
            Email_Address__c = 'john.doe@test.com',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'P123456',
            Passport_Expiry_Date__c = Date.today().addYears(5)
        );
        insert testAccount;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Deal_Status__c = 'Booking Under Approval',
            KYC_Done__c = false
        );
        insert salesBooking;
        
        // Create Buyer
        Buyer__c buyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Email__c = 'john.doe@test.com',
            Mobile__c = '501234567',
            Primary_Party__c = true,
            Sales_Booking__c = salesBooking.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'P123456',
            Passport_Expiry_Date__c = Date.today().addYears(5)
        );
        insert buyer;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;
        
        //for new Account
        
        // Create Sales Booking
        Sales_Booking__c salesBooking1 = new Sales_Booking__c(
            Deal_Status__c = 'Booking Under Approval',
            KYC_Done__c = false
        );
        insert salesBooking1;
        
        // Create Buyer
        Buyer__c buyer1 = new Buyer__c(
            First_Name__c = 'John1',
            Last_Name__c = 'Doe1',
            Email__c = 'john1.doe1@test.com',
            Mobile__c = '5012345671',
            Primary_Party__c = true,
            Sales_Booking__c = salesBooking1.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'P1234561',
            Passport_Expiry_Date__c = Date.today().addYears(5)
        );
        insert buyer1;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit1 = new Customer_Unit__c(
            Sales_Booking__c = salesBooking1.Id
        );
        insert customerUnit1;
        
    }
    
    @isTest
    static void testMatchBuyersWithExistingAccount() {
        // Get the test data
        List<Sales_Booking__c> salesBookings = [SELECT Id FROM Sales_Booking__c LIMIT 2];
        
        Test.startTest();
        for(Sales_Booking__c salesBooking : salesBookings){
            AccountCreationService.AccountCreationWithSB(new list<ID>{salesBooking.id});
        }
        Test.stopTest();
        
    }
}