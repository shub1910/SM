@IsTest
public class ReceiptEmailBatchTest {

    @testSetup
    static void setupData() {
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

        List<Receipt__c> recList = new List<Receipt__c>();
        for(Integer i = 0; i < 10; i++) {
            recList.add(new Receipt__c(
                Receipt_Date__c = Date.today(),
                Receipt_Amount_Number__c = 100 + i,
                Mode_of_Payment__c = 'Cash',
                Customer_Unit__c = cu.Id,
                Sales_Booking__c = sb.Id
            ));
        }
        insert recList;
    }

    @isTest
    static void testBatchStartExecuteFinish() {
        List<Id> receiptIds = new List<Id>();
        for(Receipt__c r : [SELECT Id FROM Receipt__c]) {
            receiptIds.add(r.Id);
        }

        Test.startTest();
        ReceiptEmailBatch batch = new ReceiptEmailBatch(receiptIds);
        Database.executeBatch(batch, 10);
        Test.stopTest();
    }
}