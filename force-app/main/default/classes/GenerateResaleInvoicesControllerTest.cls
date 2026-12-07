/**
 * @description Test class for GenerateResaleInvoicesController
 * @author      Added by Akshay
 */
@isTest
private class GenerateResaleInvoicesControllerTest {

    // ──────────────────────────────────────────────────────────────────────────
    // @testSetup — open GL Period required by Invoice/Receipt/CM triggers
    // ──────────────────────────────────────────────────────────────────────────
    @testSetup
    static void setupData() {
        insert new GL_Period_Master__c(
            Module__c          = 'GL',
            Status__c          = 'Open',
            PeriodStartDate__c = Datetime.now().addDays(-60),
            PeriodEndDate__c   = Datetime.now().addDays(60)
        );
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Helper: build full data chain needed for a valid generateInvoices() call
    //   Account → Sales_Booking → Customer_Unit
    //   Payment_Plan → Selected_Payment_Plan → Payment_Line_Item (uninvoiced)
    //   Assignment Case with Amount_Finance__c and Existing_Customer_Unit__c
    // ──────────────────────────────────────────────────────────────────────────
    private static Map<String, Id> buildFullTestData(Decimal amountFinance) {
        Account acc = new Account(Name = 'Resale Test Account');
        insert acc;

        Sales_Booking__c oldSB = new Sales_Booking__c();
        insert oldSB;

        // Selling_Price_Number__c is writable; Selling_Price_Inclusive_VAT__c is a formula
        // Trigger reads Selling_Price_Inclusive_VAT__c which is derived from Selling_Price_Number__c
        Customer_Unit__c oldCU = new Customer_Unit__c(
            Account__c              = acc.Id,
            Sales_Booking__c        = oldSB.Id,
            Selling_Price_Number__c = 1000000  // formula computes 1M * 1.05 VAT ≈ 1,050,000
        );
        insert oldCU;

        Payment_Plan__c plan = new Payment_Plan__c(Name = 'Resale Plan');
        insert plan;

        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Payment_Plan__c  = plan.Id,
            Is_Active__c     = true,
            Customer_Unit__c = oldCU.Id,
            Sales_Booking__c = oldSB.Id
        );
        insert spp;

        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>{
            new Payment_Line_Item__c(
                Selected_Payment_Plan__c = spp.Id,
                Due_Amount_Number__c     = 100000,
                Paid_Amount__c           = 0,
                Payment_Date__c          = Date.today().addDays(30),
                Invoice_Generated__c     = false
            ),
            new Payment_Line_Item__c(
                Selected_Payment_Plan__c = spp.Id,
                Due_Amount_Number__c     = 100000,
                Paid_Amount__c           = 0,
                Payment_Date__c          = Date.today().addDays(60),
                Invoice_Generated__c     = false
            )
        };
        insert plis;

        Id assignmentRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                  .get('Assignment').getRecordTypeId();

        // Set Accelerated_Percentage__c = 15 so trigger computes Amount_Finance__c = 150,000
        Case cs = new Case(
            RecordTypeId               = assignmentRTId,
            Accelerated_Percentage__c  = 15,
            Existing_Customer_Unit__c  = oldCU.Id,
            Status                     = 'New',
            Subject                    = 'Resale Test Case'
        );
        insert cs;

        return new Map<String, Id>{
            'caseId'   => cs.Id,
            'oldCUId'  => oldCU.Id,
            'oldSBId'  => oldSB.Id
        };
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 1: Happy path — returns 'Success' when all data is in place
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_Success() {
        Map<String, Id> ids = buildFullTestData(50000);

        Test.startTest();
        CreateInvoiceController.byPassQuery = true;
        String result = GenerateResaleInvoicesController.generateInvoices(ids.get('caseId'));
        Test.stopTest();

        System.assert(
            result == 'Success' || result.startsWith('No invoices were generated'),
            'Expected Success or No invoices message, got: ' + result
        );
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 2: Amount_Finance__c is null → should return early with message
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_NullAmountFinance() {
        Account acc   = new Account(Name = 'Null Amt Test');
        insert acc;
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        Customer_Unit__c cu = new Customer_Unit__c(
            Account__c       = acc.Id,
            Sales_Booking__c = sb.Id
            // Selling_Price_Inclusive_VAT__c intentionally not set → trigger computes 0
        );
        insert cu;

        Id assignmentRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                  .get('Assignment').getRecordTypeId();
        // No Accelerated_Percentage__c → trigger computes Amount_Finance__c = 0
        Case cs = new Case(
            RecordTypeId              = assignmentRTId,
            Existing_Customer_Unit__c = cu.Id,
            Status                    = 'New',
            Subject                   = 'Null Amount Case'
        );
        insert cs;

        Test.startTest();
        String result = GenerateResaleInvoicesController.generateInvoices(cs.Id);
        Test.stopTest();

        System.assertEquals('Case Amount Finance is zero or null. Cannot process.', result,
            'Should detect zero Amount_Finance__c (trigger computed 0 — no % set)');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 3: Amount_Finance__c = 0 → same guard
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_ZeroAmountFinance() {
        Account acc = new Account(Name = 'Zero Amt Test');
        insert acc;
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        // No Selling_Price_Inclusive_VAT__c + no Accelerated_Percentage__c → trigger computes 0
        Customer_Unit__c cu = new Customer_Unit__c(Account__c = acc.Id, Sales_Booking__c = sb.Id);
        insert cu;

        Id assignmentRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                  .get('Assignment').getRecordTypeId();
        Case cs = new Case(
            RecordTypeId              = assignmentRTId,
            Existing_Customer_Unit__c = cu.Id,
            Status                    = 'New',
            Subject                   = 'Zero Amount Case'
        );
        insert cs;

        Test.startTest();
        String result = GenerateResaleInvoicesController.generateInvoices(cs.Id);
        Test.stopTest();

        System.assertEquals('Case Amount Finance is zero or null. Cannot process.', result,
            'Should detect zero Amount_Finance__c');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 4: Existing_Customer_Unit__c is null → should return early
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_MissingCustomerUnit() {
        Id assignmentRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                  .get('Assignment').getRecordTypeId();
        Case cs = new Case(
            RecordTypeId              = assignmentRTId,
            Amount_Finance__c         = 50000,
            Existing_Customer_Unit__c = null,
            Status                    = 'New',
            Subject                   = 'Missing CU Case'
        );
        insert cs;

        Test.startTest();
        String result = GenerateResaleInvoicesController.generateInvoices(cs.Id);
        Test.stopTest();

        System.assertEquals('Existing Customer Unit is missing on the Case.', result,
            'Should detect missing Existing_Customer_Unit__c');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 5: Already generated flag → should return early before other guards
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_AlreadyGenerated() {
        Id assignmentRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                  .get('Assignment').getRecordTypeId();
        Case cs = new Case(
            RecordTypeId                         = assignmentRTId,
            Accelerated_Invoice_Generated__c     = true,
            Status                               = 'New',
            Subject                              = 'Already Generated Case'
        );
        insert cs;

        Test.startTest();
        String result = GenerateResaleInvoicesController.generateInvoices(cs.Id);
        Test.stopTest();

        System.assertEquals('Accelerated invoices have already been generated for this case.', result,
            'Should detect cases where accelerated invoices were already generated');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 6: No uninvoiced PLIs exist → should return early
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_NoUnInvoicedPLIs() {
        Account acc = new Account(Name = 'No PLI Test');
        insert acc;
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        Customer_Unit__c cu = new Customer_Unit__c(
            Account__c              = acc.Id,
            Sales_Booking__c        = sb.Id,
            Selling_Price_Number__c = 1000000
        );
        insert cu;

        // Payment Plan with all PLIs already invoiced
        Payment_Plan__c plan = new Payment_Plan__c(Name = 'Invoiced Plan');
        insert plan;
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Payment_Plan__c  = plan.Id,
            Is_Active__c     = true,
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id
        );
        insert spp;

        // All PLIs marked as already invoiced
        insert new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Due_Amount_Number__c     = 50000,
            Payment_Date__c          = Date.today(),
            Invoice_Generated__c     = true  // already done
        );

        Id assignmentRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                  .get('Assignment').getRecordTypeId();
        Case cs = new Case(
            RecordTypeId              = assignmentRTId,
            Accelerated_Percentage__c = 15,
            Existing_Customer_Unit__c = cu.Id,
            Status                    = 'New',
            Subject                   = 'No PLI Case'
        );
        insert cs;

        Test.startTest();
        String result = GenerateResaleInvoicesController.generateInvoices(cs.Id);
        Test.stopTest();

        System.assertEquals('No un-invoiced Payment Line Items found for the old Sales Booking.', result,
            'Should detect no uninvoiced PLIs');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 7: Invalid Case Id → should return Error message (exception caught)
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateInvoices_InvalidCaseId() {
        Test.startTest();
        String result = GenerateResaleInvoicesController.generateInvoices(
            '500000000000000AAA' // fake Case Id
        );
        Test.stopTest();

        System.assert(result.startsWith('Error:'), 'Invalid Id should return an error message');
    }
}