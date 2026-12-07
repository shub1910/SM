/**
 * @description Test class for InvoiceTailendApplication
 * @author      Added by Akshay
 */
@isTest
private class InvoiceTailendApplicationTest {

    // ──────────────────────────────────────────────────────────────────────────
    // @testSetup: shared data needed by all tests
    // Creates an open GL Period (required by Invoice/Receipt/CM triggers)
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
    // Shared test data factory
    // ──────────────────────────────────────────────────────────────────────────
    private static Account createAccount() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        return acc;
    }

    private static Customer_Unit__c createCustomerUnit(Account acc) {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        Customer_Unit__c cu = new Customer_Unit__c(
            Account__c       = acc.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;
        return cu;
    }

    private static Transaction_Type__c createTransactionType(String oracleName) {
        Transaction_Type__c tt = new Transaction_Type__c(
            Oracle_Transaction_Type_Name__c = oracleName
        );
        insert tt;
        return tt;
    }

    // Creates a Selected_Payment_Plan + Payment_Line_Item for the given Customer Unit
    private static Payment_Line_Item__c createPaymentLineItem(Customer_Unit__c cu) {
        Payment_Plan__c plan = new Payment_Plan__c(Name = 'Test Plan');
        insert plan;
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c WHERE Id = :cu.Sales_Booking__c LIMIT 1];
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Payment_Plan__c  = plan.Id,
            Is_Active__c     = true,
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id
        );
        insert spp;
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Due_Amount_Number__c     = 10000,
            Paid_Amount__c           = 0,
            Payment_Date__c          = Date.today()
        );
        insert pli;
        return pli;
    }

    private static Invoice__c createInvoice(Customer_Unit__c cu, Transaction_Type__c tt, Payment_Line_Item__c pli, String description, Date dueDate) {
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c        = cu.Id,
            Transaction_Type__c     = tt.Id,
            Invoice_Description__c  = description,
            Invoice_Due_Date__c     = dueDate,
            Invoice_Category__c     = 'Actual',
            GL_Date__c              = Date.today(),
            Payment_Term__c         = pli.Id,
            Reversal_Invoice__c     = false
        );
        insert inv;
        return inv;
    }

    private static Invoice_Item__c createInvoiceItem(Invoice__c inv, Decimal dueAmt) {
        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c          = inv.Id,
            Due_Amount_Number__c = dueAmt,
            Paid_Amount__c      = 0
        );
        insert item;
        return item;
    }

    private static Receipt__c createReceipt(Customer_Unit__c cu, Decimal unapplied) {
        Receipt__c rec = new Receipt__c(
            Customer_Unit__c         = cu.Id,
            Receipt_Amount_Number__c = unapplied, // writable — Unapplied_Amount__c is a formula
            Applied_Amount_Number__c = 0,
            Receipt_Date__c          = Date.today(),
            GL_Date__c               = Date.today()
        );
        insert rec;
        return rec;
    }

    private static Credit_Memo__c createCreditMemo(Customer_Unit__c cu, Decimal unapplied) {
        Credit_Memo__c cm = new Credit_Memo__c(
            Customer_Unit__c         = cu.Id,
            Credit_Amount_Number__c  = unapplied, // writable — Unapplied_Amount__c is a formula
            Applied_Amount_Number__c = 0,
            Credit_Memo_Date__c      = Date.today(),
            Cancelled__c             = false,
            GL_Date__c               = Date.today(),
            Currency__c              = 'AED',
            Exchange_Rate__c         = 1
        );
        insert cm;
        return cm;
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 1: applyPayments — Receipt fully covers a single invoice
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyPayments_ReceiptFullyCoversSingleInvoice() {
        Account acc          = createAccount();
        Customer_Unit__c cu  = createCustomerUnit(acc);
        Transaction_Type__c tt = createTransactionType('Payment plan Invoices');
        Payment_Line_Item__c pli = createPaymentLineItem(cu);

        Invoice__c inv       = createInvoice(cu, tt, pli, 'Installment 1', Date.today().addDays(30));
        Invoice_Item__c item = createInvoiceItem(inv, 5000);
        Receipt__c rec       = createReceipt(cu, 5000);

        List<Invoice__c>    invoices = [SELECT Id, Name FROM Invoice__c WHERE Id = :inv.Id];
        List<Receipt__c>    receipts = [SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c FROM Receipt__c WHERE Id = :rec.Id];
        List<Credit_Memo__c> cms    = new List<Credit_Memo__c>();

        Test.startTest();
        InvoiceTailendApplication.applyPayments(invoices, receipts, cms);
        Test.stopTest();

        // Verify transaction was created
        List<Transaction__c> txns = [SELECT Id, Amount_Number__c FROM Transaction__c WHERE Receipt__c = :rec.Id];
        System.assertEquals(1, txns.size(), 'Exactly 1 Transaction should be created');
        System.assertEquals(5000, txns[0].Amount_Number__c, 'Transaction amount should be 5000');

        // Verify receipt applied amount updated
        Receipt__c updatedRec = [SELECT Applied_Amount_Number__c FROM Receipt__c WHERE Id = :rec.Id];
        System.assertEquals(5000, updatedRec.Applied_Amount_Number__c, 'Receipt Applied Amount should be 5000');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 2: applyPayments — Credit Memo covers a single invoice
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyPayments_CreditMemoCoversInvoice() {
        Account acc          = createAccount();
        Customer_Unit__c cu  = createCustomerUnit(acc);
        Transaction_Type__c tt = createTransactionType('Payment plan Invoices');
        Payment_Line_Item__c pli = createPaymentLineItem(cu);

        Invoice__c inv       = createInvoice(cu, tt, pli, 'Installment 2', Date.today().addDays(30));
        Invoice_Item__c item = createInvoiceItem(inv, 3000);
        Credit_Memo__c cm    = createCreditMemo(cu, 3000);

        List<Invoice__c>    invoices = [SELECT Id, Name FROM Invoice__c WHERE Id = :inv.Id];
        List<Receipt__c>    receipts = new List<Receipt__c>();
        List<Credit_Memo__c> cms     = [SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Credit_Memo_Date__c, Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id = :cm.Id];

        Test.startTest();
        InvoiceTailendApplication.applyPayments(invoices, receipts, cms);
        Test.stopTest();

        List<Transaction__c> txns = [SELECT Id, Amount_Number__c FROM Transaction__c WHERE Credit_Memo__c = :cm.Id];
        System.assertEquals(1, txns.size(), 'Exactly 1 Transaction should be created');
        System.assertEquals(3000, txns[0].Amount_Number__c, 'Transaction amount should be 3000');

        Credit_Memo__c updatedCm = [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(3000, updatedCm.Applied_Amount_Number__c, 'CM Applied Amount should be 3000');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 3: applyPayments — Receipt partially covers invoice (partial payment)
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyPayments_PartialPayment() {
        Account acc          = createAccount();
        Customer_Unit__c cu  = createCustomerUnit(acc);
        Transaction_Type__c tt = createTransactionType('Payment plan Invoices');
        Payment_Line_Item__c pli = createPaymentLineItem(cu);

        Invoice__c inv       = createInvoice(cu, tt, pli, 'Installment 3', Date.today().addDays(30));
        Invoice_Item__c item = createInvoiceItem(inv, 10000);
        Receipt__c rec       = createReceipt(cu, 4000); // Only 4000 available

        List<Invoice__c>    invoices = [SELECT Id, Name FROM Invoice__c WHERE Id = :inv.Id];
        List<Receipt__c>    receipts = [SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c FROM Receipt__c WHERE Id = :rec.Id];
        List<Credit_Memo__c> cms    = new List<Credit_Memo__c>();

        Test.startTest();
        InvoiceTailendApplication.applyPayments(invoices, receipts, cms);
        Test.stopTest();

        List<Transaction__c> txns = [SELECT Id, Amount_Number__c FROM Transaction__c WHERE Receipt__c = :rec.Id];
        System.assertEquals(1, txns.size(), '1 Transaction created for partial payment');
        System.assertEquals(4000, txns[0].Amount_Number__c, 'Applied amount should be 4000 (partial)');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 4: applyPayments — Invoice priority: Oqood → Admin → DP → Other
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyPayments_InvoicePriorityOrder() {
        Account acc          = createAccount();
        Customer_Unit__c cu  = createCustomerUnit(acc);

        Transaction_Type__c adminTT = createTransactionType('Admin fee Invoice');
        Transaction_Type__c oqoodTT = createTransactionType('Oqood Invoice');
        Transaction_Type__c otherTT = createTransactionType('Payment plan Invoices');

        // BULKIFY: Instead of calling createPaymentLineItem() 3 times (which runs 9 DMLs), create 1 plan and 3 items.
        Payment_Plan__c plan = new Payment_Plan__c(Name = 'Test Plan Bulk');
        insert plan;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Payment_Plan__c  = plan.Id,
            Is_Active__c     = true,
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = cu.Sales_Booking__c
        );
        insert spp;
        
        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>();
        for (Integer i = 0; i < 3; i++) {
            plis.add(new Payment_Line_Item__c(
                Selected_Payment_Plan__c = spp.Id,
                Due_Amount_Number__c     = 10000,
                Paid_Amount__c           = 0,
                Payment_Date__c          = Date.today()
            ));
        }
        insert plis;

        List<Invoice__c> invsToInsert = new List<Invoice__c>{
            new Invoice__c(Customer_Unit__c = cu.Id, Transaction_Type__c = adminTT.Id, Invoice_Description__c = 'Admin Fee', Invoice_Due_Date__c = Date.today().addDays(10), Invoice_Category__c = 'Actual', GL_Date__c = Date.today(), Payment_Term__c = plis[0].Id, Reversal_Invoice__c = false),
            new Invoice__c(Customer_Unit__c = cu.Id, Transaction_Type__c = oqoodTT.Id, Invoice_Description__c = 'Oqood Fee', Invoice_Due_Date__c = Date.today().addDays(20), Invoice_Category__c = 'Actual', GL_Date__c = Date.today(), Payment_Term__c = plis[1].Id, Reversal_Invoice__c = false),
            new Invoice__c(Customer_Unit__c = cu.Id, Transaction_Type__c = otherTT.Id, Invoice_Description__c = 'Installment', Invoice_Due_Date__c = Date.today().addDays(30), Invoice_Category__c = 'Actual', GL_Date__c = Date.today(), Payment_Term__c = plis[2].Id, Reversal_Invoice__c = false)
        };
        insert invsToInsert;

        List<Invoice_Item__c> itemsToInsert = new List<Invoice_Item__c>{
            new Invoice_Item__c(Invoice__c = invsToInsert[0].Id, Due_Amount_Number__c = 2000, Paid_Amount__c = 0),
            new Invoice_Item__c(Invoice__c = invsToInsert[1].Id, Due_Amount_Number__c = 2000, Paid_Amount__c = 0),
            new Invoice_Item__c(Invoice__c = invsToInsert[2].Id, Due_Amount_Number__c = 2000, Paid_Amount__c = 0)
        };
        insert itemsToInsert;

        // Receipt enough to cover just Oqood and Admin (4000)
        Receipt__c rec = createReceipt(cu, 4000);

        List<Invoice__c> invoices = [SELECT Id, Name FROM Invoice__c WHERE Id IN :invsToInsert];
        List<Receipt__c> receipts = [SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c FROM Receipt__c WHERE Id = :rec.Id];
        List<Credit_Memo__c> cms = new List<Credit_Memo__c>();

        Test.startTest();
        InvoiceTailendApplication.applyPayments(invoices, receipts, cms);
        Test.stopTest();

        List<Transaction__c> txns = [SELECT Id, Amount_Number__c, Invoice_Item__c FROM Transaction__c WHERE Receipt__c = :rec.Id];
        // Should cover Oqood (first) + Admin (second) = 2 transactions
        System.assertEquals(2, txns.size(), 'Should create 2 transactions (Oqood + Admin, not Other)');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 5: applyPayments — Empty inputs, no DML errors
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyPayments_EmptyInputsNoErrors() {
        Test.startTest();
        try {
            InvoiceTailendApplication.applyPayments(
                new List<Invoice__c>(),
                new List<Receipt__c>(),
                new List<Credit_Memo__c>()
            );
            System.assert(true, 'No exception should be thrown for empty inputs');
        } catch (Exception e) {
            System.assert(false, 'Exception should NOT be thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 6: applyAmountOnInvoice — UnappliedAmount > BalanceToPay
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyAmountOnInvoice_UnappliedGreaterThanBalance() {
        Account acc         = createAccount();
        Customer_Unit__c cu = createCustomerUnit(acc);
        Transaction_Type__c tt = createTransactionType('Payment plan Invoices');
        Payment_Line_Item__c pli = createPaymentLineItem(cu);
        Invoice__c inv = createInvoice(cu, tt, pli, 'Test Invoice', Date.today().addDays(30));

        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c           = inv.Id,
            Due_Amount_Number__c = 3000,
            Paid_Amount__c       = 0
        );
        insert item;

        Map<Id, Decimal> balanceMap = new Map<Id, Decimal>{ item.Id => 3000 };
        Map<Id, Invoice_Item__c> updateMap = new Map<Id, Invoice_Item__c>();

        InvoiceTailendApplication.ReversePaymentWrapper pw =
            new InvoiceTailendApplication.ReversePaymentWrapper(item, Date.today());

        Test.startTest();
        InvoiceTailendApplication.Wrapper result =
            InvoiceTailendApplication.applyAmountOnInvoice(5000, balanceMap, item, pw, updateMap);
        Test.stopTest();

        System.assertEquals(2000, result.UnappliedAmount, 'Remaining unapplied should be 5000 - 3000 = 2000');
        System.assertEquals(3000, result.appliedAmount, 'Applied amount should be the balance 3000');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 7: applyAmountOnInvoice — UnappliedAmount <= BalanceToPay
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testApplyAmountOnInvoice_UnappliedLessThanOrEqualBalance() {
        Account acc         = createAccount();
        Customer_Unit__c cu = createCustomerUnit(acc);
        Transaction_Type__c tt = createTransactionType('Payment plan Invoices');
        Payment_Line_Item__c pli = createPaymentLineItem(cu);
        Invoice__c inv = createInvoice(cu, tt, pli, 'Test Invoice 2', Date.today().addDays(30));

        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c           = inv.Id,
            Due_Amount_Number__c = 5000,
            Paid_Amount__c       = 0
        );
        insert item;

        Map<Id, Decimal> balanceMap = new Map<Id, Decimal>{ item.Id => 5000 };
        Map<Id, Invoice_Item__c> updateMap = new Map<Id, Invoice_Item__c>();

        InvoiceTailendApplication.ReversePaymentWrapper pw =
            new InvoiceTailendApplication.ReversePaymentWrapper(item, Date.today());

        Test.startTest();
        InvoiceTailendApplication.Wrapper result =
            InvoiceTailendApplication.applyAmountOnInvoice(2000, balanceMap, item, pw, updateMap);
        Test.stopTest();

        System.assertEquals(0, result.UnappliedAmount, 'All 2000 should be consumed, no remainder');
        System.assertEquals(2000, result.appliedAmount, 'Applied amount should be 2000');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 8: getObjectTypeById — Credit Memo returns true, Receipt returns false
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGetObjectTypeById() {
        Account acc         = createAccount();
        Customer_Unit__c cu = createCustomerUnit(acc);
        Credit_Memo__c cm   = createCreditMemo(cu, 1000);
        Receipt__c rec      = createReceipt(cu, 1000);

        Test.startTest();
        Boolean isCM  = InvoiceTailendApplication.getObjectTypeById(cm.Id);
        Boolean isRec = InvoiceTailendApplication.getObjectTypeById(rec.Id);
        Boolean isNull = InvoiceTailendApplication.getObjectTypeById(null);
        Test.stopTest();

        System.assertEquals(true,  isCM,   'Credit Memo Id should return true');
        System.assertEquals(false, isRec,  'Receipt Id should return false');
        System.assertEquals(false, isNull, 'Null should return false');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 9: ReversePaymentWrapper sort — oldest date first (ASCENDING)
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testReversePaymentWrapperSort_OldestFirst() {
        Account acc         = createAccount();
        Customer_Unit__c cu = createCustomerUnit(acc);

        Receipt__c rec1 = createReceipt(cu, 1000); // will use Date.today() - 10
        Receipt__c rec2 = createReceipt(cu, 2000); // will use Date.today()

        List<InvoiceTailendApplication.ReversePaymentWrapper> wrappers =
            new List<InvoiceTailendApplication.ReversePaymentWrapper>();

        wrappers.add(new InvoiceTailendApplication.ReversePaymentWrapper(rec2, Date.today()));
        wrappers.add(new InvoiceTailendApplication.ReversePaymentWrapper(rec1, Date.today().addDays(-10)));

        Test.startTest();
        wrappers.sort();
        Test.stopTest();

        // First wrapper should be the older one (rec1)
        Receipt__c firstSorted = (Receipt__c) wrappers[0].payment;
        System.assertEquals(rec1.Id, firstSorted.Id, 'Oldest receipt should come first after sort');
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Test 10: InvoiceWrapper sort — newest Invoice_Due_Date__c first (DESCENDING)
    // ──────────────────────────────────────────────────────────────────────────
    @isTest
    static void testInvoiceWrapperSort_NewestFirst() {
        Account acc          = createAccount();
        Customer_Unit__c cu  = createCustomerUnit(acc);
        Transaction_Type__c tt = createTransactionType('Payment plan Invoices');
        Payment_Line_Item__c pli1 = createPaymentLineItem(cu);
        Payment_Line_Item__c pli2 = createPaymentLineItem(cu);

        Invoice__c older = createInvoice(cu, tt, pli1, 'Old Invoice', Date.today().addDays(-30));
        Invoice__c newer = createInvoice(cu, tt, pli2, 'New Invoice', Date.today().addDays(30));

        List<InvoiceTailendApplication.InvoiceWrapper> wrappers =
            new List<InvoiceTailendApplication.InvoiceWrapper>();

        wrappers.add(new InvoiceTailendApplication.InvoiceWrapper(older, older.Invoice_Due_Date__c));
        wrappers.add(new InvoiceTailendApplication.InvoiceWrapper(newer, newer.Invoice_Due_Date__c));

        Test.startTest();
        wrappers.sort();
        Test.stopTest();

        // First wrapper should be the newer one (DESCENDING)
        System.assertEquals(newer.Id, wrappers[0].invoice.Id, 'Newest invoice should come first after sort');
    }
}