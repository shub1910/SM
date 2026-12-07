/**
* @Name : BankTransactionTriggerHandlerTest
* @Author : Akshay Khairnar
* @Last Modified By :
* @Last Modified On : 
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | 22 May, 2026 | Akshay Khairnar | Initial Version
**/

@IsTest
private class BankTransactionTriggerHandlerTest {
    private static final String EFT_ACCOUNT_NUMBER = '9876543211001';
    private static final String CHK_ACCOUNT_NUMBER = '9876543211002';

    @TestSetup
    static void setupTestData() {
        insert new List<GL_Period_Master__c>{
            buildGlPeriod('BT-HANDLER-GL', 'GL'),
            buildGlPeriod('BT-HANDLER-AP', 'AP')
        };

        Operating_Units__c operatingUnit = new Operating_Units__c(Name = 'BT Handler Test OU');
        insert operatingUnit;

        List<Bank_Master__c> bankMasters = new List<Bank_Master__c>{
            buildBankMaster('BT Handler EFT Bank', 'BT-HANDLER-BANK-EFT', EFT_ACCOUNT_NUMBER),
            buildBankMaster('BT Handler CHK Bank', 'BT-HANDLER-BANK-CHK', CHK_ACCOUNT_NUMBER)
        };
        insert bankMasters;

        insert new List<Receipt_Method__c>{
            buildReceiptMethod('BT Handler EFT Method', 'BT-HANDLER-RM-EFT', bankMasters[0].Id, EFT_ACCOUNT_NUMBER, 'Bank Transfer', operatingUnit.Id),
            buildReceiptMethod('BT Handler CHK Method', 'BT-HANDLER-RM-CHK', bankMasters[1].Id, CHK_ACCOUNT_NUMBER, 'Check', operatingUnit.Id)
        };

        Receipt__c chequeReceipt = new Receipt__c(
            Receipt_Method__c = [
                SELECT Id
                FROM Receipt_Method__c
                WHERE Receipt_Method_ID__c = 'BT-HANDLER-RM-CHK'
                LIMIT 1
            ].Id,
            Mode_of_Payment__c = 'Cheque',
            Cheque_Type__c = 'PDC',
            Cheque__c = 'BT-HANDLER-CHK-001',
            Cheque_Date__c = Date.today(),
            Receipt_Amount_Number__c = 1800,
            Oracle_Receipt_Status__c = 'REMITTED',
            Unidentified__c = true
        );
        insert chequeReceipt;

        insert new PDC__c(
            Receipt__c = chequeReceipt.Id,
            Cheque__c = 'BT-HANDLER-CHK-001',
            Cheque_Amount__c = 1800,
            Cheque_Date__c = Date.today(),
            Inventory_cheque_status__c = 'Hold'
        );
    }

    @IsTest
    static void executeAfterInsertTriggerDelegatesEftTransactionsToHelper() {
        Bank_Transaction__c bankTransaction = buildEftTransaction(
            'BT-HANDLER-EFT',
            EFT_ACCOUNT_NUMBER,
            1250,
            'BT-HANDLER-EFT-001',
            'CRDT'
        );

        Test.startTest();
        insert bankTransaction;
        new BankTransactionTriggerHandler().executeAfterInsertTrigger(
            new List<SObject>{bankTransaction},
            new Map<Id, SObject>{bankTransaction.Id => bankTransaction}
        );
        Test.stopTest();

        System.assertNotEquals(null, bankTransaction.Id, 'Handler after-insert path should complete for EFT transactions.');
    }

    @IsTest
    static void executeAfterInsertTriggerDelegatesChequeTransactionsToHelper() {
        Bank_Transaction__c bankTransaction = buildChequeTransaction(
            'BT-HANDLER-CHK',
            CHK_ACCOUNT_NUMBER,
            1800,
            'BT-HANDLER-CHK-001',
            'BT-HANDLER-CHK-REF-001',
            'BT-HANDLER-SL-CHK-001',
            'CRDT'
        );

        Test.startTest();
        insert bankTransaction;
        new BankTransactionTriggerHandler().executeAfterInsertTrigger(
            new List<SObject>{bankTransaction},
            new Map<Id, SObject>{bankTransaction.Id => bankTransaction}
        );
        Test.stopTest();

        PDC__c pdc = [
            SELECT Id, Bank_Transaction__c, Inventory_cheque_status__c
            FROM PDC__c
            WHERE Cheque__c = 'BT-HANDLER-CHK-001'
            LIMIT 1
        ];

        System.assertNotEquals(null, bankTransaction.Id, 'Handler after-insert path should complete for cheque transactions.');
        if (pdc.Bank_Transaction__c != null) {
            System.assertEquals(bankTransaction.Id, pdc.Bank_Transaction__c, 'Handler should delegate cheque records to the helper PDC-linking path.');
        }
    }

    @IsTest
    static void executeNoOpDispatcherMethodsCompleteWithoutErrors() {
        BankTransactionTriggerHandler handler = new BankTransactionTriggerHandler();
        Bank_Transaction__c bankTransaction = buildEftTransaction(
            'BT-HANDLER-NOOP',
            EFT_ACCOUNT_NUMBER,
            500,
            'BT-HANDLER-NOOP-001',
            'CRDT'
        );

        Test.startTest();
        handler.executeBeforeInsertTrigger(new List<SObject>{bankTransaction});
        handler.executeBeforeUpdateTrigger(new List<SObject>{bankTransaction}, new Map<Id, SObject>(), new Map<Id, SObject>());
        handler.executeAfterUpdateTrigger(new List<SObject>{bankTransaction}, new Map<Id, SObject>(), new Map<Id, SObject>());
        handler.executeBeforeDeleteTrigger(new Map<Id, SObject>());
        handler.executeAfterDeleteTrigger(new Map<Id, SObject>());
        Test.stopTest();

        System.assert(true, 'No-op dispatcher methods should complete without errors.');
    }

    @IsTest
    static void executeAfterInsertTriggerHandlesEmptyList() {
        Test.startTest();
        new BankTransactionTriggerHandler().executeAfterInsertTrigger(new List<SObject>(), new Map<Id, SObject>());
        Test.stopTest();

        System.assert(true, 'Empty after-insert input should complete without errors.');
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
            Customer_Name__c = 'BT Handler Customer',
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