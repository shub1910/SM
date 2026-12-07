@isTest
public class CommissionDateHelperTest {

    private static final String MILESTONE_IMMEDIATE     = 'Immediate';
    private static final String MILESTONE_ON_COMPLETION = 'On Completion';
    private static final Date RATE_CUTOFF = Date.valueOf(
        AppSetting__mdt.getInstance('Commission_Down_Payment_Rate_Cutoff').TextValue__c.trim()
    );

    @TestSetup
    static void setupData() {

        openGLPeriod();

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Project__c project = new Project__c(Name = 'Test Project', Project_Code__c = 'P001');
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Existing_Oracle_Sales_Booking_No__c = 'TEST-123',
            Deal_Submission_Date__c = RATE_CUTOFF,
            SPA_Execution_Date__c = Date.today()
        );
        insert salesBooking;

        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Approval_Check__c = true,
            Approval_Step_Status__c = 'Approved by CEO',
            Bypass_Approval__c = true,
            Project__c = project.Id
        );
        insert paymentPlan;

        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 3; i++) {
            units.add(new Customer_Unit__c(
                Account__c = acc.Id,
                Sales_Booking__c = salesBooking.Id,
                Project__c = project.Id,
                SPA_Execution_Date__c = Date.today(),
                Status__c = 'Sold'
            ));
        }
        insert units;

        List<Selected_Payment_Plan__c> selectedPlans = new List<Selected_Payment_Plan__c>();
        for (Customer_Unit__c cu : units) {
            selectedPlans.add(new Selected_Payment_Plan__c(
                Payment_Plan__c = paymentPlan.Id,
                Customer_Unit__c = cu.Id,
                Is_Active__c = true
            ));
        }
        insert selectedPlans;

        // Create each milestone once (single DML) and reuse it for every line item
        Payment_Milestones__c pmImmediate    = buildMilestone(MILESTONE_IMMEDIATE);
        Payment_Milestones__c pmOnCompletion = buildMilestone(MILESTONE_ON_COMPLETION);
        insert new List<Payment_Milestones__c>{ pmImmediate, pmOnCompletion };

        List<Payment_Line_Item__c> lineItems = new List<Payment_Line_Item__c>();
        Integer installmentNo = 1;
        for (Selected_Payment_Plan__c spp : selectedPlans) {
            lineItems.add(buildPaymentLineItem(spp.Id, pmImmediate.Id, installmentNo++));
            lineItems.add(buildPaymentLineItem(spp.Id, pmOnCompletion.Id, installmentNo++));
        }
        insert lineItems;
    }

    private static Payment_Milestones__c buildMilestone(String milestone) {
        return new Payment_Milestones__c(
            Milestone_Event__c = milestone,
            Milestone_Event_Arabic__c = milestone
        );
    }

    private static Payment_Line_Item__c buildPaymentLineItem(Id selectedPlanId, Id milestoneId, Integer installmentNo) {
        return new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPlanId,
            Installment__c = 'I' + String.valueOf(10000 + installmentNo).substring(1),
            Milestone__c = milestoneId,
            Due_Amount_Number__c = 1000,
            Payment_Date__c = Date.today() + 2,
            Paid_Amount_Number__c = 1000,
            Percent__c = 5
        );
    }

    private static List<Customer_Unit__c> getUnits() {
        return [SELECT Id, Sales_Booking__c FROM Customer_Unit__c ORDER BY Id];
    }

    private static Payment_Line_Item__c getPaymentTerm(Id unitId, String milestone) {
        return [SELECT Id FROM Payment_Line_Item__c
                WHERE Selected_Payment_Plan__r.Customer_Unit__c = :unitId
                AND Milestone__r.Milestone_Event__c = :milestone
                LIMIT 1];
    }
    
    private static Invoice__c buildInvoice(Id unitId, String description, String itemType, Id paymentTermId) {
        return new Invoice__c(
            Customer_Unit__c = unitId,
            Invoice_Description__c = description,
            Invoice_Item_type__c = itemType,
            Validated__c = true,
            Payment_Term__c = paymentTermId,
            Cancelled__c = false
        );
    }

    public static void openGLPeriod() {
        insert new GL_Period_Master__c(
            Name = 'Test Open GL',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-60),
            PeriodEndDate__c = Date.today().addDays(60)
        );
    }

    // Total is 25,000 inclusive of Admin VAT.
    public static void createInvoices(Id unitId, Id dpTermId, Boolean adminPaid) {
        createInvoices(unitId, dpTermId, new List<Decimal>{ 5000, 10025, adminPaid ? 9975 : 0 });
    }

    private static void createInvoices(Id unitId, Id dpTermId, List<Decimal> paidAmounts) {
        List<Invoice__c> invoices = new List<Invoice__c>{
            buildInvoice(unitId, 'DP', 'Payment plan Invoices', dpTermId),
            buildInvoice(unitId, 'Registration Fees', 'Oqood Invoice', null),
            buildInvoice(unitId, 'Administration Fees', 'Admin fee Invoice', null)
        };
        insert invoices;

        List<Decimal> dueAmounts = new List<Decimal>{ 5000, 10025, 9500 };
        List<Invoice_Item__c> items = new List<Invoice_Item__c>();
        for (Integer i = 0; i < invoices.size(); i++) {
            Boolean isAdmin = i == 2;
            items.add(new Invoice_Item__c(
                Invoice__c = invoices[i].Id,
                Due_Amount_Number__c = dueAmounts[i],
                Immediate_Registration_fees__c = 0,
                VAT__c = isAdmin ? 5 : 0,
                Paid_Amount__c = paidAmounts[i],
                Adjust_Amount__c = 0
            ));
        }
        insert items;
    }

    public static Receipt__c buildReceipt(Id unitId, Decimal amount, Date valueDate, Boolean reversed) {
        return new Receipt__c(
            Customer_Unit__c = unitId,
            Receipt_Category__c = 'DP',
            Receipt_Amount_Number__c = amount,
            Receipt_Date__c = valueDate,
            Mode_of_Payment__c = 'Credit Card',
            Oracle_Receipt_Status__c = 'CLEARED',
            Approval_Status__c = 'New',
            Currency__c = 'AED',
            Exchange_Rate__c = 1,
            Is_Receipt_Reversed__c = reversed
        );
    }

    public static void addLegacyInvoiceTransaction(Id unitId, Date valueDate) {
        Id itemId = [SELECT Id FROM Invoice_Item__c
                     WHERE Invoice__r.Customer_Unit__c = :unitId
                     ORDER BY Id LIMIT 1].Id;
        Integer threshold = Integer.valueOf(AppSetting__mdt.getInstance('PaidDateAmountThreshold').TextValue__c);
        Receipt__c receipt = buildReceipt(unitId, threshold + 1, valueDate, false);
        receipt.Oracle_Receipt_Status__c = 'REMITTED';
        receipt.BTs_Receipt__c = true;
        insert receipt;

        insert new Transaction__c(
            Invoice_Item__c = itemId,
            Receipt__c = receipt.Id,
            Amount_Number__c = threshold + 1,
            isUnapplied__c = false
        );
    }

    private static Credit_Memo__c buildCreditMemo(Id unitId, Decimal amount, Date valueDate, Boolean cancelled) {
        return new Credit_Memo__c(
            Customer_Unit__c = unitId,
            RecordTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByDeveloperName()
                .get('Applicable').getRecordTypeId(),
            Credit_Memo_Type__c = 'Discount',
            Credit_Amount_Number__c = amount,
            Credit_Memo_Date__c = valueDate,
            GL_Date__c = valueDate,
            Currency__c = 'AED',
            cancelled__c = cancelled
        );
    }

    @isTest
    static void invoicesAt95PercentReturnDateWhenCollectionsReachTarget() {
        Customer_Unit__c cu = getUnits()[0];
        cu.DP_Paid_Date_Commission__c = Date.today().addDays(-30);
        update as system cu;
        createInvoices(cu.Id, getPaymentTerm(cu.Id, MILESTONE_IMMEDIATE).Id,
            new List<Decimal>{ 4750, 9523.75, 9476.25 });
        Date crossingDate = Date.today().addDays(-4);
        Decimal minimumAmount = Decimal.valueOf(
            AppSetting__mdt.getInstance('PaidDateAmountThreshold').TextValue__c
        );
        Decimal crossingMemoAmount = minimumAmount + 1;
        Receipt__c remitted = buildReceipt(cu.Id, 90000, crossingDate.addDays(-4), false);
        remitted.Oracle_Receipt_Status__c = 'REMITTED';
        remitted.BTs_Receipt__c = true;
        Receipt__c unrealized = buildReceipt(cu.Id, 90000, crossingDate.addDays(-4), false);
        unrealized.Is_Receipt_Not_Realized__c = true;
        insert new List<Receipt__c>{
            buildReceipt(cu.Id, 1000, crossingDate.addDays(1), false),
            buildReceipt(cu.Id, 5000, crossingDate.addDays(-3), false),
            buildReceipt(cu.Id, 13750 - crossingMemoAmount, crossingDate.addDays(-2), false),
            buildReceipt(cu.Id, 90000, crossingDate.addDays(-4), true),
            buildReceipt(cu.Id, minimumAmount, crossingDate.addDays(-1), false),
            remitted,
            unrealized
        };
        Credit_Memo__c adjustable = buildCreditMemo(cu.Id, 90000, crossingDate.addDays(-4), false);
        adjustable.RecordTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByDeveloperName()
            .get('Adjustable').getRecordTypeId();
        insert new List<Credit_Memo__c>{
            buildCreditMemo(cu.Id, crossingMemoAmount, crossingDate, false),
            buildCreditMemo(cu.Id, 5000, crossingDate.addDays(-1), false),
            buildCreditMemo(cu.Id, minimumAmount, crossingDate.addDays(-1), false),
            buildCreditMemo(cu.Id, 90000, crossingDate.addDays(-4), true),
            adjustable
        };

        Test.startTest();
        Map<Id, Date> result = CommissionDateHelper.getDownPaymentCommissionDates(new Set<Id>{ cu.Id });
        Test.stopTest();

        System.assertEquals(crossingDate, result.get(cu.Id),
            'The credit memo that brings cleared receipts and eligible credits to 23,750 sets the date');
    }

    @isTest
    static void findsCommissionDateFromCallerSuppliedEntries() {
        Date firstDate = Date.newInstance(2026, 1, 1);
        Date secondDate = firstDate.addDays(1);
        List<CommissionDateHelper.PaymentEntry> sortedPayments = new List<CommissionDateHelper.PaymentEntry>{
            new CommissionDateHelper.PaymentEntry(firstDate, 10000),
            new CommissionDateHelper.PaymentEntry(secondDate, 16000)
        };

        System.assertEquals(secondDate, CommissionDateHelper.findDownPaymentCommissionDate(25000, sortedPayments));
        System.assertEquals(null, CommissionDateHelper.findDownPaymentCommissionDate(30000, sortedPayments));
    }

    @isTest
    static void emptyInput_returnsEmptyMap() {
        System.assertEquals(0, CommissionDateHelper.getDPPaidDates(null).size());
        System.assertEquals(0, CommissionDateHelper.getDPPaidDates(new Set<Id>()).size());
        System.assertEquals(0, CommissionDateHelper.getDownPaymentCommissionDates(null).size());
        System.assertEquals(0, CommissionDateHelper.getDownPaymentCommissionDates(new Set<Id>()).size());
    }

    @isTest
    static void existingDownPaymentDateStillAllowsLegacyDate() {
        Customer_Unit__c cu = getUnits()[0];
        cu.Down_Payment_Commission_Date__c = Date.today();
        update as system cu;
        createInvoices(cu.Id, getPaymentTerm(cu.Id, MILESTONE_IMMEDIATE).Id, true);
        Date transactionDate = Date.today().addDays(-2);
        addLegacyInvoiceTransaction(cu.Id, transactionDate.addDays(-1));
        addLegacyInvoiceTransaction(cu.Id, transactionDate);
        insert buildReceipt(cu.Id, 25000, transactionDate, false);

        Test.startTest();
        Set<Id> unitIds = new Set<Id>{ cu.Id };
        Map<Id, Date> legacyDates = CommissionDateHelper.getDPPaidDates(unitIds);
        Map<Id, Date> downPaymentDates = CommissionDateHelper.getDownPaymentCommissionDates(unitIds);
        Test.stopTest();

        System.assertEquals(transactionDate, legacyDates.get(cu.Id), 'Use the latest qualifying transaction date');
        System.assert(downPaymentDates.isEmpty(), 'The existing down payment date should be skipped');
    }

    @isTest
    static void submissionBeforeCutoffRequiresFullDue() {
        assertCollectionDate(RATE_CUTOFF.addDays(-1), Date.today().addDays(-2));
    }

    @isTest
    static void submissionOnCutoffUsesConfiguredRates() {
        assertCollectionDate(RATE_CUTOFF, Date.today().addDays(-3));
    }

    @isTest
    static void submissionAfterCutoffUsesConfiguredRates() {
        assertCollectionDate(RATE_CUTOFF.addDays(1), Date.today().addDays(-3));
    }

    @isTest
    static void blankDealSubmissionDateReturnsNoDate() {
        assertCollectionDate(null, null);
    }

    private static void assertCollectionDate(Date dealSubmissionDate, Date expectedDate) {
        Customer_Unit__c unit = getUnits()[0];
        update new Sales_Booking__c(Id = unit.Sales_Booking__c, Deal_Submission_Date__c = dealSubmissionDate);
        createInvoices(unit.Id, null, true);
        insert new List<Receipt__c>{
            buildReceipt(unit.Id, 24000, Date.today().addDays(-3), false),
            buildReceipt(unit.Id, 1000, Date.today().addDays(-2), false)
        };

        Test.startTest();
        Map<Id, Date> dates = CommissionDateHelper.getDownPaymentCommissionDates(new Set<Id>{ unit.Id });
        Test.stopTest();

        System.assertEquals(expectedDate, dates.get(unit.Id),
            'Collection date for deal submission date ' + dealSubmissionDate);
    }

    @isTest
    static void collectionsDetermineDateEvenWhenInvoicePaidAmountIsBelowTarget() {
        List<Customer_Unit__c> units = getUnits();
        Id fundedUnitId = units[0].Id;
        Id insufficientUnitId = units[1].Id;
        createInvoices(fundedUnitId, getPaymentTerm(fundedUnitId, MILESTONE_IMMEDIATE).Id,
            new List<Decimal>{ 5000, 10025, 9476.24 });
        createInvoices(insufficientUnitId, getPaymentTerm(insufficientUnitId, MILESTONE_IMMEDIATE).Id,
            new List<Decimal>{ 4750, 9523.75, 9476.25 });
        Date crossingDate = Date.today().addDays(-2);
        insert new List<Receipt__c>{
            buildReceipt(fundedUnitId, 23750, crossingDate, false),
            buildReceipt(insufficientUnitId, 23749.99, Date.today().addDays(-1), false)
        };

        Test.startTest();
        Map<Id, Date> result = CommissionDateHelper.getDownPaymentCommissionDates(
            new Set<Id>{ fundedUnitId, insufficientUnitId });
        Test.stopTest();

        System.assertEquals(crossingDate, result.get(fundedUnitId),
            'Collections at the required total qualify even when the invoice paid amount is below 95%');
        System.assert(!result.containsKey(insufficientUnitId), 'Collections below 23,750 must skip the unit');
    }
}
