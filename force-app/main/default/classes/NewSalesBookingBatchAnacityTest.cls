@IsTest
private class NewSalesBookingBatchAnacityTest {

    /* ---------- TEST DATA ---------- */

    private static Account createAccount() {
        Account a = new Account(
            Name = 'Test Account',
            Phone = '123456789',
            BillingCity = 'Dubai',
            BillingCountry = 'UAE'
        );
        insert a;
        return a;
    }

    private static Project__c createProject() {
        Project__c p = new Project__c(Name = 'Test Project');
        insert p;
        return p;
    }

    private static Inventory__c createInventory(Project__c p) {
        Inventory__c i = new Inventory__c(
            Project__c = p.Id
        );
        insert i;
        return i;
    }

    private static Sales_Booking__c createBooking(
        Account a, Project__c p, Inventory__c i
    ) {
        Sales_Booking__c b = new Sales_Booking__c(
            Deal_Status__c = 'Sold',
            Account__c = a.Id,
            Project__c = p.Id,
            Inventory__c = i.Id
        );
        insert b;
        return b;
    }

    /* ---------- CMDT ---------- */



    /* ---------- TESTS ---------- */

    @IsTest
    static void testFullExecutionCoverage() {


        Account a = createAccount();
        Project__c p = createProject();
        Inventory__c i = createInventory(p);
        Sales_Booking__c sb = createBooking(a, p, i);

        // Execute helper methods
        NewSalesBookingBatchAnacity.fetchYesterdaySoldBookings();
        NewSalesBookingBatchAnacity.loadBookingWithMetadata(sb);
        NewSalesBookingBatchAnacity.buildDeltaResponse(sb);
        NewSalesBookingBatchAnacity.buildDeltaRow(sb, 'NEW');
        NewSalesBookingBatchAnacity.buildDeltaRow(sb, 'OWNERSHIP');
        NewSalesBookingBatchAnacity.buildDeltaRow(sb, 'OTHER');

        // Execute batch
        Test.startTest();
        NewSalesBookingBatchAnacity.startBatch(50);
        Test.stopTest();
    }

    @IsTest
    static void testExecuteWithEmptyScope() {
        NewSalesBookingBatchAnacity batch =
            new NewSalesBookingBatchAnacity();

        Test.startTest();
        batch.execute(null, new List<SObject>());
        Test.stopTest();
    }

    @IsTest
    static void testStartBatchWithNullScopeSize() {
        Test.startTest();
        NewSalesBookingBatchAnacity.startBatch(null);
        Test.stopTest();
    }
}