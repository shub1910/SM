@isTest
public class BankTransactionControllerTest {
    /*  @testSetup
static void setupTestData() {
// Create test ContentVersion (which auto-creates ContentDocument)
ContentVersion contentVersion = new ContentVersion();
contentVersion.VersionData = Blob.valueOf('Amount,CustomerBankName,BRSUploadedBy,CustomerName,FundTransferCode,OracleLineNumber,PaymentReference\n1000.00,Test Bank,John Doe,Test Customer,FT12345,OLN12345,REF12345');
contentVersion.Title = 'Test CSV';
contentVersion.PathOnClient = 'Test.csv';
contentVersion.IsMajorVersion = true;
insert contentVersion;


receipt__c rct = new receipt__c(
Mode_of_Payment__c = 'Bank Transfer',
Unidentified__c = true
);
insert rct;

}

@isTest
static void testCsvFileRead_Success() {
Boolean disabled =  FeatureManagement.checkPermission('BypassTrigger');
// Fetch the ContentDocumentId from ContentVersion
ContentVersion cv = [SELECT ContentDocumentId FROM ContentVersion LIMIT 1];
try{

Test.startTest();
List<Bank_Transaction__c> transactions = BankTransactionController.csvFileRead(cv.ContentDocumentId);
Test.stopTest();

List<Receipt__c> receipts = [SELECT Id, Bank_Transaction__c, Bank_Account_Name__c, Mode_of_Payment__c, Payment_Reference__c, Transaction_Number__c, Unidentified__c, Receipt_Amount_Number__c FROM Receipt__c];

System.assertEquals(1, receipts.size(), 'One receipt should be created.');

Receipt__c createdReceipt = receipts[0];

System.assertEquals(transactions[0].Id, createdReceipt.Bank_Transaction__c, 'The Bank Transaction Id in Receipt should match the first transaction.');
System.assertEquals(transactions[0].Bank_Account_Number__c, createdReceipt.Bank_Account_Name__c, 'The Bank Account Name in Receipt should match the Bank Account from the transaction.');
// System.assert(true, 'Exception was thrown as expected');


// Assertions
System.assertNotEquals(transactions, null, 'Transaction list should not be null');
System.assertEquals(1, transactions.size(), 'One transaction should be created');
System.assertEquals(1000.00, transactions[0].Amount__c, 'Transaction amount should match');

} catch (AuraHandledException e) {
}
}*/
    
    @testSetup
    static void setupTestData() {
        
        Receipt_Method__c recMethod = new Receipt_Method__c(Name='CDC-AED-ES-1234567891234', 
                                                            Mode_Of_Payment__c ='Bank Transfer',
                                                            Receipt_Method_ID__c='RCPT1235'
                                                           );
        insert recMethod;
        
        // Create and insert a test ContentVersion
        ContentVersion contentVer = new ContentVersion(
            Title = 'Test CSV File',
            PathOnClient = 'Test.csv',
            VersionData = Blob.valueOf(
                'Statement_Header_Id,Statement_Line_Id,Statement_Number,Bank_Account_Number,Currency,Oracle_Line_Number,Transaction_Type,Amount,Value_Date,ADDENDA_TXT,Flow_Indicator,Recon_Status,Payment_Reference,Creation_Date,Bank_Transaction_Date,Customer_Bank_Name,BRS_Uploaded_By,Customer_Name,Fund_Transfer_Code,Reconciliation_Date\n' +
                'SH123,SL123,12345,987654321,AED,10,Cheque,1000.00,2024-01-01,Test Addenda,Inflow,UNR,REF123,2024-01-02,2024-01-03,Test Bank,Test User,Test Customer,FT123,2024-01-04'
            ),
            IsMajorVersion = true
        );
        insert contentVer;
        
        
        
    }
    
    @isTest
    static void testMethod1() {
        ContentVersion contentVer = [SELECT ContentDocumentId FROM ContentVersion LIMIT 1];
        Id contentDocumentId = contentVer.ContentDocumentId;
        try {
            
            Receipt_Method__c recMethod1 = new Receipt_Method__c(Name='CDC-AED-ES-1234567891234', 
                                                                 Mode_Of_Payment__c ='Bank Transfer',
                                                                 Receipt_Method_ID__c='RCPT12351',
                                                                 BankAccountNumber__c='121212'
                                                                );
            insert recMethod1;
            
            Test.startTest();
            
            String VersionData = 'Statement_Header_Id,Statement_Line_Id,Statement_Number,Bank_Account_Number,Currency,Oracle_Line_Number,Transaction_Type,Amount,Value_Date,ADDENDA_TXT,Flow_Indicator,Recon_Status,Payment_Reference,Creation_Date,Bank_Transaction_Date,Customer_Bank_Name,BRS_Uploaded_By';
            BankTransactionController.getFieldName(VersionData);
            
            bankTransactionWrapper tranWrap = new bankTransactionWrapper();
            tranWrap.transactiontype = 'EFT';
            tranWrap.TRXTYPE='EFT';
            tranWrap.Amount='1000';
            tranWrap.BankAccountNumber='12121211';
            
            bankTransactionsWrapper transsWrap= new bankTransactionsWrapper();
            transsWrap.bankTransactions  =  new list<bankTransactionWrapper>{tranWrap};
                String transWrapStr = JSON.Serialize(transsWrap);
            //  List<Bank_Transaction__c> transactions = BankTransactionController.csvFileRead(contentDocumentId);
            BankTransactionController.upsertbankTransaction(transWrapStr ,'recordIds', 'operation');
            
            Test.stopTest();
            
            
        } catch (AuraHandledException e) {
            //  System.assert(e.getMessage().contains('Invalid file'), 'Expected exception message for invalid file.');
        }
    }
    
    @isTest
    static void testMethod2() {
        ContentVersion contentVer = [SELECT ContentDocumentId FROM ContentVersion LIMIT 1];
        Id contentDocumentId = contentVer.ContentDocumentId;
        try {
            
            Receipt_Method__c recMethod1 = new Receipt_Method__c(Name='CDC-AED-ES-1234567891234', 
                                                                 Mode_Of_Payment__c ='Check',
                                                                 Receipt_Method_ID__c='RCPT12351',
                                                                 BankAccountNumber__c='12121211'
                                                                );
            insert recMethod1;
            
            
            
            Test.startTest();
            
            bankTransactionWrapper tranWrap = new bankTransactionWrapper();
            tranWrap.bankaccountnumber ='12121211';
            tranWrap.transactiontype = 'MT940 Cheque Transaction';
            tranWrap.TRXTYPE='CHK';
            
            bankTransactionsWrapper transsWrap= new bankTransactionsWrapper();
            transsWrap.bankTransactions  =  new list<bankTransactionWrapper>{tranWrap};
                String transWrapStr = JSON.Serialize(transsWrap);
            //  List<Bank_Transaction__c> transactions = BankTransactionController.csvFileRead(contentDocumentId);
            BankTransactionController.upsertbankTransaction(transWrapStr ,'recordIds', 'operation');
            
            Test.stopTest();
            
            
        } catch (AuraHandledException e) {
            //  System.assert(e.getMessage().contains('Invalid file'), 'Expected exception message for invalid file.');
        }
    }
    
    
    @isTest
    static void testMethodError3() {
        ContentVersion contentVer = [SELECT ContentDocumentId FROM ContentVersion LIMIT 1];
        Id contentDocumentId = contentVer.ContentDocumentId;
        try {
            
            Receipt_Method__c recMethod1 = new Receipt_Method__c(Name='CDC-AED-ES-1234567891234', 
                                                                 Mode_Of_Payment__c ='Check',
                                                                 Receipt_Method_ID__c='RCPT12351',
                                                                 BankAccountNumber__c='12121211'
                                                                );
            insert recMethod1;
            
            Test.startTest();
            
            bankTransactionWrapper tranWrap = new bankTransactionWrapper();
            tranWrap.bankaccountnumber ='12121211';
            tranWrap.transactiontype = 'cccc';
            tranWrap.TRXTYPE='CHK';
            
            bankTransactionsWrapper transsWrap= new bankTransactionsWrapper();
            transsWrap.bankTransactions  =  new list<bankTransactionWrapper>{tranWrap};
                String transWrapStr = JSON.Serialize(transsWrap);
            //  List<Bank_Transaction__c> transactions = BankTransactionController.csvFileRead(contentDocumentId);
            BankTransactionController.upsertbankTransaction(transWrapStr ,'recordIds', 'operation');
            
            Test.stopTest();
            
            
        } catch (AuraHandledException e) {
            //  System.assert(e.getMessage().contains('Invalid file'), 'Expected exception message for invalid file.');
        }
    }
    
    public class bankTransactionsWrapper {
        public List<bankTransactionWrapper> bankTransactions { get; set; }
    }
    
    public class bankTransactionWrapper {
        public String addendatxt='abc';
        public String amount='1111';
        public String bankaccount='121212';
        public String bankName='ENBD';
        public String bankaccountnumber='121212';
        public String banktransactiondate=String.ValueOf(System.today());
        public String brsuploadedby='abc';
        public String creationdate=String.ValueOf(System.today());
        public String currencyvalue='AED';
        public String customerbankname='abc';
        public String customername='abc';
        public String customerreference='abc';
        public String flowindicator='abc';
        public String fundtransfercode='abc';
        public String linenumber='1';
        public String oraclinumber='1';
        public String paymentreference='abc';
        public String reconstatus='';
        public String reconciliationdate=String.ValueOf(System.today());
        public String statementheaderid='abc';
        public String statementlineid='abc';
        public String statementnumber='111111';
        public String transactiontype='EFT';
        public String valuedate=String.ValueOf(System.today());
        public String reconciliationReference='abc';
        public String TRXTYPE='EFT';        
        public String CURRENCYCODE='AED';
        public String EXCHANGERATE='1';

        
    }
    
    @IsTest
    static void testCreateReceiptsForCCBT() {

        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'Credit Card Merchant Statement',
            Bank_Transaction_Date__c = Date.newInstance(2026, 6, 10),
            Currency__c = 'AED',
            Amount__c = 2500,
            Customer_Reference__c = 'REF-1001',
            Card_Number__c = '4111111111111111',
            Card_Type__c = 'Master Card',
            International_Flag__c = 'Domestic'
        );

        insert bt;

        List<Bank_Transaction__c> btList = [
            SELECT Id,
                   Transaction_Type__c,
                   Bank_Transaction_Date__c,
                   Value_Date__c,
                   Currency__c,
                   Amount__c,
                   Customer_Reference__c,
                   Card_Number__c,
                   Card_Type__c,
                   International_Flag__c,
            	   EXCHANGE_RATE__c,
            	   Terminal_ID__c,
              	   Approval_Code__c,
            	   Mode__c,
            	   Reference_Id__c,
            		Payout_ID__c,
            		Receipt_Method_Name__c,
            		Settlement_Bank_Receipt_Method_Name__c
            FROM Bank_Transaction__c
            WHERE Id = :bt.Id
        ];

        Test.startTest();
        BankTransactionController.createReceiptsForCCBT(btList);
        Test.stopTest();

        List<Receipt__c> receipts = [
            SELECT Id,
                   GL_Date_Unidentified__c,
                   Receipt_Date__c,
                   Exchange_Rate_Date__c,
                   Currency__c,
                   Exchange_Rate__c,
                   Receipt_Amount_Number__c,
                   Payment_ReferenceId__c,
                   Credit_Card__c,
                   Card_Type__c,
                   International_Flag__c,
                   Unidentified__c,
                   BTs_Receipt__c,
                   Oracle_Receipt_Status__c,
                   Sync_Unidentified_Receipt_to_Oracle__c,
                   Approval_Status__c,
                   Mode_of_Payment__c,
                   Bank_Transaction__c
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bt.Id
        ];

        System.assert(!receipts.isEmpty(), 'CCBT receipt should be created');
        for (Receipt__c receipt : receipts) {
            System.assertEquals(true, receipt.BTs_Receipt__c, 'CCBT receipt should be marked as a BT receipt');
            System.assertEquals('CLEARED', receipt.Oracle_Receipt_Status__c, 'CCBT receipt should be cleared');
            System.assertEquals(true, receipt.Unidentified__c, 'CCBT receipt should be unidentified');
            System.assertEquals(true, receipt.Sync_Unidentified_Receipt_to_Oracle__c, 'CCBT receipt should sync unidentified receipt to Oracle');
            System.assertEquals('Auto Approved', receipt.Approval_Status__c, 'CCBT receipt should be auto approved');
            System.assertEquals(btList[0].Bank_Transaction_Date__c, receipt.Receipt_Date__c, 'Receipt date should match BT transaction date');
            System.assertEquals(btList[0].Bank_Transaction_Date__c, receipt.Exchange_Rate_Date__c, 'Exchange rate date should match BT transaction date');
            System.assertEquals(btList[0].Bank_Transaction_Date__c, receipt.GL_Date_Unidentified__c, 'GL unidentified date should match BT transaction date');
        }

    }

    @IsTest
    static void testCreateReceiptsForCCBT_NoEligibleRecords() {

        Bank_Transaction__c bt = new Bank_Transaction__c(
            Transaction_Type__c = 'Credit Card Merchant Statement',
            Bank_Transaction_Date__c = Date.newInstance(2026, 6, 10),
            Value_Date__c = Date.today(),
            Currency__c = 'AED',
            Amount__c = 1000
        );

        insert bt;

        List<Bank_Transaction__c> btList = [
            SELECT Id,
                   Transaction_Type__c, Settlement_Bank_Receipt_Method_Name__c,
                   Bank_Transaction_Date__c, Value_Date__c, Amount__c, Mode__c, Currency__c, Customer_Reference__c, Card_Number__c, Card_Type__c, International_Flag__c, EXCHANGE_RATE__c, Terminal_ID__c, Approval_Code__c, Reference_Id__c,
                   Payout_ID__c,
                   Receipt_Method_Name__c
            FROM Bank_Transaction__c
            WHERE Id = :bt.Id
        ];

        Test.startTest();
        BankTransactionController.createReceiptsForCCBT(btList);
        Test.stopTest();

        Integer receiptCount = [
            SELECT COUNT()
            FROM Receipt__c
            WHERE Bank_Transaction__c = :bt.Id
        ];

    }
    
}
