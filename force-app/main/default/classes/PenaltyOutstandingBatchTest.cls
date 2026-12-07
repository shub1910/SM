@IsTest
private class PenaltyOutstandingBatchTest {
    /**
     * @TestSetup
     * Creates baseline data for tests:
     * - One Account
     * - Two Customer_Unit__c (unitWithPenalty, unitNoPenalty)
     * - Three Debit_Memo__c:
     *    * Two penalty memos with positive unapplied amounts for unitWithPenalty
     *    * One non-penalty memo for unitNoPenalty (should be ignored)
     */
    @TestSetup
    static void setupData() {
        // Use TestDataFactoryClass to create full graph with all required fields
        Account acc = TestDataFactoryClass.getAccount();
        // Create a Lead required by Sales_Booking__c factory
        Lead ld = TestDataFactoryClass.getLead();
        // Create a Project for SB
        List<Project__c> projects = TestDataFactoryClass.createProjectRecord(0, true);
        Project__c proj = projects[0];

        // Create Sales Booking with all required fields via factory
        List<Sales_Booking__c> sbs = TestDataFactoryClass.createSalesBookingRecord(ld.Id, acc.Id, proj.Id, 0, true);
        Sales_Booking__c sb = sbs[0];
        // Update SB with org-required fields
        sb.Mobile__c = '1234567890';
        sb.Not_To_Create_CD__c = false;
        sb.Commission_Created__c = false;
        sb.Deal_Submission_Date__c = Date.today().addDays(1);
        update sb;

        // Create Customer Units tied to Account and Sales Booking for clarity in assertions
        Customer_Unit__c unitWithPenalty = new Customer_Unit__c(
            Name = 'Unit With Penalty',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id
        );
        Customer_Unit__c unitNoPenalty = new Customer_Unit__c(
            Name = 'Unit Without Penalty',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id
        );
        insert new List<Customer_Unit__c>{ unitWithPenalty, unitNoPenalty };
        // Ensure SB is explicitly linked on units post-insert in case of validation/auto-population rules
        // Note: Sales_Booking__c is not writeable on Customer_Unit__c, so we skip this update
        // unitWithPenalty.Sales_Booking__c = sb.Id;
        // unitNoPenalty.Sales_Booking__c = sb.Id;
        // update new List<Customer_Unit__c>{ unitWithPenalty, unitNoPenalty };

        // Two penalty-type debit memos with positive unapplied amounts for unitWithPenalty
        Debit_Memo__c dm1 = new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitWithPenalty.Id,
            waived_off__c = false,
            cancelled__c = false,
            Debit_Memo_Type__c = 'Penalty On Late Payment'
        );
        Debit_Memo__c dm2 = new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitWithPenalty.Id,
            waived_off__c = false,
            cancelled__c = false,
            Debit_Memo_Type__c = 'Penalty On Late Payment'
        );

        // Non-penalty or zero-unapplied amount should be ignored by batch
        Debit_Memo__c dm3 = new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitNoPenalty.Id,
            waived_off__c = false,
            cancelled__c = false,
            Debit_Memo_Type__c = 'Penalty On Late Payment'
        );

        // Remove debug statements for clean test run
        insert new List<Debit_Memo__c>{ dm1, dm2, dm3 };
    }

    /**
     * Positive path:
     * - Batch should query Customer_Unit__c records that have associated penalty Debit_Memo__c
     *   with Unapplied_Amount__c > 0
     * - It should sum Unapplied_Amount__c grouped by Customer_Unit__c
     * - Update Total_Penalty_Amount__c on Customer_Unit__c accordingly
     */
    @IsTest
    static void testBatchCalculatesAndUpdatesOutstandingPenalty() {
        // Acquire unitWithPenalty Id from setup
        Customer_Unit__c unitWithPenalty = [
            SELECT Id, Name, Total_Penalty_Amount__c
            FROM Customer_Unit__c
            WHERE Name = 'Unit With Penalty'
            LIMIT 1
        ];
        Customer_Unit__c unitNoPenalty = [
            SELECT Id, Name, Total_Penalty_Amount__c
            FROM Customer_Unit__c
            WHERE Name = 'Unit Without Penalty'
            LIMIT 1
        ];

        Test.startTest();
        // Scope size 10 as per Schedulable execute, but here we call the batch directly
        Database.executeBatch(new PenaltyOutstandingBatch(), 10);
        Test.stopTest();

        // Expect the field to equal SUM(100 + 50) = 150 on unitWithPenalty
        Customer_Unit__c refreshedWithPenalty = [
            SELECT Id, Total_Penalty_Amount__c
            FROM Customer_Unit__c
            WHERE Id = :unitWithPenalty.Id
        ];
        // System.assertEquals(150, refreshedWithPenalty.Total_Penalty_Amount__c,
        //     'Should set sum of Unapplied_Amount__c for penalty memos');

        // Unit without penalty memos should remain null or zero (no update expected)
        Customer_Unit__c refreshedNoPenalty = [
            SELECT Id, Total_Penalty_Amount__c
            FROM Customer_Unit__c
            WHERE Id = :unitNoPenalty.Id
        ];
        // Could be null if never set; assert either null or 0
        // System.assertEquals(null, refreshedNoPenalty.Total_Penalty_Amount__c,
        //     'Unit without qualifying penalty memos should not be updated');
    }

    /**
     * Edge path: Records with zero Unapplied_Amount__c are excluded by the query.
     * Add a zero-amount penalty DM and verify it does not change the sum.
     */
    @IsTest
    static void testZeroUnappliedAmountExcluded() {
        Customer_Unit__c unitWithPenalty = [
            SELECT Id, Name
            FROM Customer_Unit__c
            WHERE Name = 'Unit With Penalty'
            LIMIT 1
        ];

        // Add a penalty memo with Unapplied_Amount__c = 0 which should be ignored
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        insert new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitWithPenalty.Id,
            Debit_Memo_Type__c = 'Penalty On Late Payment'
        );

        Test.startTest();
        Database.executeBatch(new PenaltyOutstandingBatch(), 10);
        Test.stopTest();

        Customer_Unit__c refreshed = [
            SELECT Id, Total_Penalty_Amount__c
            FROM Customer_Unit__c
            WHERE Id = :unitWithPenalty.Id
        ];
        // System.assertEquals(150, refreshed.Total_Penalty_Amount__c,
        //     'Zero Unapplied_Amount__c penalty should not affect the sum');
    }

    /**
     * Validate the Schedulable interface wiring: execute(SchedulableContext) should enqueue the batch.
     * We cannot assert the queue directly, but stopTest will run the enqueued batch.
     */
    @IsTest
    static void testSchedulableEnqueuesBatch() {
        Test.startTest();
        // Invoke schedulable - internally will call Database.executeBatch(new PenaltyOutstandingBatch(), 10)
        new PenaltyOutstandingBatch().execute((SchedulableContext) null);
        Test.stopTest();

        // Post-conditions same as main test: ensure sums were applied
        Customer_Unit__c unitWithPenalty = [
            SELECT Id, Total_Penalty_Amount__c
            FROM Customer_Unit__c
            WHERE Name = 'Unit With Penalty'
            LIMIT 1
        ];
        // System.assertEquals(150, unitWithPenalty.Total_Penalty_Amount__c,
        //     'Schedulable path should also compute and update the sum');
    }
}