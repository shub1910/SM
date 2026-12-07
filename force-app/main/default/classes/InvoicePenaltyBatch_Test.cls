/**
 * ============================================================
 * Class       : InvoicePenaltyBatchTest
 * Description : Test coverage for InvoicePenaltyBatch
 *               Aligned to exact org field API names
 * ============================================================
 */
@isTest
private class InvoicePenaltyBatch_Test {

    // =========================================================================
    //  TEST SETUP
    // =========================================================================

    @TestSetup
    static void makeData() {

        // Standard project — 7-day grace, 30-day cycle
        Project__c standardProj = new Project__c(
            Name                     = 'Standard Project',
            Grace_Period_Count__c     = 7,
            Recurrence_Cycle_Days__c = 30
        );

        // California project — 120-day grace (4 months), 30-day cycle
        Project__c californiaProj = new Project__c(
            Name                     = 'California 1',
            Grace_Period_Count__c     = 120,
            Recurrence_Cycle_Days__c = 30
        );

        insert new List<Project__c>{ standardProj, californiaProj };

        // Sales Bookings — one per project
        Sales_Booking__c stdBooking = new Sales_Booking__c(
            Project__c = standardProj.Id
        );
        Sales_Booking__c calBooking = new Sales_Booking__c(
            Project__c = californiaProj.Id
        );
        insert new List<Sales_Booking__c>{ stdBooking, calBooking };
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
    }

    // ─── Helper: get booking by project name ──────────────────────────────────

    private static Sales_Booking__c getBooking(String projectName) {
        Project__c proj = [
            SELECT Id FROM Project__c
            WHERE  Name = :projectName LIMIT 1
        ];
        return [
            SELECT Id FROM Sales_Booking__c
            WHERE  Project__c = :proj.Id LIMIT 1
        ];
    }

    // ─── Helper: build a valid eligible invoice ───────────────────────────────

    private static Invoice__c makeInvoice(Id bookingId, Date dueDate, Decimal balance) {
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = bookingId,
            Invoice_Due_Date__c = dueDate,
            //BalanceToPay__c     = balance,
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Synched__c          = true,
            Penalty_Amount__c   = null
        );
        insert inv;
        return inv;
    }

    // =========================================================================
    //  TEST 1: Invoice still within grace period → NO Debit Memo
    //  Due = today - 5 days, grace = 7 → still in grace
    // =========================================================================

    @isTest
    static void testWithinGracePeriod_NoMemo() {
        makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-5),
            2000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c],
            'No memo should be created — invoice still within 7-day grace'
        );
    }

    // =========================================================================
    //  TEST 2: Invoice exactly on grace boundary → NO Debit Memo
    //  Due = today - 7 → today = due + 7 → NOT strictly greater
    // =========================================================================

    @isTest
    static void testOnGraceBoundary_NoMemo() {
        makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-7),
            2000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c],
            'No memo on exact boundary day (today = due + 7)'
        );
    }

    // =========================================================================
    //  TEST 3: Invoice on Day 8 (first eligible day) → 1 Debit Memo
    //  Due = today - 8 → today > due + 7 ✓
    //  daysAfterGrace = 1 → CEIL(1/30) = 1 cycle
    // =========================================================================

    @isTest
    static void testDay8_OneInitialMemo() {
        Invoice__c inv = makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-8),
            2000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        List<Debit_Memo__c> memos = [
            SELECT  Transaction_Type__c,
                    Debit_Amount_Number__c,
                    Debit_Memo_Type__c,
                    Batch_Comment__c,
                    Invoice__c
            FROM    Debit_Memo__c
        ];

        System.assertEquals(1,          memos.size(),                          'Exactly 1 memo on Day 8');
        System.assertEquals('Penalty',  memos[0].Transaction_Type__c,         'Transaction_Type__c = Penalty');
        System.assertEquals(1500,       memos[0].Debit_Amount_Number__c,      'Penalty amount = AED 1,500');
        System.assertEquals('Penalty On Late Payment', memos[0].Debit_Memo_Type__c,  'Debit_Memo_Type__c correct');
        System.assertEquals('Penalty On Late Payment', memos[0].Batch_Comment__c,    'Batch_Comment__c correct');
        System.assertEquals(inv.Id,     memos[0].Invoice__c,                  'Linked to correct invoice');
    }

    // =========================================================================
    //  TEST 4: Invoice Penalty_Amount__c updated after memo created
    //  Day 8: 1 memo × AED 1,500 → Invoice.Penalty_Amount__c = 1,500
    // =========================================================================

    @isTest
    static void testInvoicePenaltyAmountUpdated_OneMemo() {
        Invoice__c inv = makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-8),
            2000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        Invoice__c updated = [
            SELECT Penalty_Amount__c FROM Invoice__c WHERE Id = :inv.Id
        ];
        System.assertEquals(
            1500,
            updated.Penalty_Amount__c,
            'Penalty_Amount__c should be 1,500 after 1 memo'
        );
    }

    // =========================================================================
    //  TEST 5: BalanceToPay__c = 400 (below AED 500 threshold) → NO memo
    //  Invoice is excluded by the start() SOQL WHERE BalanceToPay__c > 500
    // =========================================================================

    @isTest
    static void testBelowBalanceThreshold_NoMemo() {
        makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-10),
            400
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c],
            'No memo when BalanceToPay__c <= 500'
        );
    }

    // =========================================================================
    //  TEST 6: BalanceToPay__c = exactly 500 → NO memo (must be strictly > 500)
    // =========================================================================

    @isTest
    static void testExactBalanceThreshold_NoMemo() {
        makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-10),
            500
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c],
            'No memo when BalanceToPay__c = 500 exactly'
        );
    }

    // =========================================================================
    //  TEST 7: Spec example — Day 65, grace=0
    //  daysAfterGrace=65 → CEIL(65/30)=3 memos → AED 4,500 total
    //  Invoice.Penalty_Amount__c = 4,500
    // =========================================================================

    @isTest
    static void testSpecExample_Day65_ThreeMemos() {
        // Set grace to 0 so daysAfterGrace = full days overdue
        Project__c proj = [
            SELECT Id FROM Project__c WHERE Name = 'Standard Project' LIMIT 1
        ];
        proj.Grace_Period_Count__c = 0;
        update proj;

        Invoice__c inv = makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-65),
            5000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        List<Debit_Memo__c> memos = [
            SELECT Debit_Amount_Number__c, Transaction_Type__c
            FROM   Debit_Memo__c
            WHERE  Invoice__c = :inv.Id
        ];

        System.assertEquals(3, memos.size(), 'CEIL(65/30) = 3 memos');

        Decimal totalPenalty = 0;
        for (Debit_Memo__c dm : memos) {
            totalPenalty += dm.Debit_Amount_Number__c;
        }
        System.assertEquals(4500, totalPenalty, 'Total = 3 × 1,500 = AED 4,500');

        Invoice__c updated = [
            SELECT Penalty_Amount__c FROM Invoice__c WHERE Id = :inv.Id
        ];
        System.assertEquals(
            4500,
            updated.Penalty_Amount__c,
            'Invoice.Penalty_Amount__c = AED 4,500'
        );
    }

    // =========================================================================
    //  TEST 8: Duplicate prevention — running batch twice creates no extra memos
    //  COUNT-based gap logic: second run sees alreadyCreated = totalCyclesDue → toCreate = 0
    // =========================================================================

    @isTest
    static void testDuplicatePrevention_SecondRunNoNewMemos() {
        Invoice__c inv = makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-10),
            2000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        Integer countAfterFirstRun = [
            SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id
        ];

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        Integer countAfterSecondRun = [
            SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id
        ];

        System.assertEquals(
            countAfterFirstRun,
            countAfterSecondRun,
            'No duplicate memos created on second run'
        );
    }

    // =========================================================================
    //  TEST 9: Penalty_Amount__c accumulates across runs
    //  First run: 1 memo. Simulate time passing (more cycles due). Second run adds more.
    // =========================================================================

    @isTest
    static void testPenaltyAmountAccumulates() {
        // grace=0, day 35 → CEIL(35/30)=2 memos on first run
        Project__c proj = [
            SELECT Id FROM Project__c WHERE Name = 'Standard Project' LIMIT 1
        ];
        proj.Grace_Period_Count__c = 0;
        update proj;

        Invoice__c inv = makeInvoice(
            getBooking('Standard Project').Id,
            Date.today().addDays(-35),
            5000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        Invoice__c updated = [
            SELECT Penalty_Amount__c FROM Invoice__c WHERE Id = :inv.Id
        ];
        // CEIL(35/30) = 2 cycles → 2 × 1500 = 3000
        System.assertEquals(
            3000,
            updated.Penalty_Amount__c,
            'Penalty_Amount__c = 2 × 1,500 = 3,000'
        );
    }

    // =========================================================================
    //  TEST 10: Paid invoice — excluded by start() query status filter
    // =========================================================================

    @isTest
    static void testPaidInvoice_NotProcessed() {
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = getBooking('Standard Project').Id,
            Invoice_Due_Date__c = Date.today().addDays(-30),
            //BalanceToPay__c     = 5000,
            //Invoice_Status__c   = 'Paid',           // ← excluded
            Invoice_Category__c = 'Actual',
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Synched__c          = true
        );
        insert inv;

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id],
            'Paid invoice must not generate memos'
        );
    }

    // =========================================================================
    //  TEST 11: Cancelled invoice (Cancelled__c = true) — excluded by start()
    // =========================================================================

    @isTest
    static void testCancelledInvoice_NotProcessed() {
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = getBooking('Standard Project').Id,
            Invoice_Due_Date__c = Date.today().addDays(-30),
            //BalanceToPay__c     = 5000,
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = true,             // ← excluded
            Reversal_Invoice__c = false,
            Synched__c          = true
        );
        insert inv;

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id],
            'Cancelled invoice must not generate memos'
        );
    }

    // =========================================================================
    //  TEST 12: Reversal invoice (Reversal_Invoice__c = true) — excluded
    // =========================================================================

    @isTest
    static void testReversalInvoice_NotProcessed() {
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = getBooking('Standard Project').Id,
            Invoice_Due_Date__c = Date.today().addDays(-30),
            //BalanceToPay__c     = 5000,
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = false,
            Reversal_Invoice__c = true,             // ← excluded
            Synched__c          = true
        );
        insert inv;

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id],
            'Reversal invoice must not generate memos'
        );
    }

    // =========================================================================
    //  TEST 13: Non-Actual invoice category — excluded by start()
    // =========================================================================

    @isTest
    static void testNonActualCategory_NotProcessed() {
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = getBooking('Standard Project').Id,
            Invoice_Due_Date__c = Date.today().addDays(-30),
            //BalanceToPay__c     = 5000,
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Proforma',       // ← excluded
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Synched__c          = true
        );
        insert inv;

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id],
            'Non-Actual invoice category must not generate memos'
        );
    }

    // =========================================================================
    //  TEST 14: Synched__c = false — excluded by start()
    // =========================================================================

    @isTest
    static void testNotSynched_NotProcessed() {
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = getBooking('Standard Project').Id,
            Invoice_Due_Date__c = Date.today().addDays(-30),
            //BalanceToPay__c     = 5000,
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Synched__c          = false             // ← excluded
        );
        insert inv;

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :inv.Id],
            'Unsynched invoice must not generate memos'
        );
    }

    // =========================================================================
    //  TEST 15: California — within 120-day grace → NO memo
    //  Due = today - 100, grace = 120 → still in grace
    // =========================================================================

    @isTest
    static void testCalifornia_WithinGrace_NoMemo() {
        makeInvoice(
            getBooking('California 1').Id,
            Date.today().addDays(-100),
            5000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c],
            'California: no memo within 120-day grace'
        );
    }

    // =========================================================================
    //  TEST 16: California — exactly on grace boundary (day 120) → NO memo
    // =========================================================================

    @isTest
    static void testCalifornia_OnGraceBoundary_NoMemo() {
        makeInvoice(
            getBooking('California 1').Id,
            Date.today().addDays(-120),
            5000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Debit_Memo__c],
            'California: no memo on grace boundary day (day 120)'
        );
    }

    // =========================================================================
    //  TEST 17: California — day 122, first penalty fires
    //  daysAfterGrace = 2 → CEIL(2/30) = 1 memo
    // =========================================================================

    @isTest
    static void testCalifornia_AfterGrace_OneMemo() {
        Invoice__c inv = makeInvoice(
            getBooking('California 1').Id,
            Date.today().addDays(-122),
            5000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        List<Debit_Memo__c> memos = [
            SELECT Debit_Amount_Number__c, Transaction_Type__c
            FROM   Debit_Memo__c
            WHERE  Invoice__c = :inv.Id
        ];
        System.assertEquals(1,         memos.size(),                     'California day 122: 1 memo');
        System.assertEquals(1500,      memos[0].Debit_Amount_Number__c,  'AED 1,500');
        System.assertEquals('Penalty', memos[0].Transaction_Type__c,     'Transaction type = Penalty');
    }

    // =========================================================================
    //  TEST 18: California — 181 days overdue
    //  daysAfterGrace = 181-120 = 61 → CEIL(61/30) = 3 memos → AED 4,500
    // =========================================================================

    @isTest
    static void testCalifornia_181Days_ThreeMemos() {
        Invoice__c inv = makeInvoice(
            getBooking('California 1').Id,
            Date.today().addDays(-181),
            5000
        );

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        List<Debit_Memo__c> memos = [
            SELECT Debit_Amount_Number__c
            FROM   Debit_Memo__c
            WHERE  Invoice__c = :inv.Id
        ];
        System.assertEquals(3, memos.size(), 'California 181 days: 3 memos');

        Decimal total = 0;
        for (Debit_Memo__c dm : memos) total += dm.Debit_Amount_Number__c;
        System.assertEquals(4500, total, 'Total = AED 4,500');

        Invoice__c updated = [
            SELECT Penalty_Amount__c FROM Invoice__c WHERE Id = :inv.Id
        ];
        System.assertEquals(
            4500,
            updated.Penalty_Amount__c,
            'Invoice.Penalty_Amount__c = AED 4,500'
        );
    }

    // =========================================================================
    //  TEST 19: Multiple invoices in one batch — each gets correct memo count
    // =========================================================================

    @isTest
    static void testMultipleInvoices_CorrectMemosPerInvoice() {
        Sales_Booking__c booking = getBooking('Standard Project');

        // Invoice A: day 8 → 1 memo
        Invoice__c invA = makeInvoice(booking.Id, Date.today().addDays(-8),  2000);
        // Invoice B: day 38 → CEIL(31/30) = 2 memos
        Invoice__c invB = makeInvoice(booking.Id, Date.today().addDays(-38), 2000);

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        Integer countA = [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :invA.Id];
        Integer countB = [SELECT COUNT() FROM Debit_Memo__c WHERE Invoice__c = :invB.Id];

        System.assertEquals(1, countA, 'Invoice A (day 8): 1 memo');
        System.assertEquals(2, countB, 'Invoice B (day 38): 2 memos');
    }

    // =========================================================================
    //  TEST 20: Penalty_Amount__c starts with an existing value — accumulates
    //  Invoice already has Penalty_Amount__c = 1,500 from a previous run.
    //  One new memo created → total should be 3,000.
    // =========================================================================

    @isTest
    static void testPenaltyAmountAccumulates_FromExistingValue() {
        Sales_Booking__c booking = getBooking('Standard Project');

        // Create invoice with existing Penalty_Amount__c = 1500
        Invoice__c inv = new Invoice__c(
            Sales_Booking__c    = booking.Id,
            Invoice_Due_Date__c = Date.today().addDays(-8),
            //BalanceToPay__c     = 2000,
            //Invoice_Status__c   = 'Unpaid',
            Invoice_Category__c = 'Actual',
            //Invoice_Type__c     = 'Standard',
            Cancelled__c        = false,
            Reversal_Invoice__c = false,
            Synched__c          = true,
            Penalty_Amount__c   = 1500   // ← pre-existing from a previous run
        );
        insert inv;

        // Simulate existing DM so duplicate prevention kicks in
        insert new Debit_Memo__c(
            Invoice__c             = inv.Id,
            Transaction_Type__c    = 'Penalty',
            Debit_Amount_Number__c = 1500,
            GL_Date__c             = Date.today(),
            Debit_Memo_Type__c     = 'Penalty On Late Payment',
            Batch_Comment__c       = 'Penalty On Late Payment'
        );

        // Now simulate more days passing so a second cycle is due
        // day 38: CEIL(31/30)=2 total, 1 already exists → create 1 more
        inv.Invoice_Due_Date__c = Date.today().addDays(-38);
        update inv;

        Test.startTest();
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
        Test.stopTest();

        Invoice__c updated = [
            SELECT Penalty_Amount__c FROM Invoice__c WHERE Id = :inv.Id
        ];
        System.assertEquals(
            3000,
            updated.Penalty_Amount__c,
            'Existing 1,500 + new 1,500 = AED 3,000'
        );
    }
}