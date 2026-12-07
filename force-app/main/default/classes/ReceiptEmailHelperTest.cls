@IsTest
public class ReceiptEmailHelperTest {

    @testSetup
    static void setupData() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        System.runAs(u) {
            Account acc = new Account(Name = 'Test Account', Email_Address__c = 'test@example.com');
            insert acc;

            Contact con = new Contact(LastName = 'Test Contact', AccountId = acc.Id, Email = 'contact@example.com');
            insert con;

            Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id);
            insert sb;

            Customer_Unit__c cu = new Customer_Unit__c(Name = 'Test CU', Account__c = acc.Id, Sales_Booking__c = sb.Id);
            insert cu;

            Buyer__c buyer = new Buyer__c(Name = 'Test Buyer', Sales_Booking__c = sb.Id, Email__c = 'buyer@example.com', Status__c = 'Active');
            insert buyer;

            Receipt__c rec = new Receipt__c(
                Receipt_Date__c = Date.today(),
                Receipt_Amount_Number__c = 100,
                Mode_of_Payment__c = 'Cash',
                Customer_Unit__c = cu.Id,
                Sales_Booking__c = sb.Id
            );
            insert rec;
        }
    }

    @isTest
    static void testPrepareAndSendEmails() {
        Receipt__c rec = [SELECT Id FROM Receipt__c LIMIT 1];
        Test.startTest();
        ReceiptEmailHelper.prepareAndSendEmails(new List<Id>{rec.Id});
        Test.stopTest();
    }

    @isTest
    static void testQueryReceipts() {
        Receipt__c rec = [SELECT Id FROM Receipt__c LIMIT 1];
        Test.startTest();
        ReceiptEmailHelper.queryReceipts(new List<Id>{rec.Id});
        Test.stopTest();
    }

    @isTest
    static void testGenerateAndLinkDocuments() {
        Receipt__c rec = [SELECT Id, Name FROM Receipt__c LIMIT 1];
        Test.startTest();
        ReceiptEmailHelper.generateAndLinkDocuments(new List<Receipt__c>{rec});
        Test.stopTest();
    }

    @isTest
    static void testSendEmails() {
        Receipt__c rec = [SELECT Id, Name, Customer_Unit__r.Account__r.Email_Address__c,
                                  Customer_Unit__r.Account__r.PersonContactId,
                                  Customer_Unit__r.Sales_Booking__c, Sales_Booking__c
                           FROM Receipt__c LIMIT 1];

        Map<Id, Id> contentMap = ReceiptEmailHelper.generateAndLinkDocuments(new List<Receipt__c>{rec});

        List<Receipt__c> receipts = new List<Receipt__c>{rec};

        Test.startTest();
        ReceiptEmailHelper.sendEmails(receipts, contentMap);
        Test.stopTest();
    }
}