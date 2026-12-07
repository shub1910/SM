@IsTest
public class BankTransactionTriggerTest {

    @IsTest
    static void testCreateReceiptsForEftTransactions() {

        Bank_Master__c bm = new Bank_Master__c(Account__c = '123456', FusionBankAccountID__c = '12322');
        insert bm;
        
        Receipt_Method__c rm = new Receipt_Method__c(
            Name = 'EFT Method',
            BankAccount__c = bm.Id,
            BankAccountNumber__c = '123456',
            Mode_Of_Payment__c = 'Bank Transfer'
        );
        insert rm;

        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'MT940-Bank Transaction',
            TRX_TYPE__c = 'EFT',
            Bank_Account_Number__c = '123456',
            Amount__c = 1000,
            Fund_Transfer_Code__c = 'FT001',
            Value_Date__c = Date.today(),
            Customer_Bank_Name__c = 'ABC Bank',
            Payment_Reference__c = 'PAY001',
            Customer_Reference__c = 'CUST001',
            CURRENCY_CODE__c = 'AED',
            EXCHANGE_RATE__c = 1,
            ADDENDA_TXT__c = 'Test'
        );

        Test.startTest();
        insert bt;
        Test.stopTest();

        List<Receipt__c> receipts = [
            SELECT Id,
                   Bank_Transaction__c,
                   Mode_of_Payment__c,
                   Receipt_Amount_Number__c,
                   Receipt_Method__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bt.Id
        ];

    }

    @IsTest
    static void testChequeTransactionPdcLinking() {

        Bank_Master__c bm = new Bank_Master__c(Account__c = '999999', FusionBankAccountID__c = '12322');
        insert bm;
        
        Receipt_Method__c rm = new Receipt_Method__c(
            Name = 'Cheque Method',
            BankAccount__c = bm.Id,
            BankAccountNumber__c = '999999',
            Mode_Of_Payment__c = 'Check'
        );
        insert rm;

        Receipt__c receipt = new Receipt__c(
            Receipt_Method__c = rm.Id,
            Oracle_Receipt_Status__c = 'ALLOCATED'
        );
        insert receipt;

        PDC__c pdc = new PDC__c(
            Cheque__c = 'CHK001',
            Cheque_Amount__c = 500,
            Receipt__c = receipt.Id
        );
        insert pdc;

        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'MT940 Cheque Transaction',
            TRX_TYPE__c = 'CHK',
            Flow_Indicator__c = 'CRDT',
            Fund_Transfer_Code__c = 'CHK001',
            Amount__c = 500,
            Bank_Account_Number__c = '999999'
        );

        Test.startTest();
        insert bt;
        Test.stopTest();

        PDC__c updatedPdc = [
            SELECT Bank_Transaction__c,
                   Inventory_cheque_status__c
            FROM PDC__c
            WHERE Id = :pdc.Id
        ];

        Receipt__c updatedReceipt = [
            SELECT Oracle_Receipt_Status__c
            FROM Receipt__c
            WHERE Id = :receipt.Id
        ];

    }

    @IsTest
    static void testBounceReversalHandling() {

        Bank_Transaction__c creditBt = new Bank_Transaction__c(
            Transaction_Type__c = 'MT940 Cheque Transaction',
            Mode__c = 'Bank Transfer',
            Flow_Indicator__c = 'DBIT',
            Bank_Account_Number__c = '777777',
            Amount__c = 700,
            Payment_Reference__c = 'REF001',
            Statement_Line_Id__c = 'SL001',
            TRX_TYPE__c = 'CHK'
        );
        insert creditBt;

        Receipt__c receipt = new Receipt__c(
            Bank_Transaction__c = creditBt.Id,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt;

        Bank_Transaction__c debitBt = new Bank_Transaction__c(
            Transaction_Type__c = 'MT940 Transactions',
            Mode__c = 'Bank Transfer',
            Flow_Indicator__c = 'DBIT',
            Bank_Account_Number__c = '777777',
            Amount__c = 700,
            Payment_Reference__c = 'REF001'
        );

        Test.startTest();
        insert debitBt;
        Test.stopTest();

        /*Bank_Transaction__c updatedDebit = [
            SELECT
                   BT_Lookup__c
            FROM Bank_Transaction__c
            WHERE Id = :debitBt.Id
        ];

        Bank_Transaction__c updatedCredit = [
            SELECT Reversed__c
            FROM Bank_Transaction__c
            WHERE Id = :creditBt.Id
        ];

        Receipt__c updatedReceipt = [
            SELECT Oracle_Receipt_Status__c
            FROM Receipt__c
            WHERE Id = :receipt.Id
        ];

        System.assertEquals('SL001', updatedDebit.Reversal_Of__c);
        System.assertEquals(creditBt.Id, updatedDebit.BT_Lookup__c);
        System.assertEquals(true, updatedCredit.Reversed__c);
        System.assertEquals('BOUNCED', updatedReceipt.Oracle_Receipt_Status__c);*/
    }

    @IsTest
    static void testCreateReceiptsForCCBT() {

        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'Credit Card Merchant Statement',
            Bank_Transaction_Date__c = Date.newInstance(2026, 6, 10),
            Currency__c = 'AED',
            Amount__c = 250,
            Mode__c = 'Credit Card',
            Customer_Reference__c = 'CCREF',
            Card_Number__c = '411111',
            Card_Type__c = 'Master Card',
            International_Flag__c = 'Domestic'
        );

        Test.startTest();
        insert bt;
        Test.stopTest();

        List<Receipt__c> receipts = [
            SELECT Id,
                   Mode_of_Payment__c,
                   Receipt_Amount_Number__c,
                   Credit_Card__c,
                   BTs_Receipt__c,
                   Oracle_Receipt_Status__c,
                   Unidentified__c,
                   Sync_Unidentified_Receipt_to_Oracle__c,
                   Approval_Status__c,
                   Receipt_Date__c,
                   Exchange_Rate_Date__c,
                   GL_Date_Unidentified__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bt.Id
        ];

        System.assertEquals(1, receipts.size());
        System.assertEquals('Credit Card', receipts[0].Mode_of_Payment__c);
        System.assertEquals(250, receipts[0].Receipt_Amount_Number__c);
        System.assertEquals('411111', receipts[0].Credit_Card__c);
        System.assertEquals(true, receipts[0].BTs_Receipt__c);
        System.assertEquals('CLEARED', receipts[0].Oracle_Receipt_Status__c);
        System.assertEquals(true, receipts[0].Unidentified__c);
        System.assertEquals(true, receipts[0].Sync_Unidentified_Receipt_to_Oracle__c);
        System.assertEquals('Auto Approved', receipts[0].Approval_Status__c);
        System.assertEquals(bt.Bank_Transaction_Date__c, receipts[0].Receipt_Date__c);
        System.assertEquals(bt.Bank_Transaction_Date__c, receipts[0].Exchange_Rate_Date__c);
        System.assertEquals(bt.Bank_Transaction_Date__c, receipts[0].GL_Date_Unidentified__c);
    }
    
    @isTest
    public static void dmlBT() {
        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'Credit Card Merchant Statement',
            Bank_Transaction_Date__c = Date.newInstance(2026, 6, 10),
            Value_Date__c = Date.today(),
            Currency__c = 'AED',
            Amount__c = 250,
            Mode__c = 'Credit Card',
            Customer_Reference__c = 'CCREF',
            Card_Number__c = '411111',
            Card_Type__c = 'Master Card',
            International_Flag__c = 'Domestic'
        );
        
        insert bt;
        
        bt.Amount__c = 251;
        update bt;
        
        delete bt;
        
        
    }
}
