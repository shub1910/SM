@isTest
public class BankTransactionConvertControllerTest {
    private static final String BANK_ACCOUNT_EXISTING = '900001';
    private static final String BANK_ACCOUNT_MANUAL = '900002';
    private static final String BANK_ACCOUNT_CREATE = '900003';

    @TestSetup
    static void setupData() {
        insert new List<GL_Period_Master__c>{
            buildGlPeriod('BT-CONVERT-GL', 'GL'),
            buildGlPeriod('BT-CONVERT-AP', 'AP')
        };

        Operating_Units__c operatingUnit = new Operating_Units__c(Name = 'BT Convert Test OU');
        insert operatingUnit;

        insert new List<Bank_Master__c>{
            buildBankMaster('QA Existing Bank Master', 'QA-FUSION-900001', BANK_ACCOUNT_EXISTING),
            buildBankMaster('QA Manual Bank Master', 'QA-FUSION-900002', BANK_ACCOUNT_MANUAL),
            buildBankMaster('QA Create Bank Master', 'QA-FUSION-900003', BANK_ACCOUNT_CREATE)
        };

        Map<String, Bank_Master__c> bankMasterByAccount = new Map<String, Bank_Master__c>();
        Set<String> bankAccountNumbers = new Set<String>{
            BANK_ACCOUNT_EXISTING,
            BANK_ACCOUNT_MANUAL,
            BANK_ACCOUNT_CREATE
        };
        for (Bank_Master__c bankMaster : [
            SELECT Id, Account__c
            FROM Bank_Master__c
            WHERE Account__c IN :bankAccountNumbers
        ]) {
            bankMasterByAccount.put(bankMaster.Account__c, bankMaster);
        }

        insert new List<Receipt_Method__c>{
            buildReceiptMethod('QA Existing RM', BANK_ACCOUNT_EXISTING, bankMasterByAccount.get(BANK_ACCOUNT_EXISTING).Id, operatingUnit.Id),
            buildReceiptMethod('QA Manual RM', BANK_ACCOUNT_MANUAL, bankMasterByAccount.get(BANK_ACCOUNT_MANUAL).Id, operatingUnit.Id),
            buildReceiptMethod('QA Create RM', BANK_ACCOUNT_CREATE, bankMasterByAccount.get(BANK_ACCOUNT_CREATE).Id, operatingUnit.Id)
        };

        try {
            ReceiptTriggerHelper.skipPdcCreation = true;
            insert new List<Receipt__c>{
                buildRemittedReceipt('000101', 1010, BANK_ACCOUNT_EXISTING),
                buildRemittedReceipt('000202', 2020, BANK_ACCOUNT_MANUAL)
            };
        } finally {
            ReceiptTriggerHelper.skipPdcCreation = false;
        }

        Map<String, Receipt__c> receiptByCheque = new Map<String, Receipt__c>();
        for (Receipt__c receipt : [
            SELECT Id, Cheque__c
            FROM Receipt__c
            WHERE Cheque__c IN ('000101', '000202')
        ]) {
            receiptByCheque.put(receipt.Cheque__c, receipt);
        }

        insert new List<PDC__c>{
            buildPdc('000101', 1010, receiptByCheque.get('000101').Id),
            buildPdc('000202', 2020, receiptByCheque.get('000202').Id)
        };

        insert new List<Bank_Transaction__c>{
            buildBankTransaction('101', 1010, BANK_ACCOUNT_EXISTING),
            buildBankTransaction('202', 2020, BANK_ACCOUNT_MANUAL),
            buildBankTransaction('404', 4040, BANK_ACCOUNT_CREATE),
            new Bank_Transaction__c(TRX_TYPE__c = 'OriginalType')
        };
    }

    @isTest
    static void testConvertTransactionUpdatesTypeAndDdsMode() {
        Bank_Transaction__c bt = [
            SELECT Id
            FROM Bank_Transaction__c
            WHERE TRX_TYPE__c = 'OriginalType'
            LIMIT 1
        ];

        Test.startTest();
        BankTransactionConvertController.convertTransaction(bt.Id, 'NewType', true);
        Test.stopTest();

        Bank_Transaction__c updatedBt = [
            SELECT TRX_TYPE__c, Mode__c
            FROM Bank_Transaction__c
            WHERE Id = :bt.Id
        ];
        System.assertEquals('NewType', updatedBt.TRX_TYPE__c, 'Trx Type should be updated');
        System.assertEquals('DDS', updatedBt.Mode__c, 'Mode should be updated to DDS');
    }

    @isTest
    static void testCheckMatchingPdcFindsExistingPdc() {
        String bankAccount = '910101';
        Operating_Units__c operatingUnit = [
            SELECT Id
            FROM Operating_Units__c
            WHERE Name = 'BT Convert Test OU'
            LIMIT 1
        ];
        Bank_Master__c bankMaster = buildBankMaster('QA Existing Match Bank Master', 'QA-FUSION-910101', bankAccount);
        insert bankMaster;
        insert buildReceiptMethod('QA Existing Match RM', bankAccount, bankMaster.Id, operatingUnit.Id);

        Receipt__c receipt = buildRemittedReceipt('000111', 1110, bankAccount);
        try {
            ReceiptTriggerHelper.skipPdcCreation = true;
            insert receipt;
        } finally {
            ReceiptTriggerHelper.skipPdcCreation = false;
        }

        Bank_Transaction__c bt = buildBankTransaction('111', 1110, bankAccount);
        insert bt;
        PDC__c pdc = buildPdc('000111', 1110, receipt.Id);
        pdc.Bank_Transaction__c = bt.Id;
        insert pdc;

        Test.startTest();
        BankTransactionConvertController.PdcCheckResult result =
            BankTransactionConvertController.checkMatchingPdc(bt.Id);
        Test.stopTest();

        System.assertEquals(true, result.pdcExists, 'Existing matching PDC should be found');
        System.assertNotEquals(null, result.pdcId, 'Matching PDC Id should be returned');
    }

    @isTest
    static void testCheckMatchingPdcReturnsFallbackWhenNoMatch() {
        Bank_Transaction__c bt = getBankTransaction('404');

        Test.startTest();
        BankTransactionConvertController.PdcCheckResult result =
            BankTransactionConvertController.checkMatchingPdc(bt.Id);
        Test.stopTest();

        System.assertEquals(false, result.pdcExists, 'No matching PDC should be found');
        System.assertEquals(null, result.pdcId, 'PDC Id should be blank when no match exists');
    }

    @isTest
    static void testCheckMatchingPdcExceptionForNullId() {
        Test.startTest();
        try {
            BankTransactionConvertController.checkMatchingPdc(null);
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Expected AuraHandledException');
        }
        Test.stopTest();
    }

    @isTest
    static void testConvertTransactionLinksManuallySelectedPdc() {
        Bank_Transaction__c bt = getBankTransaction('202');
        PDC__c selectedPdc = [
            SELECT Id, Receipt__c
            FROM PDC__c
            WHERE Cheque__c = '000202'
            LIMIT 1
        ];

        Test.startTest();
        BankTransactionConvertController.convertTransaction(bt.Id, 'CHK', false, selectedPdc.Id);
        Test.stopTest();

        PDC__c linkedPdc = [
            SELECT Bank_Transaction__c, Inventory_cheque_status__c, GL_Date__c, Receipt__c,
                   Converted_to_CDC__c, Converted_Date__c, Remarks__c
            FROM PDC__c
            WHERE Id = :selectedPdc.Id
        ];
        Receipt__c linkedReceipt = [
            SELECT GL_Date__c, Oracle_Receipt_Status__c, Approval_Status__c, Receipt_Date__c,
                   Cheque_Type__c, Oracle_Receipt_Clear_Date__c, Remarks__c
            FROM Receipt__c
            WHERE Id = :selectedPdc.Receipt__c
        ];

        System.assertEquals(bt.Id, linkedPdc.Bank_Transaction__c, 'Selected PDC should be linked to BT');
        System.assertEquals('Cleared and Posted', linkedPdc.Inventory_cheque_status__c, 'PDC should be cleared');
        System.assertEquals(bt.Value_Date__c, linkedPdc.GL_Date__c, 'PDC GL Date should come from BT');
        System.assertEquals(true, linkedPdc.Converted_to_CDC__c, 'PDC should be converted to CDC');
        System.assertEquals(Date.today(), linkedPdc.Converted_Date__c, 'PDC converted date should be today');
        System.assertEquals('QA test bank transaction', linkedPdc.Remarks__c, 'PDC remarks should come from BT addenda');
        System.assertEquals(bt.Value_Date__c, linkedReceipt.GL_Date__c, 'Receipt GL Date should come from BT');
        System.assertEquals('CLEARED', linkedReceipt.Oracle_Receipt_Status__c, 'Receipt should be cleared');
        System.assertEquals('Auto Approved', linkedReceipt.Approval_Status__c, 'Receipt should be auto approved');
        System.assertEquals(bt.Value_Date__c, linkedReceipt.Receipt_Date__c, 'Receipt date should come from BT');
        System.assertEquals('CDC', linkedReceipt.Cheque_Type__c, 'Receipt cheque type should be CDC');
        System.assertEquals(Date.today(), linkedReceipt.Oracle_Receipt_Clear_Date__c, 'Receipt clear date should be today');
        System.assertEquals('QA test bank transaction', linkedReceipt.Remarks__c, 'Receipt remarks should come from BT addenda');
    }

    @isTest
    static void testConvertTransactionRejectsClearedSelectedPdc() {
        Bank_Transaction__c bt = getBankTransaction('404');
        PDC__c clearedPdc = [
            SELECT Id
            FROM PDC__c
            WHERE Cheque__c = '000202'
            LIMIT 1
        ];
        clearedPdc.Inventory_cheque_status__c = 'Cleared and Posted';
        update clearedPdc;

        Test.startTest();
        try {
            BankTransactionConvertController.convertTransaction(bt.Id, 'CHK', false, clearedPdc.Id);
            System.assert(false, 'Cleared PDC should not be linked');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Expected AuraHandledException');
        }
        Test.stopTest();

        PDC__c pdcAfterConvert = [
            SELECT Bank_Transaction__c, Inventory_cheque_status__c
            FROM PDC__c
            WHERE Id = :clearedPdc.Id
        ];
        System.assertEquals(null, pdcAfterConvert.Bank_Transaction__c, 'Cleared PDC should remain unlinked');
        System.assertEquals('Cleared and Posted', pdcAfterConvert.Inventory_cheque_status__c, 'Cleared PDC status should not change');
    }

    @isTest
    static void testConvertTransactionRejectsPdcWithoutReceiptMethodName() {
        Bank_Transaction__c bt = getBankTransaction('404');
        Receipt__c receiptWithoutMethodName = buildRemittedReceipt('000808', 8080, BANK_ACCOUNT_CREATE);
        receiptWithoutMethodName.Receipt_Method_Name__c = null;
        try {
            ReceiptTriggerHelper.skipPdcCreation = true;
            insert receiptWithoutMethodName;
        } finally {
            ReceiptTriggerHelper.skipPdcCreation = false;
        }

        PDC__c pdc = buildPdc('000808', 8080, receiptWithoutMethodName.Id);
        insert pdc;

        Test.startTest();
        try {
            BankTransactionConvertController.convertTransaction(bt.Id, 'CHK', false, pdc.Id);
            System.assert(false, 'PDC without receipt method name should not be linked');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Expected AuraHandledException');
        }
        Test.stopTest();

        PDC__c pdcAfterConvert = [
            SELECT Bank_Transaction__c, Inventory_cheque_status__c
            FROM PDC__c
            WHERE Id = :pdc.Id
        ];
        System.assertEquals(null, pdcAfterConvert.Bank_Transaction__c, 'PDC should remain unlinked');
        System.assertEquals('Collected', pdcAfterConvert.Inventory_cheque_status__c, 'PDC status should not change');
    }

    @isTest
    static void testCreatePdcButtonCreatesReceiptOnlyAndLinksBankTransaction() {
        Bank_Transaction__c bt = getBankTransaction('404');
        Integer pdcCountBefore = [
            SELECT COUNT()
            FROM PDC__c
            WHERE Cheque__c = '000909'
        ];

        Test.startTest();
        BankTransactionConvertController.PdcCreateResult result =
            BankTransactionConvertController.createPdcFromBankTransaction(bt.Id, '909');
        Test.stopTest();

        Integer pdcCountAfter = [
            SELECT COUNT()
            FROM PDC__c
            WHERE Cheque__c = '000909'
        ];
        Bank_Transaction__c updatedBt = [
            SELECT Chq_Number__c
            FROM Bank_Transaction__c
            WHERE Id = :bt.Id
        ];
        Receipt__c receipt = [
            SELECT Bank_Transaction__c, Cheque__c, Receipt_Amount_Number__c, Oracle_Receipt_Status__c,
                   GL_Date__c, Description__c, Remarks__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bt.Id
            LIMIT 1
        ];

        System.assertEquals(true, result.created, 'Create response should be successful');
        System.assertEquals(null, result.pdcId, 'Create PDC button should not return a PDC in receipt-only flow');
        System.assertEquals(pdcCountBefore, pdcCountAfter, 'Create PDC button should not create PDC in receipt-only flow');
        System.assertEquals('909', updatedBt.Chq_Number__c, 'BT cheque number should be updated from user input');
        System.assertEquals(bt.Id, receipt.Bank_Transaction__c, 'Receipt should be linked to BT');
        System.assertEquals('000909', receipt.Cheque__c, 'Receipt cheque number should be padded user-entered cheque number');
        System.assertEquals(4040, receipt.Receipt_Amount_Number__c, 'Receipt amount should come from BT');
        System.assertEquals('CLEARED', receipt.Oracle_Receipt_Status__c, 'Receipt should be cleared immediately');
        System.assertEquals(bt.Value_Date__c, receipt.GL_Date__c, 'Receipt GL Date should come from BT');
        System.assertEquals('QA test bank transaction', receipt.Description__c, 'Receipt description should come from BT addenda');
        System.assertEquals('QA test bank transaction', receipt.Remarks__c, 'Receipt remarks should come from BT addenda');
    }

    @isTest
    static void testCreatePdcButtonCreatesReceiptWithEnteredChequeNumber() {
        Bank_Transaction__c bt = buildBankTransaction(null, 5050, BANK_ACCOUNT_CREATE);
        insert bt;

        Test.startTest();
        BankTransactionConvertController.PdcCreateResult result =
            BankTransactionConvertController.createPdcFromBankTransaction(bt.Id, '505');
        Test.stopTest();

        Bank_Transaction__c updatedBt = [
            SELECT Chq_Number__c
            FROM Bank_Transaction__c
            WHERE Id = :bt.Id
        ];
        Receipt__c receipt = [
            SELECT Bank_Transaction__c, Cheque__c, Receipt_Amount_Number__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bt.Id
            LIMIT 1
        ];

        System.assertEquals(true, result.created, 'Create response should be successful');
        System.assertEquals('505', updatedBt.Chq_Number__c, 'BT cheque number should be set from user input');
        System.assertEquals(bt.Id, receipt.Bank_Transaction__c, 'Receipt should be linked to BT');
        System.assertEquals('000505', receipt.Cheque__c, 'Receipt cheque number should be padded user-entered cheque number');
        System.assertEquals(5050, receipt.Receipt_Amount_Number__c, 'Receipt amount should come from BT');
    }

    @isTest
    static void testCreatePdcButtonRejectsMissingSourceFields() {
        Bank_Transaction__c bt = buildBankTransaction(null, 5050, BANK_ACCOUNT_CREATE);
        insert bt;

        Test.startTest();
        try {
            BankTransactionConvertController.createPdcFromBankTransaction(bt.Id);
            System.assert(false, 'Missing cheque number should stop receipt creation');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Expected AuraHandledException');
        }
        Test.stopTest();
    }

    @isTest
    static void testCreatePdcButtonRejectsMissingReceiptMethod() {
        Bank_Transaction__c bt = buildBankTransaction('606', 6060, '999999');
        insert bt;

        Test.startTest();
        try {
            BankTransactionConvertController.createPdcFromBankTransaction(bt.Id);
            System.assert(false, 'Missing receipt method should stop receipt creation');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Expected AuraHandledException');
        }
        Test.stopTest();
    }

    /*
    PDC creation helpers are parked in BankTransactionConvertController because the Create PDC
    button now creates only a Receipt. Keeping this test parked with that helper flow.
    @isTest
    static void testParkedPdcMappingAndReceiptCreationHelper() {
        Bank_Transaction__c bt = buildBankTransaction('707', 7070, BANK_ACCOUNT_CREATE);
        insert bt;
        User currentUser = [
            SELECT Id, Cashier__c, Finance_Team__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        PDC__c pdc = BankTransactionConvertController.mapUnlinkedPdcFromBankTransaction(bt, currentUser);
        insert pdc;

        Test.startTest();
        BankTransactionConvertController.createReceiptForPdc(bt, pdc);
        Test.stopTest();

        PDC__c linkedPdc = [
            SELECT Receipt__c, Cheque__c, Cheque_Amount__c, Remarks__c
            FROM PDC__c
            WHERE Id = :pdc.Id
        ];
        Receipt__c receipt = [
            SELECT Cheque__c, Receipt_Amount_Number__c, Oracle_Receipt_Status__c, Description__c, Remarks__c
            FROM Receipt__c
            WHERE Id = :linkedPdc.Receipt__c
        ];

        System.assertNotEquals(null, linkedPdc.Receipt__c, 'Helper should link receipt to parked PDC');
        System.assertEquals('000707', linkedPdc.Cheque__c, 'PDC cheque number should be padded');
        System.assertEquals(7070, linkedPdc.Cheque_Amount__c, 'PDC amount should come from BT');
        System.assertEquals('QA test bank transaction', linkedPdc.Remarks__c, 'PDC remarks should come from BT addenda');
        System.assertEquals('000707', receipt.Cheque__c, 'Receipt cheque should come from PDC');
        System.assertEquals(7070, receipt.Receipt_Amount_Number__c, 'Receipt amount should come from PDC');
        System.assertEquals('REMITTED', receipt.Oracle_Receipt_Status__c, 'Parked PDC receipt should be remitted');
        System.assertEquals('QA test bank transaction', receipt.Description__c, 'Receipt description should come from BT addenda');
        System.assertEquals('QA test bank transaction', receipt.Remarks__c, 'Receipt remarks should come from BT addenda');
    }
    */

    @isTest
    static void testConvertTransactionExceptionForNullId() {
        Test.startTest();
        try {
            BankTransactionConvertController.convertTransaction(null, 'NewType', false);
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Expected AuraHandledException');
        }
        Test.stopTest();
    }

    private static GL_Period_Master__c buildGlPeriod(String oraclePeriodId, String moduleName) {
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        glPeriod.Module__c = moduleName;
        glPeriod.Oracle_Period_Id__c = oraclePeriodId;
        glPeriod.PeriodStartDate__c = Date.today().addYears(-1);
        glPeriod.PeriodEndDate__c = Date.today().addYears(1);
        glPeriod.Status__c = 'Open';
        return glPeriod;
    }

    private static Bank_Master__c buildBankMaster(String name, String fusionBankAccountId, String accountNumber) {
        Bank_Master__c bankMaster = new Bank_Master__c();
        bankMaster.Name = name;
        bankMaster.FusionBankAccountID__c = fusionBankAccountId;
        bankMaster.Account_Name__c = name;
        bankMaster.Account__c = accountNumber;
        bankMaster.Account_Type__c = 'Current Account';
        bankMaster.Currency__c = 'AED';
        bankMaster.Active__c = true;
        bankMaster.Multicurrency__c = false;
        bankMaster.LegalEntity__c = 'Test Entity';
        return bankMaster;
    }

    private static Receipt_Method__c buildReceiptMethod(
        String name,
        String bankAccountNumber,
        Id bankMasterId,
        Id operatingUnitId
    ) {
        Receipt_Method__c receiptMethod = new Receipt_Method__c();
        receiptMethod.Name = name;
        receiptMethod.Receipt_Method_ID__c = name;
        receiptMethod.BankAccount__c = bankMasterId;
        receiptMethod.BankAccountNumber__c = bankAccountNumber;
        receiptMethod.Mode_Of_Payment__c = 'Check';
        receiptMethod.Business_Unit__c = operatingUnitId;
        return receiptMethod;
    }

    private static Receipt__c buildRemittedReceipt(String chequeNumber, Decimal amount, String bankAccountNumber) {
        Receipt_Method__c receiptMethod = [
            SELECT Id, Name, Business_Unit__c
            FROM Receipt_Method__c
            WHERE BankAccountNumber__c = :bankAccountNumber
            LIMIT 1
        ];

        Receipt__c receipt = new Receipt__c();
        receipt.Receipt_Date__c = Date.today();
        receipt.Mode_Of_Payment__c = 'Cheque';
        receipt.Cheque__c = chequeNumber;
        receipt.Cheque_Type__c = 'PDC';
        receipt.Currency__c = 'AED';
        receipt.Receipt_Category__c = 'Installment';
        receipt.Exchange_Rate_Type__c = 'User';
        receipt.Exchange_Rate__c = 1;
        receipt.Receipt_Amount_Number__c = amount;
        receipt.Cheque_Date__c = Date.today();
        receipt.Bank_Name__c = 'QA Bank';
        receipt.Customer_Bank_Name__c = 'Emirates NBD';
        receipt.Third_Party_Cheque__c = 'No';
        receipt.Pay_Against__c = 'Installment';
        receipt.Oracle_Receipt_Status__c = 'REMITTED';
        receipt.Approval_Status__c = 'Auto Approved';
        receipt.Receipt_Method__c = receiptMethod.Id;
        receipt.Receipt_Method_Name__c = receiptMethod.Name;
        receipt.Operating_Unit__c = receiptMethod.Business_Unit__c;
        return receipt;
    }

    private static PDC__c buildPdc(String chequeNumber, Decimal amount, Id receiptId) {
        PDC__c pdc = new PDC__c();
        pdc.Cheque__c = chequeNumber;
        pdc.Cheque_Amount__c = amount;
        pdc.Cheque_Date__c = Date.today();
        pdc.Deposit_Date__c = Date.today();
        pdc.Inventory_cheque_status__c = 'Collected';
        pdc.Bank_Name__c = 'QA Bank';
        pdc.Customer_Bank_Name__c = 'Emirates NBD';
        pdc.Third_Party_Cheque__c = 'No';
        pdc.Pay_Against__c = 'Installment';
        pdc.Cheque_Type__c = 'PDC';
        pdc.Receipt__c = receiptId;
        return pdc;
    }

    private static Bank_Transaction__c buildBankTransaction(
        String chequeNumber,
        Decimal amount,
        String bankAccountNumber
    ) {
        Bank_Transaction__c bt = new Bank_Transaction__c();
        bt.Transaction_Type__c = 'MT940 Transactions';
        bt.Flow_Indicator__c = 'CRDT';
        bt.TRX_TYPE__c = null;
        bt.Chq_Number__c = chequeNumber;
        bt.Amount__c = amount;
        bt.Bank_Account_Number__c = bankAccountNumber;
        bt.Value_Date__c = Date.today();
        bt.Bank_Name__c = 'QA Bank';
        bt.Customer_Bank_Name__c = 'Emirates NBD';
        bt.Third_Party_Cheque__c = 'No';
        bt.Pay_Against__c = 'Installment';
        bt.CURRENCY_CODE__c = 'AED';
        bt.EXCHANGE_RATE__c = 1;
        bt.ADDENDA_TXT__c = 'QA test bank transaction';
        return bt;
    }

    private static Bank_Transaction__c getBankTransaction(String chequeNumber) {
        return [
            SELECT Id, Value_Date__c
            FROM Bank_Transaction__c
            WHERE Chq_Number__c = :chequeNumber
            LIMIT 1
        ];
    }
}
