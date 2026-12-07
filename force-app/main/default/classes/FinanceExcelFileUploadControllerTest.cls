@isTest
public class FinanceExcelFileUploadControllerTest {

    @testSetup
    static void setupTestData() {
        // Receipt Method with Bank Transfer mode
        Receipt_Method__c recMethodBT = new Receipt_Method__c(
            Name = 'BT-AED-TEST-9876543210001',
            Mode_Of_Payment__c = 'Bank Transfer',
            Receipt_Method_ID__c = 'RCPT_BT_001',
            BankAccountNumber__c = '9876543210001'
        );
        insert recMethodBT;

        // Receipt Method with Check mode
        Receipt_Method__c recMethodCHK = new Receipt_Method__c(
            Name = 'CHK-AED-TEST-9876543210002',
            Mode_Of_Payment__c = 'Check',
            Receipt_Method_ID__c = 'RCPT_CHK_001',
            BankAccountNumber__c = '9876543210002'
        );
        insert recMethodCHK;

        Receipt_Method__c recMethodCC = new Receipt_Method__c(
            Name = '1102-CC-AED-200601138423',
            Mode_Of_Payment__c = 'Credit Card',
            Receipt_Method_ID__c = 'RCPT_CC_001'
        );
        insert recMethodCC;

        Receipt_Method__c recMethodSettlement = new Receipt_Method__c(
            Name = '1106-BT-AED-19103923',
            Mode_Of_Payment__c = 'Bank Transfer',
            Receipt_Method_ID__c = 'RCPT_SETTLEMENT_001'
        );
        insert recMethodSettlement;
    }

    // ──────────────────────────────────────────────────────────────────
    // Helper: wrapper classes mirroring the controller's inner classes
    // ──────────────────────────────────────────────────────────────────
    public class bankTransactionsWrapper {
        public List<bankTransactionWrapper> bankTransactions { get; set; }
    }

    public class bankTransactionWrapper {
        public String addendatxt       = 'Test Addenda';
        public String amount           = '5000';
        public String bankaccount      = 'BA-001';
        public String bankName         = 'Emirates NBD';
        public String bankaccountnumber = '9876543210001';
        public String banktransactiondate = String.valueOf(System.today());
        public String brsuploadedby    = 'TestUser';
        public String creationdate     = String.valueOf(System.today());
        public String currencyvalue    = 'AED';
        public String customerbankname = 'Customer Bank';
        public String customername     = 'Test Customer';
        public String customerreference = 'CUSTREF001';
        public String flowindicator    = 'Inflow';
        public String fundtransfercode = 'FT001';
        public String linenumber       = '1';
        public String oraclinumber     = '100';
        public String paymentreference = 'PAYREF001';
        public String reconstatus      = 'UNR';
        public String reconciliationdate = String.valueOf(System.today());
        public String statementheaderid = 'SH001';
        public String statementlineid  = 'SL001';
        public String statementnumber  = '99999';
        public String transactiontype  = '';
        public String valuedate        = String.valueOf(System.today());
        public String reconciliationReference = 'RECONREF001';
        public String TRXTYPE          = 'EFT';
        public String CURRENCYCODE     = 'AED';
        public String EXCHANGERATE     = '1';
        public String ChqNumber;
    }

    private static String buildCreditCardUploadJson(String referenceId) {
        return buildCreditCardUploadJson(
            referenceId,
            '1102-CC-AED-200601138423',
            '1106-BT-AED-19103923',
            '959894'
        );
    }

    private static String buildCreditCardUploadJson(String referenceId, String receiptMethodName, String settlementReceiptMethodName, String approvalCode) {
        return '{' +
            '"bankTransactions": [' +
                '{"referenceorderid":"' + referenceId + '","transactiondateandtime":"10 Jun 2026 - 01:38 am","terminalid":"GEI2I012","modeofpayment":"E-portal","scheme":"Visa","amountcurrency":"AED","amount":"10000","tags":"","transactiontype":"Purchase","status":"Completed","refundcurrency":"","refundamount":"N/A","netcurrency":"AED","netamount":"9729.62","batchnumber":"","payoutid":"3699533","receiptmethodname":"' + receiptMethodName + '","store":"SAMANA INTERNATIONAL REAL ESTATE DEVELOPMENT LLC","exchangerate":"1","originalamountcurrency":"AED","originalamount":"10000","commission":"257.5","vat":"12.88","approvalcode":"' + approvalCode + '","maskedcardnumber":"493000******9973","cardclass":"","cardsegment":"","cardorigin":"International","settlementbankreceiptmethodname":"' + settlementReceiptMethodName + '" }' +
            ']' +
        '}';
    }

    private static Bank_Transaction__c createExistingCreditCardBankTransaction(String referenceId) {
        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'Credit Card Merchant Statement',
            Bank_Transaction_Date__c = Date.newInstance(2026, 6, 10),
            Transaction_Time__c = Time.newInstance(1, 38, 0, 0),
            Reference_Id__c = referenceId,
            Terminal_ID__c = 'GEI2I012',
            Mode__c = 'E-portal',
            Card_Type__c = 'Visa',
            TRX_TYPE__c = 'Purchase',
            Status__c = 'Completed',
            Currency__c = 'AED',
            Amount__c = 10000,
            Net_Amount__c = 9729.62,
            Payout_ID__c = '3699533',
            Merchant_Name__c = 'SAMANA INTERNATIONAL REAL ESTATE DEVELOPMENT LLC',
            EXCHANGE_RATE__c = 1,
            Original_Amount__c = 10000,
            Commission_Amount__c = 257.5,
            VAT_Amount__c = 12.88,
            Approval_Code__c = '959894',
            Card_Number__c = '493000******9973',
            International_Flag__c = 'International'
        );
        insert bt;
        return bt;
    }

    // ──────────────────────────────────────────────────────────────────
    // 1. Successful upsert – Bank Transfer mode
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_BankTransfer_Success() {
        bankTransactionWrapper tw = new bankTransactionWrapper();

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 2. Successful upsert – Check/Cheque mode
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_Cheque_Success() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.bankaccountnumber = '9876543210002';
        tw.TRXTYPE = 'CHK';
        tw.ChqNumber = 'CHQ001';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();

    }

    // ──────────────────────────────────────────────────────────────────
    // 3. Validation errors – missing required fields
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_ValidationErrors() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        // Clear required fields to trigger validation
        tw.amount = null;
        tw.bankaccountnumber = null;
        tw.bankName = null;
        tw.TRXTYPE = null;
        tw.CURRENCYCODE = null;
        tw.EXCHANGERATE = null;
        tw.fundtransfercode = null;
        tw.statementlineid = null;

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 4. Invalid TRX_TYPE value
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_InvalidTRXType() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.TRXTYPE = 'INVALID';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 5. Bank account number not found in Receipt_Method__c
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_BankAccountNotFound() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.bankaccountnumber = '0000000000000'; // Non-existent account

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 6. Date format parsing – dd/MM/yyyy format
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_DateFormatSlash() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.banktransactiondate = '15/01/2025';  // dd/MM/yyyy
        tw.creationdate = '15/01/2025';
        tw.reconciliationdate = '15/01/2025';
        tw.valuedate = '15/01/2025';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 7. Date format parsing – yyyy-MM-dd format (hyphen, 4-digit year first)
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_DateFormatHyphen() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.banktransactiondate = '2025-01-15';  // yyyy-MM-dd
        tw.valuedate = '2025-01-15';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 8. Multiple records – mix of success and bank-account-not-found
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_MultipleRecords() {
        bankTransactionWrapper tw1 = new bankTransactionWrapper();

        bankTransactionWrapper tw2 = new bankTransactionWrapper();
        tw2.bankaccountnumber = '0000000000000'; // Non-existent
        tw2.fundtransfercode = 'FT002';
        tw2.statementlineid = 'SL002';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw1, tw2 };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 9. Null value date – GL date defaults to today
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_NullValueDate() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.valuedate = null; // No value date → GL date should default to today

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 10. getFieldName method – with metadata records present
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testGetFieldName() {
        String columns = '["Amount","BankName","CustomerName"]';

        Test.startTest();
        Map<String, String> result = FinanceExcelFileUploadController.getFieldName(columns);
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 11. Exception path – malformed JSON
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testUpsertBankTransaction_MalformedJson() {
        String badJson = '{ this is not valid json }}}';

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(badJson, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 12. Wrapper class coverage – mapFieldsForUpdate with empty strings
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testMapFieldsForUpdate_EmptyStrings() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        // Set all fields to empty string to exercise the != '' guards
        tw.addendatxt = '';
        tw.amount = '';
        tw.bankaccount = '';
        tw.bankName = '';
        tw.bankaccountnumber = '';
        tw.banktransactiondate = '';
        tw.brsuploadedby = '';
        tw.creationdate = '';
        tw.currencyvalue = '';
        tw.customerbankname = '';
        tw.customername = '';
        tw.customerreference = '';
        tw.flowindicator = '';
        tw.fundtransfercode = '';
        tw.linenumber = '';
        tw.oraclinumber = '';
        tw.paymentreference = '';
        tw.reconstatus = '';
        tw.reconciliationdate = '';
        tw.statementheaderid = '';
        tw.statementlineid = '';
        tw.statementnumber = '';
        tw.transactiontype = '';
        tw.valuedate = '';
        tw.reconciliationReference = '';
        tw.TRXTYPE = '';
        tw.CURRENCYCODE = '';
        tw.EXCHANGERATE = '';
        tw.ChqNumber = '';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 13. Receipt method found but no mode match (else branch)
    // ──────────────────────────────────────────────────────────────────
    @isTest
    static void testMapFieldsForUpdate_ChqNumber() {
        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.ChqNumber = '2';

        Test.startTest();
        Bank_Transaction__c bankTransaction = FinanceExcelFileUploadController.mapFieldsForUpdate(
            (FinanceExcelFileUploadController.bankTransactionWrapper) JSON.deserialize(
                JSON.serialize(tw),
                FinanceExcelFileUploadController.bankTransactionWrapper.class
            )
        );
        Test.stopTest();

        System.assertEquals('000002', bankTransaction.Chq_Number__c, 'Cheque number should be converted to the padded bank transaction format.');
    }

    @isTest
    static void testUpsertBankTransaction_ReceiptMethodElseBranch() {
        // Create a receipt method with a mode that is neither Bank Transfer nor Check/Cheque
        Receipt_Method__c recMethodOther = new Receipt_Method__c(
            Name = 'OTHER-AED-TEST-9876543210003',
            Mode_Of_Payment__c = 'Cash',
            Receipt_Method_ID__c = 'RCPT_OTH_001',
            BankAccountNumber__c = '9876543210003'
        );
        insert recMethodOther;

        bankTransactionWrapper tw = new bankTransactionWrapper();
        tw.bankaccountnumber = '9876543210003';
        tw.TRXTYPE = 'EFT';

        bankTransactionsWrapper wrapper = new bankTransactionsWrapper();
        wrapper.bankTransactions = new List<bankTransactionWrapper>{ tw };

        String jsonData = JSON.serialize(wrapper);

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'MT940-Bank Transaction');
        Test.stopTest();
    }

    // ──────────────────────────────────────────────────────────────────
    // 14. DDS Statement Upload tests
    // ──────────────────────────────────────────────────────────────────
    @IsTest
    static void testUploadDDSStatement_Failures() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        Project__c proj = new Project__c(Name = 'Test Project', Project_Code__c = 'PRJ01');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id, Project__c = proj.Id);
        insert sb;
        sb = [SELECT Id, Name FROM Sales_Booking__c WHERE Id = :sb.Id];

        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;

        String jsonData = '{' +
            '"bankTransactions": [' +
                '{ "paymentrefno": "1", "ddarefno": "", "amount": "100", "duedate": "15/05/26" },' +
                '{ "paymentrefno": "2", "ddarefno": "INVALID_SB", "amount": "100", "duedate": "15/05/26" },' +
                '{ "paymentrefno": "3", "ddarefno": "' + sb.Name + '", "amount": "abc", "duedate": "15/05/26" },' +
                '{ "paymentrefno": "4", "ddarefno": "' + sb.Name + '", "amount": "100", "duedate": "invalid_date" }' +
            ']' +
        '}';

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'DDS Merchant Statement');
        Test.stopTest();

        System.assertNotEquals(null, resp, 'Response should not be null');
        System.assertNotEquals(0, resp.noOfFailedRecords, 'Expected failures in DDS parsing');
    }

    @IsTest
    static void testInsertBankTransactions_Success() {
        String jsonData = buildCreditCardUploadJson('169999993131995000');

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'Credit Card Merchant Statement');
        Test.stopTest();
        
		Assert.areEqual(1, [SELECT Id FROM Bank_Transaction__c].size());
        Assert.areEqual(1, [SELECT Id FROM Merchant_Settlement__c].size());
        Assert.areEqual(1, [SELECT Id FROM Receipt__c].size());
        Bank_Transaction__c bankTransaction = [
            SELECT Id, Bank_Transaction_Date__c, Value_Date__c
            FROM Bank_Transaction__c
            WHERE Reference_Id__c = '169999993131995000'
            LIMIT 1
        ];
        Receipt__c receipt = [
            SELECT Id, Bank_Transaction__c, Merchant_Settlement__c, Receipt_Date__c, Exchange_Rate_Date__c, GL_Date_Unidentified__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bankTransaction.Id
            LIMIT 1
        ];
        Merchant_Settlement__c merchantSettlement = [
            SELECT Id, Bank_Transaction__c, Receipt__c
            FROM Merchant_Settlement__c
            WHERE Bank_Transaction__c = :bankTransaction.Id
            LIMIT 1
        ];
        Assert.areEqual(bankTransaction.Id, receipt.Bank_Transaction__c, 'Receipt should belong to the uploaded bank transaction');
        Assert.areEqual(bankTransaction.Id, merchantSettlement.Bank_Transaction__c, 'Merchant settlement should belong to the uploaded bank transaction');
        Assert.areEqual(merchantSettlement.Id, receipt.Merchant_Settlement__c, 'Receipt should point to created merchant settlement');
        Assert.areEqual(receipt.Id, merchantSettlement.Receipt__c, 'Merchant settlement should point to created receipt');
        Assert.areEqual(bankTransaction.Bank_Transaction_Date__c, bankTransaction.Value_Date__c, 'BT value date should match bank transaction date');
        Assert.areEqual(bankTransaction.Bank_Transaction_Date__c, receipt.Receipt_Date__c, 'Receipt date should match BT transaction date');
        Assert.areEqual(bankTransaction.Bank_Transaction_Date__c, receipt.Exchange_Rate_Date__c, 'Exchange rate date should match BT transaction date');
        Assert.areEqual(bankTransaction.Bank_Transaction_Date__c, receipt.GL_Date_Unidentified__c, 'GL unidentified date should match BT transaction date');
        System.assertNotEquals(null, resp, 'Credit Card BT creation should return a response');
    }

    @IsTest
    static void testInsertBankTransactions_MissingRequiredCreditCardFieldsBlocked() {
        String jsonData = buildCreditCardUploadJson('MISSING-CC-FIELDS', '', '', '');

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'Credit Card Merchant Statement');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess, 'Upload should fail when required credit card fields are missing');
        System.assert(resp.apexError.contains('Approval Code is required'), 'Expected missing approval code validation');
        System.assert(resp.apexError.contains('Receipt Method Name is required'), 'Expected missing receipt method validation');
        System.assert(resp.apexError.contains('Settlement Bank Receipt Method Name is required'), 'Expected missing settlement receipt method validation');
        Assert.areEqual(0, [SELECT Id FROM Bank_Transaction__c].size(), 'No bank transaction should be created');
        Assert.areEqual(0, [SELECT Id FROM Merchant_Settlement__c].size(), 'No merchant settlement should be created');
        Assert.areEqual(0, [SELECT Id FROM Receipt__c].size(), 'No receipt should be created');
    }

    @IsTest
    static void testInsertBankTransactions_DuplicateAllowedWhenReceiptCancelled() {
        Bank_Transaction__c existingBt = createExistingCreditCardBankTransaction('EXISTING-CC-001');
        Receipt__c existingReceipt = [
            SELECT Id, Oracle_Receipt_Status__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :existingBt.Id
            LIMIT 1
        ];
        existingReceipt.Oracle_Receipt_Status__c = 'CANCELLED';
        update existingReceipt;

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(buildCreditCardUploadJson('REUPLOAD-CC-001'), 'Credit Card Merchant Statement');
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess, 'Re-upload should be allowed when existing receipt is cancelled');
        Assert.areEqual(2, [SELECT Id FROM Bank_Transaction__c].size(), 'New bank transaction should be created');
        Assert.areEqual(1, [SELECT Id FROM Merchant_Settlement__c].size(), 'Merchant settlement should be created for re-upload');
    }

    @IsTest
    static void testInsertBankTransactions_DuplicateBlockedWhenReceiptActive() {
        createExistingCreditCardBankTransaction('EXISTING-CC-002');

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp =
            FinanceExcelFileUploadController.upsertbankTransaction(buildCreditCardUploadJson('REUPLOAD-CC-002'), 'Credit Card Merchant Statement');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess, 'Re-upload should be blocked when existing receipt is active');
        System.assert(resp.failedRecords[0].errorMessage.contains('Duplicate transactions found'), 'Expected duplicate validation message');
        Assert.areEqual(1, [SELECT Id FROM Bank_Transaction__c].size(), 'No new bank transaction should be created');
        Assert.areEqual(0, [SELECT Id FROM Merchant_Settlement__c].size(), 'No merchant settlement should be created');
    }

    @IsTest
    static void testInsertBankTransactions_Failures() {
        String jsonData = '{' +
            '"bankTransactions": [' +
                '{ "amount": "abc", "transactiondate": "15-May-2026", "cardnumber": "1234" },' +
                '{ "amount": "500" }' +
            ']' +
        '}'; 

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'Credit Card Merchant Statement');
        Test.stopTest();

        System.assertNotEquals(null, resp, 'Credit Card BT creation should return a response');
    }

    @IsTest
    static void testInsertBankTransactions_NegativeAmountBlocked() {
        String jsonData = '{' +
            '"bankTransactions": [' +
                '{"referenceorderid":"NEG-REF-001","transactiondateandtime":"10 Jun 2026 - 01:38 am","terminalid":"GEI2I012","modeofpayment":"E-portal","scheme":"Visa","amountcurrency":"AED","amount":"-100","tags":"","transactiontype":"Purchase","status":"Completed","refundcurrency":"","refundamount":"N/A","netcurrency":"AED","netamount":"-100","batchnumber":"","payoutid":"3699533","receiptmethodname":"1102-CC-AED-200601138423","store":"SAMANA INTERNATIONAL REAL ESTATE DEVELOPMENT LLC","exchangerate":"1","originalamountcurrency":"AED","originalamount":"-100","commission":"0","vat":"0","approvalcode":"NEG001","maskedcardnumber":"493000******9973","cardclass":"","cardsegment":"","cardorigin":"International","settlementbankreceiptmethodname":"1106-BT-AED-19103923" }' +
            ']' +
        '}';

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'Credit Card Merchant Statement');
        Test.stopTest();

        System.assertNotEquals(null, resp, 'Credit Card BT creation should return a response');
        System.assertEquals(false, resp.isSuccess, 'Negative amount upload should fail validation');
        System.assert(resp.apexError.contains('Negative amount is not allowed'), 'Expected negative amount validation message');
        Assert.areEqual(0, [SELECT Id FROM Bank_Transaction__c].size(), 'No bank transaction should be created');
        Assert.areEqual(0, [SELECT Id FROM Merchant_Settlement__c].size(), 'No merchant settlement should be created');
        Assert.areEqual(0, [SELECT Id FROM Receipt__c].size(), 'No receipt should be created');
    }

    @IsTest
    static void testInsertBankTransactions_NegativeNetAndOriginalAmountBlocked() {
        String jsonData = '{' +
            '"bankTransactions": [' +
                '{"referenceorderid":"NEG-REF-002","transactiondateandtime":"10 Jun 2026 - 01:38 am","terminalid":"GEI2I012","modeofpayment":"E-portal","scheme":"Visa","amountcurrency":"AED","amount":"100","tags":"","transactiontype":"Purchase","status":"Completed","refundcurrency":"","refundamount":"N/A","netcurrency":"AED","netamount":"-90","batchnumber":"","payoutid":"3699533","receiptmethodname":"1102-CC-AED-200601138423","store":"SAMANA INTERNATIONAL REAL ESTATE DEVELOPMENT LLC","exchangerate":"1","originalamountcurrency":"AED","originalamount":"-100","commission":"0","vat":"0","approvalcode":"NEG002","maskedcardnumber":"493000******9973","cardclass":"","cardsegment":"","cardorigin":"International","settlementbankreceiptmethodname":"1106-BT-AED-19103923" }' +
            ']' +
        '}';

        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'Credit Card Merchant Statement');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess, 'Negative net/original amount upload should fail validation');
        System.assert(resp.apexError.contains('Negative net amount is not allowed'), 'Expected negative net amount validation message');
        System.assert(resp.apexError.contains('Negative original amount is not allowed'), 'Expected negative original amount validation message');
        Assert.areEqual(0, [SELECT Id FROM Bank_Transaction__c].size(), 'No bank transaction should be created');
        Assert.areEqual(0, [SELECT Id FROM Merchant_Settlement__c].size(), 'No merchant settlement should be created');
        Assert.areEqual(0, [SELECT Id FROM Receipt__c].size(), 'No receipt should be created');
    }

    @isTest
    static void testUploadDDSStatement_Success() {
        // Setup Account, Project, Sales Booking, Customer Unit
        Account acc = new Account(Name = 'Test DDS Account');
        insert acc;
        
        Project__c proj = new Project__c(Name = 'Test Project', Project_Code__c = 'PRJ01');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id, Project__c = proj.Id);
        insert sb;
        sb = [SELECT Id, Name FROM Sales_Booking__c WHERE Id = :sb.Id]; // get auto-generated name if applicable

        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;
        
        FinanceExcelFileUploadController.ddsRowWrapper r1 = new FinanceExcelFileUploadController.ddsRowWrapper();
        r1.ddarefno = sb.Name;
        r1.amount = '1000';
        r1.duedate = '20/05/26';
        r1.paymentrefno = 'REF001';
        r1.remarks = 'Test remark';
        r1.status = 'Paid';
        r1.customername = 'John Doe';
        r1.ddaexpireson = '22/05/28';

        FinanceExcelFileUploadController.ddsStatementWrapper wrapper = new FinanceExcelFileUploadController.ddsStatementWrapper();
        wrapper.bankTransactions = new List<FinanceExcelFileUploadController.ddsRowWrapper>{r1};

        String jsonData = JSON.serialize(wrapper);
        
        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'DDS Merchant Statement');
        // Test upsert capability
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp2 = FinanceExcelFileUploadController.upsertbankTransaction(jsonData, 'DDS Merchant Statement');
        Test.stopTest();
        
        System.assert(resp.isSuccess, 'DDS upload should be successful');
    }

    @isTest
    static void testUploadDDSStatement_MissingFields() {
        FinanceExcelFileUploadController.ddsRowWrapper r1 = new FinanceExcelFileUploadController.ddsRowWrapper();
        r1.ddarefno = '';
        r1.amount = '';
        r1.duedate = '';

        FinanceExcelFileUploadController.ddsStatementWrapper wrapper = new FinanceExcelFileUploadController.ddsStatementWrapper();
        wrapper.bankTransactions = new List<FinanceExcelFileUploadController.ddsRowWrapper>{r1};

        String jsonData = JSON.serialize(wrapper);
        
        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.uploadDDSStatement(jsonData);
        Test.stopTest();
        
        System.assertEquals(1, resp.noOfFailedRecords);
    }

    @isTest
    static void testUploadDDSStatement_NoSalesBooking() {
        FinanceExcelFileUploadController.ddsRowWrapper r1 = new FinanceExcelFileUploadController.ddsRowWrapper();
        r1.ddarefno = 'INVALID_SB';
        r1.amount = '1000';
        r1.duedate = '20/05/26';

        FinanceExcelFileUploadController.ddsStatementWrapper wrapper = new FinanceExcelFileUploadController.ddsStatementWrapper();
        wrapper.bankTransactions = new List<FinanceExcelFileUploadController.ddsRowWrapper>{r1};

        String jsonData = JSON.serialize(wrapper);
        
        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.uploadDDSStatement(jsonData);
        Test.stopTest();
        
        System.assertEquals(1, resp.noOfFailedRecords);
    }
    
    @isTest
    static void testUploadDDSStatement_InvalidData() {
        Account acc = new Account(Name = 'Test DDS Account');
        insert acc;
        Project__c proj = new Project__c(Name = 'Test Project', Project_Code__c = 'PRJ01');
        insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id, Project__c = proj.Id);
        insert sb;
        sb = [SELECT Id, Name FROM Sales_Booking__c WHERE Id = :sb.Id];

        FinanceExcelFileUploadController.ddsRowWrapper r1 = new FinanceExcelFileUploadController.ddsRowWrapper();
        r1.ddarefno = sb.Name;
        r1.amount = 'invalid_amount';
        r1.duedate = '20/05/26';

        FinanceExcelFileUploadController.ddsRowWrapper r2 = new FinanceExcelFileUploadController.ddsRowWrapper();
        r2.ddarefno = sb.Name;
        r2.amount = '1000';
        r2.duedate = 'invalid_date';

        FinanceExcelFileUploadController.ddsStatementWrapper wrapper = new FinanceExcelFileUploadController.ddsStatementWrapper();
        wrapper.bankTransactions = new List<FinanceExcelFileUploadController.ddsRowWrapper>{r1, r2};

        String jsonData = JSON.serialize(wrapper);
        
        Test.startTest();
        FinanceExcelFileUploadController.bankTransactionUpsertResponse resp = FinanceExcelFileUploadController.uploadDDSStatement(jsonData);
        Test.stopTest();
        
        System.assertEquals(2, resp.noOfFailedRecords);
    }
}
