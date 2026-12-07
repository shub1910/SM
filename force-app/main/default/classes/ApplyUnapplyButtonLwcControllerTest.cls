@isTest
public class ApplyUnapplyButtonLwcControllerTest {
    public class Filter{
        @AuraEnabled public String customerName{get;set;}
        @AuraEnabled public String billingNumber{get;set;}
        @AuraEnabled public Date billingFrom{get;set;}
        @AuraEnabled public Date billingTo{get;set;}
        @AuraEnabled public Date dueDateFrom{get;set;}
        @AuraEnabled public Date dueDateTo{get;set;}
        @AuraEnabled public Decimal billingAmountFrom{get;set;}
        @AuraEnabled public Decimal billingAmountTo{get;set;}
        @AuraEnabled public String invoiceRef;
    }
    @TestSetup
    static void makeData(){
        
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Is_Active__c = false);
        insert spp;
        
        Payment_Line_Item__c pt = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id, Invoice_Generated__c = false);
        insert pt;
        
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'USD'
            
        );
        insert project;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Project__c = project.Id
        );
        insert customerUnit;
        
        // Create Invoice
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Synched__c = true,
            Invoice_Due_Date__c = System.today(),
            Payment_Term__c = pt.Id
        );
        insert invoice;
        
        // Create Invoice Items
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 0,
            Item_Type__c = 'Regular'
        );
        insert invoiceItem;
        
        // Create Receipt
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Amount_Number__c = 200000,
            Receipt_Date__c = System.today(),
            GL_Date__c = System.today(),
            Applied_Amount_Number__c = 100
        );
        insert receipt;
        
        // Create Advance
        Advance__c advance = new Advance__c(
            Customer_Unit__c = customerUnit.Id,
            Advance_Date__c = System.today(),
            Allocated_Amount_Number__c = 0
        );
        insert advance;
        
        // Create Credit Memo
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Credit_Memo_Date__c = System.today(),
            GL_Date__c = System.today(),
            Credit_Amount_Number__c = 20000,
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;
        
        // Create Debit Memo
        Debit_Memo__c  debitMemo = new Debit_Memo__c (
            Customer_Unit__c = customerUnit.Id,
            Debit_Memo_Date__c = System.today(),
            GL_Date__c = System.today(),
            Debit_Amount_Number__c = 200000,
            Applied_Amount_Number__c  = 0,
            Debit_Memo_Type__c = 'Fund Transfer'
        );
        insert debitMemo;
        
    }
    
    private static List<Debit_Memo__c> createManualFilterDebitMemos(Id customerUnitId) {
        List<Debit_Memo__c> memos = new List<Debit_Memo__c>();
        for(String category : new List<String>{'Actual', 'Proforma'}) {
            for(String memoType : new List<String>{'Handover Fee', 'Fund Transfer', 'Customer Refund'}) {
                memos.add(new Debit_Memo__c(
                    Customer_Unit__c = customerUnitId,
                    Debit_Memo_Category__c = category,
                    Debit_Memo_Type__c = memoType,
                    Debit_Memo_Date__c = Date.today(),
                    Debit_Amount_Number__c = 1000,
                    Applied_Amount_Number__c = 200,
                    Is_Migrated__c = true
                ));
            }
        }
        insert memos;
        return memos;
    }

    private static User createManualFilterUser(Boolean isSystemAdmin) {
        Profile profileRecord;
        if(isSystemAdmin) {
            profileRecord = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        }else{
            profileRecord = [
                SELECT Id FROM Profile
                WHERE Name != 'System Administrator' AND UserLicense.Name = 'Salesforce'
                ORDER BY Name LIMIT 1
            ];
        }
        String uniqueName = 'dmfilter.' + UserInfo.getOrganizationId() + '.'
            + EncodingUtil.convertToHex(Crypto.generateAesKey(128)) + '@example.invalid';
        User testUser = new User(
            Alias = 'dmfilter',
            Email = uniqueName,
            Username = uniqueName,
            LastName = 'DM Filter Test',
            ProfileId = profileRecord.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert testUser;
        }
        return testUser;
    }

    private static void assertManualDebitMemoVisibility(Boolean isUnapplyCase, Boolean isSystemAdmin) {
        Receipt__c receipt = [SELECT Id, Customer_Unit__c FROM Receipt__c LIMIT 1];
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];
        List<Debit_Memo__c> memos = createManualFilterDebitMemos(receipt.Customer_Unit__c);
        Set<Id> linkedMemoIds = new Set<Id>();
        Map<Id, Decimal> appliedAmounts = new Map<Id, Decimal>();
        for(Debit_Memo__c memo : memos) {
            linkedMemoIds.add(memo.Id);
            appliedAmounts.put(memo.Id, 200);
        }

        User testUser = createManualFilterUser(isSystemAdmin);
        System.runAs(testUser) {
            Test.startTest();
            for(Id sourceId : new List<Id>{receipt.Id, creditMemo.Id}) {
                List<ApplyUnapplyButtonLwcController.DebitMemoWrapper> rows =
                    ApplyUnapplyButtonLwcController.getDebitMemos(
                        sourceId, false, isUnapplyCase, receipt.Customer_Unit__c,
                        new ApplyUnapplyButtonLwcController.Filter(), '',
                        linkedMemoIds, appliedAmounts
                    );
                Set<Id> visibleIds = new Set<Id>();
                for(ApplyUnapplyButtonLwcController.DebitMemoWrapper row : rows) {
                    visibleIds.add(row.debitMemoId);
                    if(isUnapplyCase) {
                        System.assertEquals(Decimal.valueOf('200'), row.adjustAmount);
                    }
                }

                for(Debit_Memo__c memo : memos) {
                    Boolean expectedVisible = isUnapplyCase
                        ? (isSystemAdmin || memo.Debit_Memo_Type__c == 'Handover Fee')
                        : memo.Debit_Memo_Category__c == 'Actual';
                    System.assertEquals(
                        expectedVisible, visibleIds.contains(memo.Id),
                        'DM visibility: unapply=' + isUnapplyCase + ', admin=' + isSystemAdmin
                            + ', source=' + sourceId + ', ' + memo.Debit_Memo_Category__c
                            + ' / ' + memo.Debit_Memo_Type__c
                    );
                }
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testManualApplyExcludesProformaDebitMemos() {
        assertManualDebitMemoVisibility(false, false);
    }

    @isTest
    static void testAdminApplyStillExcludesProformaDebitMemos() {
        assertManualDebitMemoVisibility(false, true);
    }

    @isTest
    static void testManualUnapplyExcludesTransferAndRefundDebitMemos() {
        assertManualDebitMemoVisibility(true, false);
    }

    @isTest
    static void testAdminUnapplyIncludesTransferAndRefundDebitMemos() {
        assertManualDebitMemoVisibility(true, true);
    }

    @isTest
    static void testInvoiceBillingDatesAndAccumulatedApplications() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c item = [SELECT Id, Invoice__c FROM Invoice_Item__c LIMIT 1];
        update new Invoice__c(Id = item.Invoice__c, Validated__c = true);

        ApplyUnapplyButtonLwcController.TransactionWrapper application =
            new ApplyUnapplyButtonLwcController.TransactionWrapper();
        application.invoiceItemId = item.Id;
        application.amountApplied = 100;
        application.dueDate = Date.today();
        application.glDate = Date.today();
        ApplyUnapplyButtonLwcController.createTransactionRecord(
            new List<ApplyUnapplyButtonLwcController.TransactionWrapper>{application}, receipt.Id, false
        );
        application.amountApplied = 150;
        ApplyUnapplyButtonLwcController.createTransactionRecord(
            new List<ApplyUnapplyButtonLwcController.TransactionWrapper>{application}, receipt.Id, false
        );

        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        filter.billingFrom = Date.today().addDays(-1);
        filter.billingTo = Date.today().addDays(1);

        Test.startTest();
        ApplyUnapplyButtonLwcController.DataToReturn applyData =
            ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, false, false, filter, '');
        ApplyUnapplyButtonLwcController.DataToReturn unapplyData =
            ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, false, true, filter, '');
        filter.billingFrom = Date.today().addDays(2);
        filter.billingTo = Date.today().addDays(3);
        ApplyUnapplyButtonLwcController.DataToReturn outsideDates =
            ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, false, false, filter, '');
        Test.stopTest();

        System.assertEquals(1, applyData.invoiceItemWrapper.size(), 'Matching invoice must be available to Apply.');
        System.assertEquals(item.Id, applyData.invoiceItemWrapper[0].invItemId);
        System.assertEquals(1, unapplyData.invoiceItemWrapper.size(), 'Applied invoice must be available to Unapply.');
        System.assertEquals(item.Id, unapplyData.invoiceItemWrapper[0].invItemId);
        System.assertEquals(Decimal.valueOf('250'), unapplyData.invoiceItemWrapper[0].adjustAmount,
            'Unapply must sum both applications for the same item.');
        System.assertEquals(0, outsideDates.invoiceItemWrapper.size(), 'Invoices outside the date range must be excluded.');
    }

    @isTest
    static void testCreditMemoDebitMemoApplicationAndReversal() {
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];
        Debit_Memo__c debitMemo = [SELECT Id FROM Debit_Memo__c LIMIT 1];
        update new Debit_Memo__c(Id = debitMemo.Id, Debit_Memo_Type__c = 'Handover Fee');

        ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo application =
            new ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo();
        application.memoId = debitMemo.Id;
        application.amountApplied = 500;
        application.dueDate = Date.today();
        application.glDate = Date.today();
        application.appliedTransactionId = null;

        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo(
            new List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo>{application}, creditMemo.Id, false
        );
        Credit_Memo__c appliedCredit = [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id = :creditMemo.Id];
        Debit_Memo__c appliedDebit = [SELECT Applied_Amount_Number__c FROM Debit_Memo__c WHERE Id = :debitMemo.Id];
        ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo(
            new List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo>{application}, creditMemo.Id, true
        );
        Test.stopTest();

        System.assertEquals(Decimal.valueOf('500'), appliedCredit.Applied_Amount_Number__c);
        System.assertEquals(Decimal.valueOf('500'), appliedDebit.Applied_Amount_Number__c);
        System.assertEquals(Decimal.valueOf('0'),
            [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id = :creditMemo.Id].Applied_Amount_Number__c);
        System.assertEquals(Decimal.valueOf('0'),
            [SELECT Applied_Amount_Number__c FROM Debit_Memo__c WHERE Id = :debitMemo.Id].Applied_Amount_Number__c);

        List<Transaction__c> transactions = [
            SELECT Amount_Number__c, isUnapplied__c, Applied_Transaction__c
            FROM Transaction__c WHERE Credit_Memo__c = :creditMemo.Id AND Debit_Memo__c = :debitMemo.Id
        ];
        System.assertEquals(2, transactions.size(), 'Application and reversal must both be retained.');
        Decimal netAmount = 0;
        for(Transaction__c transactionRecord : transactions) {
            netAmount += transactionRecord.Amount_Number__c;
            System.assertEquals(true, transactionRecord.isUnapplied__c);
            if(transactionRecord.Amount_Number__c < 0) {
                System.assertNotEquals(null, transactionRecord.Applied_Transaction__c,
                    'Reversal must link back to the original application.');
            }
        }
        System.assertEquals(Decimal.valueOf('0'), netAmount);
    }

    private static void assertReceiptDebitMemoAllocation(
        List<String> memoTypes, List<Decimal> amounts, Boolean useExistingBalances
    ) {
        assertReceiptDebitMemoAllocation(memoTypes, amounts, useExistingBalances, false);
    }

    private static void assertReceiptDebitMemoAllocation(
        List<String> memoTypes, List<Decimal> amounts, Boolean useExistingBalances, Boolean unapplyAfterApplication
    ) {
        Receipt__c receipt = [SELECT Id, Customer_Unit__c FROM Receipt__c LIMIT 1];
        receipt.Applied_Amount_Number__c = useExistingBalances ? 100 : null;
        receipt.Fund_Transfer_Amount__c = useExistingBalances ? 50 : null;
        receipt.Refund_Amount__c = useExistingBalances ? 25 : null;
        update receipt;
        Decimal availableBefore = [
            SELECT Unapplied_Amount__c FROM Receipt__c WHERE Id = :receipt.Id
        ].Unapplied_Amount__c;

        List<Debit_Memo__c> memos = new List<Debit_Memo__c>();
        for(String memoType : memoTypes) {
            memos.add(new Debit_Memo__c(
                Customer_Unit__c = receipt.Customer_Unit__c,
                Debit_Memo_Category__c = 'Actual',
                Debit_Memo_Type__c = memoType,
                Debit_Memo_Date__c = Date.today(),
                Debit_Amount_Number__c = 1000,
                Applied_Amount_Number__c = 0,
                Is_Migrated__c = true
            ));
        }
        insert memos;

        Decimal expectedApplied = useExistingBalances ? 100 : 0;
        Decimal expectedTransfer = useExistingBalances ? 50 : 0;
        Decimal expectedRefund = useExistingBalances ? 25 : 0;
        Decimal totalAmount = 0;
        Map<Id, Decimal> expectedAmounts = new Map<Id, Decimal>();
        Map<Id, String> expectedTransactionTypes = new Map<Id, String>();
        List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo> applications =
            new List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo>();
        for(Integer i = 0; i < memos.size(); i++) {
            ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo application =
                new ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo();
            application.memoId = memos[i].Id;
            application.amountApplied = amounts[i];
            application.dueDate = Date.today();
            application.glDate = Date.today();
            applications.add(application);
            totalAmount += amounts[i];
            expectedAmounts.put(memos[i].Id, amounts[i]);
            if(memoTypes[i] == 'Fund Transfer') {
                expectedTransfer += amounts[i];
                expectedTransactionTypes.put(memos[i].Id, 'Fund Transfer');
            }else if(memoTypes[i] == 'Customer Refund') {
                expectedRefund += amounts[i];
                expectedTransactionTypes.put(memos[i].Id, 'Refund');
            }else{
                expectedApplied += amounts[i];
                expectedTransactionTypes.put(memos[i].Id, null);
            }
        }

        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo(applications, receipt.Id, false);

        receipt = [
            SELECT Applied_Amount_Number__c, Fund_Transfer_Amount__c, Refund_Amount__c, Unapplied_Amount__c
            FROM Receipt__c WHERE Id = :receipt.Id
        ];
        System.assertEquals(expectedApplied, receipt.Applied_Amount_Number__c, 'Only normal DMs increase Applied Amount.');
        System.assertEquals(expectedTransfer, receipt.Fund_Transfer_Amount__c, 'Only Fund Transfer DMs increase Fund Transfer Amount.');
        System.assertEquals(expectedRefund, receipt.Refund_Amount__c, 'Only Customer Refund DMs increase Refund Amount.');
        System.assertEquals(availableBefore - totalAmount, receipt.Unapplied_Amount__c);
        for(Debit_Memo__c memo : [
            SELECT Id, Applied_Amount_Number__c FROM Debit_Memo__c WHERE Id IN :expectedAmounts.keySet()
        ]) {
            System.assertEquals(expectedAmounts.get(memo.Id), memo.Applied_Amount_Number__c);
        }
        List<Transaction__c> transactions = [
            SELECT Debit_Memo__c, Amount_Number__c, Type__c
            FROM Transaction__c WHERE Receipt__c = :receipt.Id
        ];
        System.assertEquals(memos.size(), transactions.size(), 'Each selected DM must retain its own transaction.');
        for(Transaction__c transactionRecord : transactions) {
            System.assertEquals(expectedAmounts.get(transactionRecord.Debit_Memo__c), transactionRecord.Amount_Number__c);
            System.assertEquals(expectedTransactionTypes.get(transactionRecord.Debit_Memo__c), transactionRecord.Type__c);
        }

        if(unapplyAfterApplication) {
            ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo(applications, receipt.Id, true);
        }
        Test.stopTest();

        if(unapplyAfterApplication) {
            Receipt__c reversedReceipt = [
                SELECT Applied_Amount_Number__c, Fund_Transfer_Amount__c, Refund_Amount__c, Unapplied_Amount__c
                FROM Receipt__c WHERE Id = :receipt.Id
            ];
            System.assertEquals(useExistingBalances ? 100 : 0, reversedReceipt.Applied_Amount_Number__c,
                'Unapply must deduct only normal applications and preserve the existing balance.');
            System.assertEquals(useExistingBalances ? 50 : 0, reversedReceipt.Fund_Transfer_Amount__c,
                'Unapply must deduct only Fund Transfer applications.');
            System.assertEquals(useExistingBalances ? 25 : 0, reversedReceipt.Refund_Amount__c,
                'Unapply must deduct only Refund applications.');
            System.assertEquals(availableBefore, reversedReceipt.Unapplied_Amount__c,
                'Unapply must restore the available amount without double deduction.');
            for(Debit_Memo__c memo : [
                SELECT Applied_Amount_Number__c FROM Debit_Memo__c WHERE Id IN :expectedAmounts.keySet()
            ]) {
                System.assertEquals(Decimal.valueOf('0'), memo.Applied_Amount_Number__c);
            }
            Map<Id, Transaction__c> originalTransactions = new Map<Id, Transaction__c>(transactions);
            List<Transaction__c> reversals = [
                SELECT Amount_Number__c, Debit_Memo__c, Type__c, Applied_Transaction__c, isUnapplied__c
                FROM Transaction__c WHERE Receipt__c = :receipt.Id AND Amount_Number__c < 0
            ];
            System.assertEquals(memos.size(), reversals.size(), 'Each application must be reversed exactly once.');
            for(Transaction__c reversal : reversals) {
                System.assertEquals(-expectedAmounts.get(reversal.Debit_Memo__c), reversal.Amount_Number__c);
                System.assertEquals(expectedTransactionTypes.get(reversal.Debit_Memo__c), reversal.Type__c);
                System.assertEquals(true, reversal.isUnapplied__c);
                System.assert(originalTransactions.containsKey(reversal.Applied_Transaction__c),
                    'Reversal must reference the original application.');
            }
            for(Transaction__c original : [
                SELECT isUnapplied__c FROM Transaction__c WHERE Id IN :originalTransactions.keySet()
            ]) {
                System.assertEquals(true, original.isUnapplied__c);
            }
        }
    }

    @isTest
    static void testReceiptFundTransferAllocation() {
        assertReceiptDebitMemoAllocation(new List<String>{'Fund Transfer'}, new List<Decimal>{200}, false);
    }

    @isTest
    static void testReceiptCustomerRefundAllocation() {
        assertReceiptDebitMemoAllocation(new List<String>{'Customer Refund'}, new List<Decimal>{300}, false);
    }

    @isTest
    static void testReceiptNormalDebitMemoAllocation() {
        assertReceiptDebitMemoAllocation(new List<String>{'Handover Fee'}, new List<Decimal>{100}, false);
    }

    @isTest
    static void testReceiptBlankDebitMemoTypeAllocation() {
        assertReceiptDebitMemoAllocation(new List<String>{null}, new List<Decimal>{100}, false);
    }

    @isTest
    static void testReceiptMixedDebitMemoAllocationPreservesBalances() {
        assertReceiptDebitMemoAllocation(
            new List<String>{'Fund Transfer', 'Customer Refund', 'Handover Fee', 'Fund Transfer', 'Customer Refund'},
            new List<Decimal>{200, 300, 100, 50, 75}, true
        );
    }

    @isTest
    static void testReceiptFundTransferUnapplyDeductsTransferAmount() {
        assertReceiptDebitMemoAllocation(new List<String>{'Fund Transfer'}, new List<Decimal>{200}, true, true);
    }

    @isTest
    static void testReceiptRefundUnapplyDeductsRefundAmount() {
        assertReceiptDebitMemoAllocation(new List<String>{'Customer Refund'}, new List<Decimal>{300}, true, true);
    }

    @isTest
    static void testReceiptNormalUnapplyDeductsAppliedAmount() {
        assertReceiptDebitMemoAllocation(new List<String>{'Handover Fee'}, new List<Decimal>{100}, true, true);
    }

    @isTest
    static void testReceiptMixedUnapplyDeductsEachAmountOnce() {
        assertReceiptDebitMemoAllocation(
            new List<String>{'Fund Transfer', 'Customer Refund', 'Handover Fee', 'Fund Transfer', 'Customer Refund'},
            new List<Decimal>{200, 300, 100, 50, 75}, true, true
        );
    }

    @isTest
    static void testGetInvoiceItemsReceipt() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        ApplyUnapplyButtonLwcController.DataToReturn result = 
            ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, true, false, filter, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals('Receipt__c', result.objectApiName);
       // System.assertEquals(1, result.invoiceItemWrapper.size());
    }
    
    @isTest
    static void testGetInvoiceItemsAdvance() {
        Advance__c advance = [SELECT Id FROM Advance__c LIMIT 1];
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        ApplyUnapplyButtonLwcController.DataToReturn result = 
            ApplyUnapplyButtonLwcController.getInvoiceItems(advance.Id, true, false, filter, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals('Advance__c', result.objectApiName);
       // System.assertEquals(1, result.invoiceItemWrapper.size());
    }
    
    @isTest
    static void testGetInvoiceItemsCreditMemo() {
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        ApplyUnapplyButtonLwcController.DataToReturn result = 
            ApplyUnapplyButtonLwcController.getInvoiceItems(creditMemo.Id, true, false, filter, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals('Credit_Memo__c', result.objectApiName);
       // System.assertEquals(1, result.invoiceItemWrapper.size());
    }
    
    @isTest
    static void testGetInvoiceItemsWithFilters() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        
        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        filter.customerName = 'Test Account';
        filter.billingNumber = 'INV-001';
        // filter.billingFrom = System.today().addDays(-30);
        // filter.billingTo = System.today();
        // filter.dueDateFrom = System.today().addDays(-30);
        //  filter.dueDateTo = System.today();
        filter.billingAmountFrom = 500;
        filter.billingAmountTo = 2000;
        
        /*ApplyUnapplyButtonLwcController.Filter filterObj = new ApplyUnapplyButtonLwcController.Filter();
filterObj.customerName = filter.customerName;
filterObj.billingNumber = filter.billingNumber;
filterObj.billingFrom = filter.billingFrom;
filterObj.billingTo =filter.billingTo;
filterObj.dueDateFrom = filter.dueDateFrom;
filterObj.dueDateTo = filter.dueDateTo;
filterObj.billingAmountFrom = filter.billingAmountFrom;
filterObj.billingAmountTo = filter.billingAmountTo;*/
        Test.startTest();
        ApplyUnapplyButtonLwcController.DataToReturn result = 
            ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, false, false, filter, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
    
    @isTest
    static void testCreateTransactionRecordForReceipt() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c invoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        List<ApplyUnapplyButtonLwcController.TransactionWrapper> transWrappers = 
            new List<ApplyUnapplyButtonLwcController.TransactionWrapper>();
        
        ApplyUnapplyButtonLwcController.TransactionWrapper wrapper = 
            new ApplyUnapplyButtonLwcController.TransactionWrapper();
        wrapper.invoiceItemId = invoiceItem.Id;
        wrapper.amountApplied = 500;
        wrapper.dueDate = System.today();
        wrapper.glDate = System.today();
        transWrappers.add(wrapper);
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecord(transWrappers, receipt.Id, false);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Receipt__c = :receipt.Id];
        System.assertEquals(1, transactions.size());
        
        Receipt__c updatedReceipt = [SELECT Applied_Amount_Number__c FROM Receipt__c WHERE Id = :receipt.Id];
        //System.assertEquals(500, updatedReceipt.Applied_Amount_Number__c);
    }
    
    @isTest
    static void testCreateTransactionRecordForReceiptDM() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        //Invoice_Item__c invoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        Debit_Memo__c debitMemo = [SELECT Id FROM Debit_Memo__c LIMIT 1];
        
        List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo> transWrappers = new List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo>();
        
        ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo wrapper = new ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo();
        wrapper.memoId = debitMemo.Id;
        wrapper.amountApplied = 500;
        wrapper.dueDate = System.today();
        wrapper.glDate = System.today();
        transWrappers.add(wrapper);
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo(transWrappers, receipt.Id, false);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Receipt__c = :receipt.Id];
        System.assertEquals(1, transactions.size());
        
        Receipt__c updatedReceipt = [SELECT Applied_Amount_Number__c FROM Receipt__c WHERE Id = :receipt.Id];
        //System.assertEquals(500, updatedReceipt.Applied_Amount_Number__c);
    }
    
    @isTest
    static void testCreateTransactionRecordForAdvance() {
        Advance__c advance = [SELECT Id FROM Advance__c LIMIT 1];
        Invoice_Item__c invoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        List<ApplyUnapplyButtonLwcController.TransactionWrapper> transWrappers = 
            new List<ApplyUnapplyButtonLwcController.TransactionWrapper>();
        
        ApplyUnapplyButtonLwcController.TransactionWrapper wrapper = 
            new ApplyUnapplyButtonLwcController.TransactionWrapper();
        wrapper.invoiceItemId = invoiceItem.Id;
        wrapper.amountApplied = 500;
        wrapper.dueDate = System.today();
        wrapper.glDate = System.today();
        transWrappers.add(wrapper);
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecord(transWrappers, advance.Id, false);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Advance__c = :advance.Id];
        System.assertEquals(1, transactions.size());
        
        Advance__c updatedAdvance = [SELECT Allocated_Amount_Number__c FROM Advance__c WHERE Id = :advance.Id];
        System.assertEquals(500, updatedAdvance.Allocated_Amount_Number__c);
    }
    
    @isTest
    static void testCreateTransactionRecordForCreditMemo() {
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];
        Invoice_Item__c invoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        
        List<ApplyUnapplyButtonLwcController.TransactionWrapper> transWrappers = 
            new List<ApplyUnapplyButtonLwcController.TransactionWrapper>();
        
        ApplyUnapplyButtonLwcController.TransactionWrapper wrapper = 
            new ApplyUnapplyButtonLwcController.TransactionWrapper();
        wrapper.invoiceItemId = invoiceItem.Id;
        wrapper.amountApplied = 500;
        wrapper.dueDate = System.today();
        wrapper.glDate = System.today();
        transWrappers.add(wrapper);
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecord(transWrappers, creditMemo.Id, false);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Credit_Memo__c = :creditMemo.Id];
        System.assertEquals(1, transactions.size());
        
        Credit_Memo__c updatedCreditMemo = [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id = :creditMemo.Id];
        System.assertEquals(500, updatedCreditMemo.Applied_Amount_Number__c);
    }
    
    @isTest
    static void testUnapplyTransaction() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Invoice_Item__c invoiceItem = [SELECT Id, Invoice__r.Customer_Unit__r.Account__r.Name, Invoice__r.Customer_Unit__r.Name, Invoice__r.Name, Item_Type__c, Paid_Amount__c,
                                       Invoice__r.Invoice_Due_Date__C, Description__c, BalanceToPay__c, Name FROM Invoice_Item__c LIMIT 1];
        
        // First create a transaction
        Transaction__c trans = new Transaction__c(
            Receipt__c = receipt.Id,
            Invoice_Item__c = invoiceItem.Id,
            Amount_Number__c = 5,
            Trnasaction_Date__c = System.today(),
            GL_Date__c = System.today()
        );
        insert trans;
        
        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        ApplyUnapplyButtonLwcController.DataToReturn result = ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, true, true, filter, null);
        
        List<ApplyUnapplyButtonLwcController.TransactionWrapper> transWrappers = new List<ApplyUnapplyButtonLwcController.TransactionWrapper>();
        
        ApplyUnapplyButtonLwcController.TransactionWrapper wrapper = new ApplyUnapplyButtonLwcController.TransactionWrapper();
        wrapper.invoiceItemId = invoiceItem.Id;
        wrapper.amountApplied = 5;
        wrapper.dueDate = System.today();
        wrapper.glDate = System.today();
        transWrappers.add(wrapper);
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecord(transWrappers, receipt.Id, true);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id, isUnapplied__c, Amount_Number__c 
                                             FROM Transaction__c 
                                             WHERE Receipt__c = :receipt.Id
                                             ORDER BY CreatedDate DESC];
        System.Debug('RN transactions testUnapplyTransaction '+transactions);
        System.assertEquals(2, transactions.size());
        //System.assertEquals(true, transactions[0].isUnapplied__c);
        //System.assertEquals(-500, transactions[1].Amount_Number__c);
        ApplyUnapplyButtonLwcController.InvoiceItemWrapper iw = new ApplyUnapplyButtonLwcController.InvoiceItemWrapper(invoiceItem);
    }
    
    @isTest
    static void testUnapplyTransactionForReceiptDM() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        //Invoice_Item__c invoiceItem = [SELECT Id FROM Invoice_Item__c LIMIT 1];
        Debit_Memo__c debitMemo = [SELECT Id, Name, Customer_Unit__r.Account__r.Name, Customer_Unit__r.Name, Transaction_Type__c, 
                                   Applied_Amount_Number__c, Debit_Amount_Number__c, Debit_Memo_Date__c,GL_Date__c, Memo_Description__c, Unapplied_Amount__c
                                   FROM Debit_Memo__c LIMIT 1];
        
        ApplyUnapplyButtonLwcController.DebitMemoWrapper dmWrapper = new ApplyUnapplyButtonLwcController.DebitMemoWrapper(debitMemo);
        
        Transaction__c trans = new Transaction__c(
            Receipt__c = receipt.Id,
            Debit_Memo__c = debitMemo.Id,
            Amount_Number__c = 5,
            Trnasaction_Date__c = System.today(),
            GL_Date__c = System.today()
        );
        insert trans;
        
        ApplyUnapplyButtonLwcController.Filter filter = new ApplyUnapplyButtonLwcController.Filter();
        ApplyUnapplyButtonLwcController.DataToReturn result = ApplyUnapplyButtonLwcController.getInvoiceItems(receipt.Id, true, true, filter, null);
        
        List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo> transWrappers = new List<ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo>();
        
        ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo wrapper = new ApplyUnapplyButtonLwcController.TransactionWrapperDebitMemo();
        wrapper.memoId = debitMemo.Id;
        wrapper.amountApplied = 5;
        wrapper.dueDate = System.today();
        wrapper.glDate = System.today();
        transWrappers.add(wrapper);
        
        Test.startTest();
        ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo(transWrappers, receipt.Id, true);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id, isUnapplied__c, Amount_Number__c 
                                             FROM Transaction__c 
                                             WHERE Receipt__c = :receipt.Id
                                             ORDER BY CreatedDate DESC];
        System.Debug('RN transactions testUnapplyTransactionForReceiptDM '+transactions);
        System.assertEquals(2, transactions.size());
        //System.assertEquals(true, transactions[0].isUnapplied__c);
        //System.assertEquals(-500, transactions[1].Amount_Number__c);
        
    }
    
}
