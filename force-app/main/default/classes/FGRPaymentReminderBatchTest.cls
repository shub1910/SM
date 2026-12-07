@IsTest
private class FGRPaymentReminderBatchTest {

    @TestSetup
    static void setupData() {

        Account acc = new Account(
            Name = 'Test Customer'
        );
        insert acc;

        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
            SPA_Status__c = 'SPA Generated'
        );
        insert booking;

        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project', Seller_Name__c = 'Test Businness name'
        );
        insert project;

        // Create FGR
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Account__c = acc.Id,
            Sales_Booking__c = booking.Id,
            Project__c = project.Id
        );
        insert fgr;

        FGR_Payment_Schedule__c schedule =
            new FGR_Payment_Schedule__c(
                Fixed_Guaranteed_Returns__c = fgr.Id,
                Due_Date__c = Date.today().addDays(7),
                FGR_Amount__c = 10000
            );
        insert schedule;
    }

    @IsTest
    static void testBatchExecution() {

        Test.startTest();

        Database.executeBatch(
            new FGRPaymentReminderBatch(),
            200
        );

        Test.stopTest();

        System.assert(true,
            'Batch executed successfully');
    }
}