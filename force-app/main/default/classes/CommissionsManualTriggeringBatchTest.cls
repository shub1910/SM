@isTest
public class CommissionsManualTriggeringBatchTest {
    // @testSetup
    // static void setupTestData() {
    //     // Create test Accounts
    //     Account account1 = new Account(Name = 'Test Account 1', Phone = '1234567890');
    //     Account account2 = new Account(Name = 'Test Account 2', Phone = '0987654321');
    //     insert new List<Account>{ account1, account2 };
            
    //         // Create Sales Booking records
    //         Sales_Booking__c booking1 = new Sales_Booking__c( Mobile__c = '1234567890', Sales_Executive_2__c = UserInfo.getUserId(), Sales_Executive_3__c= UserInfo.getUserId());
    //     Sales_Booking__c booking2 = new Sales_Booking__c( Mobile__c = '0987654321');
    //     insert new List<Sales_Booking__c>{ booking1, booking2 };
            
    //         Customer_Unit__c cu = new Customer_Unit__c(Name='Test', Sales_Booking__c = booking2.Id);
    //     Insert cu;
    //     // Create related EnvelopeStatus record
    //     dfsle__Envelope__c envelope = new dfsle__Envelope__c(
    //         dfsle__DocuSignId__c = '123e4567-e89b-12d3-a456-426614174000'
    //     );
    //     insert envelope;
    //     Sales_Booking__c sb = new Sales_Booking__c(Deal_Status__c = 'Cancelled');
    //     Insert sb;
    //     Customer_Unit__c cu1 = new Customer_Unit__c(Name='Test Envelop', Sales_Booking__c = sb.Id);
    //     Insert cu1;
    // }
    
    @isTest
    static void testSalesBookingBatchUpdate() {
        // Step 1: Insert some dummy Sales_Booking__c records
        List<Sales_Booking__c> bookingList = new List<Sales_Booking__c>();
        for (Integer i = 0; i < 5; i++) {
            bookingList.add(new Sales_Booking__c(Deal_Status__c = 'Cancelled'));
        }
        insert bookingList;
        
        // Step 2: Start the Batch
        Test.startTest();
        CommissionsManualTriggeringBatch batch = new CommissionsManualTriggeringBatch();
        Database.executeBatch(batch, 200); // 200 is the batch size
        Test.stopTest();
        
        // Step 3: Verify that records still exist (basic validation)
        List<Sales_Booking__c> updatedList = [SELECT Id, Name FROM Sales_Booking__c WHERE Id IN :bookingList];
        System.assertEquals(5, updatedList.size());
    }
}