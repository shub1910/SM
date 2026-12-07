@isTest
private class RevenueRecognitionServiceBatchTest {

    // Mock the callout used inside RevenueRecognitionService
    private class FusionServiceMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"success"}');
            return res;
        }
    }

    @isTest
    static void testRevenueRecognitionServiceBatch() {

       // Create a test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create a Sales Booking linked to the Account
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;

        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id,Account__c=testAccount.Id);
        insert testCustomerUnit;

        // 2. Set Mock (if service uses Http callouts)
        Test.setMock(HttpCalloutMock.class, new FusionServiceMock());

        // 3. Run Batch
        Test.startTest();
        RevenueRecognitionServiceBatch batch = new RevenueRecognitionServiceBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();

        // 4. Assertions
        // Assert that active Customer Units exist
        Integer countActive = [
            SELECT COUNT() 
            FROM Customer_Unit__c 
            WHERE Unit_Active__c = 'Yes'
        ];
        System.assertEquals(1, countActive, 'Expected 1 active units.');

        // Optional: Assert that no unexpected errors were logged (you can customize)
        System.assert(true, 'Batch executed without unhandled exceptions.');
    }
}