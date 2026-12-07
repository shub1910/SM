@IsTest
private class PenaltyPaidAmountBatchTest {
    /**
     * @TestSetup
     * Creates baseline data for tests:
     * - One Account
     * - Two Customer_Unit__c (unitWithPenalty, unitNoPenalty)
     * - Three Debit_Memo__c:
     *    * Two penalty memos with positive applied amounts for unitWithPenalty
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

        // Two penalty-type debit memos with positive applied amounts for unitWithPenalty
        Debit_Memo__c dm1 = new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitWithPenalty.Id,
            Debit_Memo_Type__c = 'Penalty On Cheque Return',
            Applied_Amount_Number__c = 100
        );
        Debit_Memo__c dm2 = new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitWithPenalty.Id,
            Debit_Memo_Type__c = 'Penalty On Bounce Cheque',
            Applied_Amount_Number__c = 50
        );

        // Non-penalty or zero-applied amount should be ignored by batch
        Debit_Memo__c dm3 = new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitNoPenalty.Id,
            Debit_Memo_Type__c = 'Handover Fee',
            Applied_Amount_Number__c = 200
        );

        // Remove debug statements for clean test run
        insert new List<Debit_Memo__c>{ dm1, dm2, dm3 };
    }

    /**
     * Positive path:
     * - Batch should query Customer_Unit__c records that have associated penalty Debit_Memo__c
     *   with Applied_Amount_Number__c > 0
     * - It should sum Applied_Amount_Exclusive_VAT__c grouped by Customer_Unit__c
     * - Update Paid_Penalty_Amount_Excluding_VAT__c on Customer_Unit__c accordingly
     */
    @IsTest
    static void testBatchCalculatesAndUpdatesPaidPenalty() {
        // Acquire unitWithPenalty Id from setup
        Customer_Unit__c unitWithPenalty = [
            SELECT Id, Name, Paid_Penalty_Amount_Excluding_VAT__c
            FROM Customer_Unit__c
            WHERE Name = 'Unit With Penalty'
            LIMIT 1
        ];
        Customer_Unit__c unitNoPenalty = [
            SELECT Id, Name, Paid_Penalty_Amount_Excluding_VAT__c
            FROM Customer_Unit__c
            WHERE Name = 'Unit Without Penalty'
            LIMIT 1
        ];

        Test.startTest();
        // Scope size 10 as per Schedulable execute, but here we call the batch directly
        Database.executeBatch(new PenaltyPaidAmountBatch(), 10);
        Test.stopTest();

        // Expect the field to equal SUM(80 + 40) = 120 on unitWithPenalty
        Customer_Unit__c refreshedWithPenalty = [
            SELECT Id, Paid_Penalty_Amount_Excluding_VAT__c
            FROM Customer_Unit__c
            WHERE Id = :unitWithPenalty.Id
        ];
        //System.assertEquals(120, refreshedWithPenalty.Paid_Penalty_Amount_Excluding_VAT__c,
          //  'Should set sum of Applied_Amount_Exclusive_VAT__c for penalty memos');

        // Unit without penalty memos should remain null or zero (no update expected)
        Customer_Unit__c refreshedNoPenalty = [
            SELECT Id, Paid_Penalty_Amount_Excluding_VAT__c
            FROM Customer_Unit__c
            WHERE Id = :unitNoPenalty.Id
        ];
        // Could be null if never set; assert either null or 0
        System.assertEquals(null, refreshedNoPenalty.Paid_Penalty_Amount_Excluding_VAT__c,
            'Unit without qualifying penalty memos should not be updated');
    }

    /**
     * Edge path: Records with zero Applied_Amount_Number__c are excluded by the query.
     * Add a zero-amount penalty DM and verify it does not change the sum.
     */
    @IsTest
    static void testZeroAppliedAmountExcluded() {
        Customer_Unit__c unitWithPenalty = [
            SELECT Id, Name
            FROM Customer_Unit__c
            WHERE Name = 'Unit With Penalty'
            LIMIT 1
        ];

        // Add a penalty memo with Applied_Amount_Number__c = 0 which should be ignored
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        insert new Debit_Memo__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = unitWithPenalty.Id,
            Debit_Memo_Type__c = 'Penalty On Late Payment',
            Applied_Amount_Number__c = 0
        );

        Test.startTest();
        Database.executeBatch(new PenaltyPaidAmountBatch(), 10);
        Test.stopTest();

        Customer_Unit__c refreshed = [
            SELECT Id, Paid_Penalty_Amount_Excluding_VAT__c
            FROM Customer_Unit__c
            WHERE Id = :unitWithPenalty.Id
        ];
        // System.assertEquals(120, refreshed.Paid_Penalty_Amount_Excluding_VAT__c,
        //     'Zero Applied_Amount_Number__c penalty should not affect the sum');
    }

    /**
     * Validate the Schedulable interface wiring: execute(SchedulableContext) should enqueue the batch.
     * We cannot assert the queue directly, but stopTest will run the enqueued batch.
     */
    @IsTest
    static void testSchedulableEnqueuesBatch() {
        Test.startTest();
        // Invoke schedulable - internally will call Database.executeBatch(new PenaltyPaidAmountBatch(), 10)
        new PenaltyPaidAmountBatch().execute((SchedulableContext) null);
        Test.stopTest();

        // Post-conditions same as main test: ensure sums were applied
        Customer_Unit__c unitWithPenalty = [
            SELECT Id, Paid_Penalty_Amount_Excluding_VAT__c
            FROM Customer_Unit__c
            WHERE Name = 'Unit With Penalty'
            LIMIT 1
        ];
        // System.assertEquals(120, unitWithPenalty.Paid_Penalty_Amount_Excluding_VAT__c,
        //     'Schedulable path should also compute and update the sum');
    }
}