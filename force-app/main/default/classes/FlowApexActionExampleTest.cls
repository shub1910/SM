@isTest
public class FlowApexActionExampleTest {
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
            Passport_Expiry_Date__c = Date.today().addYears(5),
            Status__c = 'Active'
        );
        insert buyer;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;
    }
    
    @isTest
    static void testMatchBuyersWithExistingAccount() {
        // Get the test data
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        FlowApexActionExample.Requests request = new FlowApexActionExample.Requests();
        request.salesBookingIds = new List<Id>{salesBooking.Id};
        
        Test.startTest();
        FlowApexActionExample.matchBuyersWithAccounts(new List<FlowApexActionExample.Requests>{request});
        Test.stopTest();
        
        Sales_Booking__c updatedBooking = [SELECT Id, Account__c, KYC_Done__c, Deal_Status__c 
                                         FROM Sales_Booking__c 
                                         WHERE Id = :salesBooking.Id];
        
        Buyer__c updatedBuyer = [SELECT Id, Account__c FROM Buyer__c WHERE Sales_Booking__c = :salesBooking.Id];
        
        Customer_Unit__c updatedUnit = [SELECT Id, Account__c FROM Customer_Unit__c WHERE Sales_Booking__c = :salesBooking.Id];
        
        List<Relationship__c> relationships = [SELECT Id FROM Relationship__c WHERE Sales_Booking__c = :salesBooking.Id];
        
        Assert.isTrue(updatedBooking.KYC_Done__c, 'KYC should be marked as done');
        Assert.areEqual('Verified', updatedBooking.Deal_Status__c, 'Deal status should be verified');
        Assert.isNotNull(updatedBuyer.Account__c, 'Buyer should be linked to an account');
        Assert.isNotNull(updatedUnit.Account__c, 'Customer Unit should be linked to an account');
        Assert.areEqual(1, relationships.size(), 'One relationship record should be created');
    }
    
    @isTest
    static void testMatchBuyersWithNewAccount() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Buyer__c buyer = [SELECT Id FROM Buyer__c LIMIT 1];
        
        // Update buyer email to ensure no matching account exists
        buyer.Email__c = 'new.buyer@test.com';
        update buyer;
        
        FlowApexActionExample.Requests request = new FlowApexActionExample.Requests();
        request.salesBookingIds = new List<Id>{salesBooking.Id};
        
        Test.startTest();
        FlowApexActionExample.matchBuyersWithAccounts(new List<FlowApexActionExample.Requests>{request});
        Test.stopTest();
        
        List<Account> newAccounts = [SELECT Id FROM Account WHERE Email_Address__c = 'new.buyer@test.com'];
        Buyer__c updatedBuyer = [SELECT Id, Account__c FROM Buyer__c WHERE Id = :buyer.Id];
        List<Relationship__c> relationships = [SELECT Id FROM Relationship__c WHERE Sales_Booking__c = :salesBooking.Id];
        
        Assert.areEqual(1, newAccounts.size(), 'New account should be created');
        Assert.isNotNull(updatedBuyer.Account__c, 'Buyer should be linked to the new account');
        Assert.areEqual(1, relationships.size(), 'One relationship record should be created');
    }
    
    @isTest
    static void testEmptySalesBookingList() {
        FlowApexActionExample.Requests request = new FlowApexActionExample.Requests();
        request.salesBookingIds = new List<Id>();
        
        Test.startTest();
        FlowApexActionExample.matchBuyersWithAccounts(new List<FlowApexActionExample.Requests>{request});
        Test.stopTest();
        
    }
    
    @isTest
    static void testUpdateAccOnCusUnit() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        
        // Update Sales Booking with Account
        salesBooking.Account__c = testAccount.Id;
        update salesBooking;
        
        Test.startTest();
        FlowApexActionExample.updateAccOnCusUnit(new Set<String>{salesBooking.Id});
        Test.stopTest();
        
        // Verify Customer Unit was updated
        Customer_Unit__c updatedUnit = [SELECT Id, Account__c 
                                      FROM Customer_Unit__c 
                                      WHERE Sales_Booking__c = :salesBooking.Id];
        
        Assert.areEqual(testAccount.Id, updatedUnit.Account__c, 'Customer Unit should be linked to the account');
    }
}