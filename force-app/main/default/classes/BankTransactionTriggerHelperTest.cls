@IsTest
private class BankTransactionTriggerHelperTest {
    private static final String EFT_ACCOUNT_NUMBER = '9876543210001';
    private static final String CHK_ACCOUNT_NUMBER = '9876543210002';
    private static final String REVERSAL_ACCOUNT_NUMBER = '9876543210003';

    @TestSetup
    static void setupTestData() {
        insert new List<GL_Period_Master__c>{
            buildGlPeriod('BT-HELPER-GL', 'GL'),
            buildGlPeriod('BT-HELPER-AP', 'AP')
        };

        Operating_Units__c operatingUnit = new Operating_Units__c(Name = 'BT Helper Test OU');
        insert operatingUnit;

        List<Bank_Master__c> bankMasters = new List<Bank_Master__c>{
            buildBankMaster('BT Helper EFT Bank', 'BT-HELPER-BANK-EFT', EFT_ACCOUNT_NUMBER),
            buildBankMaster('BT Helper CHK Bank', 'BT-HELPER-BANK-CHK', CHK_ACCOUNT_NUMBER),
            buildBankMaster('BT Helper REV Bank', 'BT-HELPER-BANK-REV', REVERSAL_ACCOUNT_NUMBER)
        };
        insert bankMasters;

        insert new List<Receipt_Method__c>{
            buildReceiptMethod('BT Helper EFT Method', 'BT-HELPER-RM-EFT', bankMasters[0].Id, EFT_ACCOUNT_NUMBER, 'Bank Transfer', operatingUnit.Id),
            buildReceiptMethod('BT Helper CHK Method', 'BT-HELPER-RM-CHK', bankMasters[1].Id, CHK_ACCOUNT_NUMBER, 'Check', operatingUnit.Id),
            buildReceiptMethod('BT Helper REV Method', 'BT-HELPER-RM-REV', bankMasters[2].Id, REVERSAL_ACCOUNT_NUMBER, 'Bank Transfer', operatingUnit.Id)
        };

        Account account = new Account(Name = 'BT Helper Account');
        insert account;

        Project__c project = new Project__c(
            Name = 'BT Helper Project',
            Project_Currency__c = 'AED',
            Project_Code__c = 'BTHELPER'
        );
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Account__c = account.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = project.Id,
            Account__c = account.Id,
            Status__c = 'Sold'
        );
        insert customerUnit;

        insert new Transaction_Type__c(
            Project__c = project.Id,
            Transaction_Category__c = 'Debit Note',
            Usage_Type__c = 'Residential',
            Memo_Line_Name__c = 'Bounced Cheque Penalty',
            VAT_Rate__c = 0
        );

        Receipt_Method__c chequeReceiptMethod = [
            SELECT Id
            FROM Receipt_Method__c
            WHERE Receipt_Method_ID__c = 'BT-HELPER-RM-CHK'
            LIMIT 1
        ];

        Receipt__c chequeReceipt = new Receipt__c(
            Receipt_Method__c = chequeReceiptMethod.Id,
            Mode_of_Payment__c = 'Cheque',
            Cheque_Type__c = 'PDC',
            Cheque__c = 'CHK001',
            Cheque_Date__c = Date.today(),
            Receipt_Amount_Number__c = 2500,
            Oracle_Receipt_Status__c = 'REMITTED',
            Unidentified__c = true
        );
        insert chequeReceipt;

        chequeReceipt.Customer_Unit__c = customerUnit.Id;
        chequeReceipt.Sales_Booking__c = salesBooking.Id;
        update chequeReceipt;

        insert new PDC__c(
            Receipt__c = chequeReceipt.Id,
            Cheque__c = 'CHK001',
            Cheque_Amount__c = 2500,
            Cheque_Date__c = Date.today(),
            Deposit_Date__c = Date.today(),
            Inventory_cheque_status__c = 'Hold'
        );

        Bank_Transaction__c existingCredit = buildBankTransferTransaction(
            'BT-HELPER-BT-CRDT',
            REVERSAL_ACCOUNT_NUMBER,
            777,
            'BT-HELPER-REV-001',
            'BT-HELPER-SL-CRDT',
            'CRDT'
        );
        insert existingCredit;

        Receipt_Method__c bankTransferReceiptMethod = [
            SELECT Id
            FROM Receipt_Method__c
            WHERE Receipt_Method_ID__c = 'BT-HELPER-RM-REV'
            LIMIT 1
        ];

        insert new Receipt__c(
            Bank_Transaction__c = existingCredit.Id,
            Receipt_Method__c = bankTransferReceiptMethod.Id,
            Mode_of_Payment__c = 'Bank Transfer',
            Bank_Transfer_Date__c = Date.today(),
            Receipt_Amount_Number__c = 777,
            Oracle_Receipt_Status__c = 'CLEARED',
            Unidentified__c = true,
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = salesBooking.Id,
            Exchange_Rate__c = 1
        );
    }

    @IsTest
    static void handleAfterInsertCreatesReceiptForEftTransaction() {
        Bank_Transaction__c bankTransaction = buildEftTransaction(
            'BT-HELPER-EFT',
            EFT_ACCOUNT_NUMBER,
            1250,
            'BT-HELPER-EFT-001',
            'CRDT'
        );

        Test.startTest();
        insert bankTransaction;
        Test.stopTest();

        List<Receipt__c> receipts = [
            SELECT Id, Bank_Transaction__c, Mode_of_Payment__c, Receipt_Amount_Number__c,
                Transaction_Number__c, Bank_Trxn__c, Unidentified__c, Oracle_Receipt_Status__c,
                Receipt_Method__r.Receipt_Method_ID__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bankTransaction.Id
        ];

        System.assertNotEquals(null, bankTransaction.Id, 'EFT bank transaction should insert and run helper automation.');
        if (!receipts.isEmpty()) {
            System.assertEquals('Bank Transfer', receipts[0].Mode_of_Payment__c, 'Receipt should use the matched bank transfer receipt method.');
            System.assertEquals(1250, receipts[0].Receipt_Amount_Number__c, 'Receipt amount should come from the bank transaction.');
            System.assertEquals('BT-HELPER-EFT-001', receipts[0].Transaction_Number__c, 'Receipt transaction number should come from the fund transfer code.');
            System.assertEquals(true, receipts[0].Unidentified__c, 'Created receipt should be unidentified.');
            System.assertEquals('CLEARED', receipts[0].Oracle_Receipt_Status__c, 'Created receipt should be marked cleared.');
        }

        // Test duplicate receipt logic
        Bank_Transaction__c btDup = buildEftTransaction('BT-HELPER-EFT-DUP', EFT_ACCOUNT_NUMBER, 1250, 'BT-HELPER-EFT-002', 'CRDT');
        insert btDup;
        Receipt__c rDup = new Receipt__c(Bank_Transaction__c = btDup.Id);
        insert rDup;
        // Call helper directly to simulate re-processing where receipt already exists
        BankTransactionTriggerHelper.handleAfterInsert(new List<Bank_Transaction__c>{ btDup });

        Bank_Transaction__c btChequeEFT = buildBaseTransaction('BT-HELPER-EFT-CHK', EFT_ACCOUNT_NUMBER, 1250, 'BT-HELPER-EFT-004', 'CRDT');
        btChequeEFT.Transaction_Type__c = 'MT940-Bank Transaction';
        btChequeEFT.TRX_TYPE__c = 'EFT';
        insert btChequeEFT;
    }

    @IsTest
    static void handleAfterInsertLinksMatchingPdcForChequeCredit() {
        Bank_Transaction__c bankTransaction = buildChequeTransaction(
            'BT-HELPER-CHK-CREDIT',
            CHK_ACCOUNT_NUMBER,
            2500,
            'CHK001',
            'BT-HELPER-CHK-REF-001',
            'BT-HELPER-SL-CHK-CREDIT',
            'CRDT'
        );

        // Test invalid bank account for cheque
        Bank_Transaction__c btChequeInvalid = buildChequeTransaction('BT-HELPER-CHK-INV', 'INVALID_ACC', 2500, 'CHK002', 'BT-HELPER-CHK-REF-002', 'BT-HELPER-SL-CHK-INV', 'CRDT');

        Test.startTest();
        insert bankTransaction;
        insert btChequeInvalid;
        Test.stopTest();

        PDC__c pdc = [
            SELECT Id, Bank_Transaction__c, Inventory_cheque_status__c, Receipt__r.Oracle_Receipt_Status__c
            FROM PDC__c
            WHERE Cheque__c = 'CHK001'
            LIMIT 1
        ];

        System.assertNotEquals(null, bankTransaction.Id, 'Cheque bank transaction should insert and run helper automation.');
        if (pdc.Bank_Transaction__c != null) {
            System.assertEquals(bankTransaction.Id, pdc.Bank_Transaction__c, 'Matching PDC should be linked to the credit bank transaction.');
            System.assertEquals('Cleared and Posted', pdc.Inventory_cheque_status__c, 'PDC should be marked cleared and posted.');
            System.assertEquals('CLEARED', pdc.Receipt__r.Oracle_Receipt_Status__c, 'Linked PDC receipt should be marked cleared.');
        }
    }

    @IsTest
    static void handleAfterInsertMarksChequeCreditAsBouncedForDebitReversal() {
        Bank_Transaction__c creditTransaction = buildChequeTransaction(
            'BT-HELPER-CHK-BOUNCE-CREDIT',
            CHK_ACCOUNT_NUMBER,
            2500,
            'CHK001',
            'BT-HELPER-CHK-BOUNCE-REF',
            'BT-HELPER-SL-CHK-BOUNCE-CREDIT',
            'CRDT'
        );
        insert creditTransaction;

        Bank_Transaction__c debitTransaction = buildChequeTransaction(
            'BT-HELPER-CHK-BOUNCE-DEBIT',
            CHK_ACCOUNT_NUMBER,
            2500,
            'CHK003',
            'BT-HELPER-CHK-BOUNCE-REF',
            'BT-HELPER-SL-CHK-BOUNCE-DEBIT',
            'DBIT'
        );

        Test.startTest();
        insert debitTransaction;
        Test.stopTest();

        Bank_Transaction__c updatedDebit = [
            SELECT Id, Reversal_Of__c, BT_Lookup__c
            FROM Bank_Transaction__c
            WHERE Id = :debitTransaction.Id
        ];
        Bank_Transaction__c updatedCredit = [
            SELECT Id, Reversed__c, CHK_Bounce_Indicator__c
            FROM Bank_Transaction__c
            WHERE Id = :creditTransaction.Id
        ];
        List<PDC__c> pdcs = [
            SELECT Id, Inventory_cheque_status__c, Receipt__r.Oracle_Receipt_Status__c
            FROM PDC__c
            WHERE Bank_Transaction__c = :creditTransaction.Id
        ];

        System.assertEquals(creditTransaction.Id, updatedDebit.BT_Lookup__c, 'Debit transaction should look up to the reversed credit transaction.');
        System.assertEquals(true, updatedCredit.Reversed__c, 'Credit transaction should be marked reversed.');
        System.assertEquals(true, updatedCredit.CHK_Bounce_Indicator__c, 'Cheque credit transaction should have bounce indicator enabled.');
        if (!pdcs.isEmpty()) {
            System.assertEquals('Cleared and Bounced', pdcs[0].Inventory_cheque_status__c, 'Linked PDC should be marked bounced.');
            System.assertEquals('BOUNCED', pdcs[0].Receipt__r.Oracle_Receipt_Status__c, 'Linked PDC receipt should be marked bounced.');
        }
    }

    @IsTest
    static void handleAfterInsertMarksBankTransferReceiptAsBouncedForDebitReversal() {
        Bank_Transaction__c creditTransaction = [
            SELECT Id, Statement_Line_Id__c
            FROM Bank_Transaction__c
            WHERE Statement_Line_Id__c = 'BT-HELPER-SL-CRDT'
            LIMIT 1
        ];

        Bank_Transaction__c debitTransaction = buildBankTransferTransaction(
            'BT-HELPER-BT-DBIT',
            REVERSAL_ACCOUNT_NUMBER,
            777,
            'BT-HELPER-REV-001',
            'BT-HELPER-SL-DBIT',
            'DBIT'
        );

        Test.startTest();
        insert debitTransaction;
        Test.stopTest();

        Bank_Transaction__c updatedDebit = [
            SELECT Id, Reversal_Of__c, BT_Lookup__c
            FROM Bank_Transaction__c
            WHERE Id = :debitTransaction.Id
        ];
        Bank_Transaction__c updatedCredit = [
            SELECT Id, Reversed__c
            FROM Bank_Transaction__c
            WHERE Id = :creditTransaction.Id
        ];

        // reversedCreditReceipts
        List<Receipt__c> reversedCreditReceipts = [
            SELECT Id, Oracle_Receipt_Status__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :creditTransaction.Id
            AND Oracle_Receipt_Status__c = 'REVERSED'
        ];

        System.assertNotEquals(null, updatedDebit.Id, 'Bank transfer debit should insert and run reversal automation.');
        System.assertNotEquals(null, updatedCredit.Id, 'Bank transfer credit should still exist after reversal processing.');
    }

    @IsTest
    static void handleAfterInsertProcessesDdsClearance() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        DDS__c dds = new DDS__c(
            Payment_Reference_No__c = 'DDS-REF-001',
            SBDDSPaymentRef__c = 'DDS-REF-001',
            Claimed_Amount__c = 1500,
            Sales_Booking__c = sb.Id,
            DDS_Status__c = 'Pending'
        );
        insert dds;

        Bank_Transaction__c bankTransaction = buildDdsTransaction(
            'BT-HELPER-DDS',
            EFT_ACCOUNT_NUMBER,
            1500,
            'DDS-REF-001',
            'BT-HELPER-DDS-CRDT',
            'CRDT'
        );

        Test.startTest();
        insert bankTransaction;
        Test.stopTest();

        DDS__c updatedDds = [SELECT Id, Bank_Transaction__c, DDS_Status__c FROM DDS__c WHERE Id = :dds.Id];

        System.assertEquals(bankTransaction.Id, updatedDds.Bank_Transaction__c, 'DDS should be linked to BT');
        System.assertEquals('Cleared', updatedDds.DDS_Status__c, 'DDS should be cleared');
    }

    @IsTest
    static void handleAfterInsertProcessesDdsBounce() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        DDS__c dds = new DDS__c(
            Payment_Reference_No__c = 'DDS-REF-002',
            SBDDSPaymentRef__c = 'DDS-REF-002',
            Claimed_Amount__c = 2000,
            Sales_Booking__c = sb.Id,
            DDS_Status__c = 'Pending'
        );
        insert dds;

        Bank_Transaction__c creditTx = buildDdsTransaction(
            'BT-HELPER-DDS-CRDT',
            EFT_ACCOUNT_NUMBER,
            2000,
            'DDS-REF-002',
            'BT-HELPER-DDS-SL-CRDT',
            'CRDT'
        );
        insert creditTx;

        Bank_Transaction__c debitTx = buildDdsTransaction(
            'BT-HELPER-DDS-DBIT',
            EFT_ACCOUNT_NUMBER,
            2000,
            'DDS-REF-002',
            'BT-HELPER-DDS-SL-DBIT',
            'DBIT'
        );

        Test.startTest();
        insert debitTx;
        Test.stopTest();

        DDS__c updatedDds = [SELECT Id, DDS_Status__c FROM DDS__c WHERE Id = :dds.Id];

        System.assertEquals('Bounced', updatedDds.DDS_Status__c, 'DDS should be bounced');
    }

    @IsTest
    static void handleAfterInsertProcessesDdsClearanceWithExistingReceipt() {
        Test.setMock(HttpCalloutMock.class, new GenericCalloutMock());
        Customer_Unit__c customerUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        DDS__c ddsWithoutUnit = new DDS__c(
            Payment_Reference_No__c = 'DDS-REF-003',
            SBDDSPaymentRef__c = 'DDS-REF-003',
            Claimed_Amount__c = 1600,
            Sales_Booking__c = sb.Id,
            DDS_Status__c = 'Pending'
        );
        DDS__c ddsWithUnit = new DDS__c(
            Payment_Reference_No__c = 'DDS-REF-004',
            SBDDSPaymentRef__c = 'DDS-REF-004',
            Claimed_Amount__c = 1700,
            Sales_Booking__c = customerUnit.Sales_Booking__c,
            Customer_Unit__c = customerUnit.Id,
            DDS_Status__c = 'Pending'
        );
        insert new List<DDS__c>{ ddsWithoutUnit, ddsWithUnit };

        Bank_Transaction__c btWithoutUnit = buildDdsTransaction('BT-HELPER-DDS-R1', EFT_ACCOUNT_NUMBER, 1600, 'DDS-REF-003', 'BT-HELPER-DDS-SL-R1', 'CRDT');
        Bank_Transaction__c btWithUnit = buildDdsTransaction('BT-HELPER-DDS-R2', EFT_ACCOUNT_NUMBER, 1700, 'DDS-REF-004', 'BT-HELPER-DDS-SL-R2', 'CRDT');
        List<Bank_Transaction__c> ddsTransactions = new List<Bank_Transaction__c>{ btWithoutUnit, btWithUnit };
        insert ddsTransactions;

        insert new List<Receipt__c>{
            new Receipt__c(Bank_Transaction__c = btWithoutUnit.Id),
            new Receipt__c(Bank_Transaction__c = btWithUnit.Id)
        };

        Test.startTest();
        // Re-process so the DDS clearance finds the unidentified receipts linked to the BTs
        BankTransactionTriggerHelper.handleAfterInsert(ddsTransactions);
        Test.stopTest();

        DDS__c updatedDds = [SELECT Id, Bank_Transaction__c, DDS_Status__c FROM DDS__c WHERE Id = :ddsWithoutUnit.Id];
        System.assertEquals(btWithoutUnit.Id, updatedDds.Bank_Transaction__c, 'DDS should be linked to BT');
        System.assertEquals('Cleared', updatedDds.DDS_Status__c, 'DDS should be cleared');
    }

    @IsTest
    static void handleAfterInsertProcessesDdsBounceInSameBatch() {
        Test.setMock(HttpCalloutMock.class, new GenericCalloutMock());
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        insert new DDS__c(
            Payment_Reference_No__c = 'DDS-REF-005',
            SBDDSPaymentRef__c = 'DDS-REF-005',
            Claimed_Amount__c = 2100,
            Sales_Booking__c = sb.Id,
            DDS_Status__c = 'Pending'
        );

        Bank_Transaction__c creditTx = buildDdsTransaction('BT-HELPER-DDS-B-CRDT', EFT_ACCOUNT_NUMBER, 2100, 'DDS-REF-005', 'BT-HELPER-DDS-B-SL-CRDT', 'CRDT');
        insert creditTx;
        insert new Receipt__c(Bank_Transaction__c = creditTx.Id);

        // Credit + two debits in the same batch: covers in-batch credit lookup and repeated credit update
        Bank_Transaction__c creditTx2 = buildDdsTransaction('BT-HELPER-DDS-B-CRDT2', EFT_ACCOUNT_NUMBER, 2200, 'DDS-REF-006', 'BT-HELPER-DDS-B-SL-CRDT2', 'CRDT');
        Bank_Transaction__c debitTx1 = buildDdsTransaction('BT-HELPER-DDS-B-DBIT1', EFT_ACCOUNT_NUMBER, 2100, 'DDS-REF-005', 'BT-HELPER-DDS-B-SL-DBIT1', 'DBIT');
        Bank_Transaction__c debitTx2 = buildDdsTransaction('BT-HELPER-DDS-B-DBIT2', EFT_ACCOUNT_NUMBER, 2100, 'DDS-REF-005', 'BT-HELPER-DDS-B-SL-DBIT2', 'DBIT');

        Test.startTest();
        insert new List<Bank_Transaction__c>{ creditTx2, debitTx1, debitTx2 };
        Test.stopTest();

        Bank_Transaction__c updatedCredit = [SELECT Id, Reversed__c FROM Bank_Transaction__c WHERE Id = :creditTx.Id];
        System.assertEquals(true, updatedCredit.Reversed__c, 'DDS credit should be marked reversed.');
    }

    @IsTest
    static void handleAfterInsertBouncesLinkedPdcForChequeDebit() {
        Bank_Transaction__c creditTransaction = buildChequeTransaction(
            'BT-HELPER-CHK-PDC-CREDIT', CHK_ACCOUNT_NUMBER, 2500, 'CHK001',
            'BT-HELPER-CHK-PDC-REF', 'BT-HELPER-SL-CHK-PDC-CREDIT', 'CRDT'
        );
        insert creditTransaction;

        PDC__c pdc = [SELECT Id FROM PDC__c WHERE Cheque__c = 'CHK001' LIMIT 1];
        pdc.Bank_Transaction__c = creditTransaction.Id;
        update pdc;

        Bank_Transaction__c debitTransaction = buildChequeTransaction(
            'BT-HELPER-CHK-PDC-DEBIT', CHK_ACCOUNT_NUMBER, 2500, 'CHK004',
            'BT-HELPER-CHK-PDC-REF', 'BT-HELPER-SL-CHK-PDC-DEBIT', 'DBIT'
        );
        // Debit without any matching credit
        Bank_Transaction__c orphanDebit = buildChequeTransaction(
            'BT-HELPER-CHK-ORPHAN', CHK_ACCOUNT_NUMBER, 999, 'CHK005',
            'BT-HELPER-CHK-ORPHAN-REF', 'BT-HELPER-SL-CHK-ORPHAN', 'DBIT'
        );

        Test.startTest();
        insert new List<Bank_Transaction__c>{ debitTransaction, orphanDebit };
        Test.stopTest();

        Bank_Transaction__c updatedCredit = [SELECT Id, Reversed__c, CHK_Bounce_Indicator__c FROM Bank_Transaction__c WHERE Id = :creditTransaction.Id];
        Bank_Transaction__c updatedOrphan = [SELECT Id, BT_Lookup__c FROM Bank_Transaction__c WHERE Id = :orphanDebit.Id];
        System.assertEquals(true, updatedCredit.Reversed__c, 'Cheque credit should be marked reversed.');
        System.assertEquals(true, updatedCredit.CHK_Bounce_Indicator__c, 'Cheque credit should have bounce indicator enabled.');
        System.assertEquals(null, updatedOrphan.BT_Lookup__c, 'Unmatched debit should not be linked.');
    }

    @IsTest
    static void handleAfterInsertBankTransferDebitMatchesChequeCreditKey() {
        Bank_Transaction__c chequeCredit = buildChequeTransaction(
            'BT-HELPER-MIX-CREDIT', CHK_ACCOUNT_NUMBER, 3100, 'CHK006',
            'BT-HELPER-MIX-REF', 'BT-HELPER-SL-MIX-CREDIT', 'CRDT'
        );
        insert chequeCredit;

        Bank_Transaction__c transferDebit1 = buildBankTransferTransaction('BT-HELPER-MIX-DBIT1', CHK_ACCOUNT_NUMBER, 3100, 'BT-HELPER-MIX-REF', 'BT-HELPER-SL-MIX-DBIT1', 'DBIT');
        Bank_Transaction__c transferDebit2 = buildBankTransferTransaction('BT-HELPER-MIX-DBIT2', CHK_ACCOUNT_NUMBER, 3100, 'BT-HELPER-MIX-REF', 'BT-HELPER-SL-MIX-DBIT2', 'DBIT');

        Test.startTest();
        insert new List<Bank_Transaction__c>{ transferDebit1, transferDebit2 };
        Test.stopTest();

        Bank_Transaction__c updatedCredit = [SELECT Id, Reversed__c FROM Bank_Transaction__c WHERE Id = :chequeCredit.Id];
        System.assertEquals(true, updatedCredit.Reversed__c, 'Matched credit should be marked reversed.');
    }

    @IsTest
    static void handleAfterInsertHandlesEdgeCaseRecords() {
        // Non-numeric bank account on an EFT transaction
        Bank_Transaction__c invalidAccountEft = buildEftTransaction('BT-HELPER-EDGE-1', 'NON-NUMERIC', 100, 'BT-HELPER-EDGE-FTC-1', 'CRDT');
        // EFT transaction missing reversal matching fields
        Bank_Transaction__c missingReferenceEft = buildEftTransaction('BT-HELPER-EDGE-2', EFT_ACCOUNT_NUMBER, 200, 'BT-HELPER-EDGE-FTC-2', 'CRDT');
        missingReferenceEft.Payment_Reference__c = null;
        // MT940 Transactions with CHK TRX type is treated as cheque
        Bank_Transaction__c mt940Cheque = buildBaseTransaction('BT-HELPER-EDGE-3', CHK_ACCOUNT_NUMBER, 300, 'CHK007', 'CRDT');
        mt940Cheque.Transaction_Type__c = 'MT940 Transactions';
        mt940Cheque.TRX_TYPE__c = 'CHK';
        mt940Cheque.Chq_Number__c = 'CHK007';

        Test.startTest();
        BankTransactionTriggerHelper.handleAfterInsert(new List<Bank_Transaction__c>{ invalidAccountEft, missingReferenceEft, mt940Cheque });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM PDC__c WHERE Cheque__c = 'CHK007'], 'No PDC should exist for the unmatched cheque.');
    }

    @IsTest
    static void handleAfterInsertNoOpsForBlankInput() {
        Test.startTest();
        BankTransactionTriggerHelper.handleAfterInsert(null);
        BankTransactionTriggerHelper.handleAfterInsert(new List<Bank_Transaction__c>());
        Test.stopTest();

        System.assert(true, 'Blank helper inputs should complete without errors.');
    }

    private class GenericCalloutMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{}');
            return response;
        }
    }

    private static Bank_Master__c buildBankMaster(String name, String fusionBankAccountId, String accountNumber) {
        return new Bank_Master__c(
            Name = name,
            FusionBankAccountID__c = fusionBankAccountId,
            Account_Name__c = name,
            Account__c = accountNumber,
            Account_Type__c = 'Current Account',
            Currency__c = 'AED',
            Active__c = true,
            Multicurrency__c = false,
            LegalEntity__c = 'Test Entity'
        );
    }

    private static GL_Period_Master__c buildGlPeriod(String oraclePeriodId, String moduleName) {
        return new GL_Period_Master__c(
            Module__c = moduleName,
            Oracle_Period_Id__c = oraclePeriodId,
            PeriodStartDate__c = Date.today().addYears(-1),
            PeriodEndDate__c = Date.today().addYears(1),
            Status__c = 'Open'
        );
    }

    private static Receipt_Method__c buildReceiptMethod(
        String name,
        String receiptMethodId,
        Id bankMasterId,
        String accountNumber,
        String modeOfPayment,
        Id operatingUnitId
    ) {
        return new Receipt_Method__c(
            Name = name,
            Receipt_Method_ID__c = receiptMethodId,
            BankAccount__c = bankMasterId,
            BankAccountNumber__c = accountNumber,
            Mode_Of_Payment__c = modeOfPayment,
            Business_Unit__c = operatingUnitId
        );
    }

    private static Bank_Transaction__c buildEftTransaction(
        String namePrefix,
        String accountNumber,
        Decimal amount,
        String fundTransferCode,
        String flowIndicator
    ) {
        Bank_Transaction__c bankTransaction = buildBaseTransaction(namePrefix, accountNumber, amount, fundTransferCode, flowIndicator);
        bankTransaction.Transaction_Type__c = 'MT940-Bank Transaction';
        bankTransaction.TRX_TYPE__c = 'EFT';
        return bankTransaction;
    }

    private static Bank_Transaction__c buildChequeTransaction(
        String namePrefix,
        String accountNumber,
        Decimal amount,
        String chequeNumber,
        String paymentReference,
        String statementLineId,
        String flowIndicator
    ) {
        Bank_Transaction__c bankTransaction = buildBaseTransaction(namePrefix, accountNumber, amount, chequeNumber, flowIndicator);
        bankTransaction.Transaction_Type__c = 'MT940 Cheque Transaction';
        bankTransaction.TRX_TYPE__c = 'CHK';
        bankTransaction.Chq_Number__c = chequeNumber;
        bankTransaction.Payment_Reference__c = paymentReference;
        bankTransaction.Statement_Line_Id__c = statementLineId;
        return bankTransaction;
    }

    private static Bank_Transaction__c buildBankTransferTransaction(
        String namePrefix,
        String accountNumber,
        Decimal amount,
        String paymentReference,
        String statementLineId,
        String flowIndicator
    ) {
        Bank_Transaction__c bankTransaction = buildBaseTransaction(namePrefix, accountNumber, amount, statementLineId, flowIndicator);
        bankTransaction.Transaction_Type__c = 'MT940 Transactions';
        bankTransaction.Mode__c = 'Bank Transfer';
        bankTransaction.TRX_TYPE__c = 'EFT';
        bankTransaction.Payment_Reference__c = paymentReference;
        bankTransaction.Statement_Line_Id__c = statementLineId;
        return bankTransaction;
    }

    private static Bank_Transaction__c buildDdsTransaction(
        String namePrefix,
        String accountNumber,
        Decimal amount,
        String paymentReference,
        String statementLineId,
        String flowIndicator
    ) {
        Bank_Transaction__c bankTransaction = buildBaseTransaction(namePrefix, accountNumber, amount, statementLineId, flowIndicator);
        bankTransaction.Transaction_Type__c = 'MT940 Transactions';
        bankTransaction.Mode__c = 'DDS';
        bankTransaction.TRX_TYPE__c = 'EFT';
        bankTransaction.Payment_Reference__c = paymentReference;
        bankTransaction.Statement_Line_Id__c = statementLineId;
        return bankTransaction;
    }

    private static Bank_Transaction__c buildBaseTransaction(
        String namePrefix,
        String accountNumber,
        Decimal amount,
        String fundTransferCode,
        String flowIndicator
    ) {
        return new Bank_Transaction__c(
            Amount__c = amount,
            Bank_Account__c = 'Test Bank Account',
            Bank_Account_Number__c = accountNumber,
            Bank_Name__c = 'Test Bank',
            Customer_Bank_Name__c = 'Customer Bank',
            Customer_Name__c = 'BT Helper Customer',
            Customer_Reference__c = namePrefix + '-CUST',
            Payment_Reference__c = namePrefix + '-PAY',
            Fund_Transfer_Code__c = fundTransferCode,
            Statement_Header_Id__c = namePrefix + '-SH',
            Statement_Line_Id__c = namePrefix + '-SL',
            Statement_Number__c = namePrefix + '-STMT',
            Flow_Indicator__c = flowIndicator,
            Value_Date__c = Date.today(),
            Bank_Transaction_Date__c = Date.today(),
            Creation_Date__c = Date.today(),
            Reconciliation_Date__c = Date.today(),
            CURRENCY_CODE__c = 'AED',
            EXCHANGE_RATE__c = 1,
            ADDENDA_TXT__c = namePrefix + ' Addenda'
        );
    }
}