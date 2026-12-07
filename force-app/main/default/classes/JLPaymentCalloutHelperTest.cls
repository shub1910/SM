@isTest
public class JLPaymentCalloutHelperTest {
    @TestSetup
    static void makeData(){

        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;

        // Create Account
        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;
        
        // Create Project
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'PROJ001'
        );
        insert proj;
        
        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = proj.Id
        );
        insert booking;
        
        // Create Customer Unit
        Customer_Unit__c custUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = booking.Id
        );
        insert custUnit;
        
        // Create Transaction Type
        Transaction_Type__c transType = new Transaction_Type__c(
            AR_Transaction_Type_Name__c = 'Test AR Type'
        );
        insert transType;
    }
    @isTest
    static void testInvoiceCalloutData() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Transaction_Type__c transType = [SELECT Id FROM Transaction_Type__c LIMIT 1];
        
        // Create Invoice
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(30),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;
        
        // Create Invoice Item
        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Description__c = 'Test Item',
            Item_Type__c = 'Service'
        );
        insert invItem;

        List<ID> idLst = new List<ID>();
        idLst.add(inv.Id);
        Map<Id, Invoice__c> invoices = QueryHelper.getInvoiveRecords(idLst);
        
        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.InvoiceCalloutData(invoices.Values());
        //List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.InvoiceCalloutData(new List<Invoice__c>{inv});
        Test.stopTest();

    }
    @isTest
    static void testInvoiceCalloutDataAdmin() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Transaction_Type__c transType = [SELECT Id FROM Transaction_Type__c LIMIT 1];
        transType.Oracle_Transaction_Type_Name__c = 'Admin fee';
        update transType;
        
        // Create Invoice
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(30),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;
        
        // Create Invoice Item
        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Description__c = 'Test Item',
            Item_Type__c = 'Admin fee invoice',
            Due_Amount_Number__c = 450
        );
        insert invItem;

        List<ID> idLst = new List<ID>();
        idLst.add(inv.Id);
        Map<Id, Invoice__c> invoices = QueryHelper.getInvoiveRecords(idLst);
        
        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.InvoiceCalloutData(invoices.Values());
        //List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.InvoiceCalloutData(new List<Invoice__c>{inv});
        Test.stopTest();

    }
    @isTest
    static void testCreditMemoCalloutData() {
        Customer_Unit__c custUnit = [SELECT Id, Account__r.Name, Account__r.Account_Number__c, 
                                   Project__r.Project_Code__c, Customer_Unit_Code__c 
                                   FROM Customer_Unit__c LIMIT 1];
        
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c 
                                       FROM Transaction_Type__c LIMIT 1];
        
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(30),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;
        // Create Credit Memo
        Credit_Memo__c memo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 500,
            Memo_Description__c = 'Test Credit Memo',
            Credit_Memo_Date__c = Date.today(),
       //     Invoice__c = inv.Id,        // Link to Invoice
            GL_Date__c = Date.today(),  // Add GL Date
            Applied_Amount_Number__c = 500  // Add Applied Amount
        );
        insert memo;
        
        Credit_Memo_Item__c cmi = new Credit_Memo_Item__c();
                cmi.VAT__c = 5;
                cmi.Amount__c = 100;
                cmi.Credit_Memo__c = memo.Id;
       insert cmi;
                
                
        Test.startTest();
        // Query the Credit Memo with all related fields before passing to the method
        Credit_Memo__c memoWithRelations = [
            SELECT Id, Name, Customer_Unit__c, Currency__c, Credit_Amount_Number__c,
                   Memo_Description__c, Credit_Memo_Date__c, CreatedDate, GL_Date__c,
                   Customer_Unit__r.Account__r.Name, Customer_Unit__r.Account__r.Account_Number__c,
                   Customer_Unit__r.Project__r.Project_Code__c, Customer_Unit__r.Customer_Unit_Code__c,
                   Invoice__r.Name__c, Invoice__r.Tax_Classification_Code__c,
                   Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c,
                   Invoice__r.Sales_Booking__r.Name, Applied_Amount_Number__c
            FROM Credit_Memo__c
            WHERE Id = :memo.Id
        ];
        List<ID> idLst = new List<ID>();
        idLst.add(memo.Id);
        Map<Id, Credit_Memo__c> creditMemos = QueryHelper.getCreditMemoRecords(idLst);
        
        List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.CreditMemoCalloutData(creditMemos.values(),'Actual');
        List<JLPaymentCalloutHelper.JournalLineWraper> result1 = JLPaymentCalloutHelper.CreditMemoCalloutData(creditMemos.values(),'Reversal');
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one wrapper');
        System.assertEquals(memo.Id, result[0].RecordId, 'Record ID should match');
        System.assertEquals('SF-Credit Note', result[0].journalcategory, 'Journal category should be SF-Credit Note');
        
        // Additional assertions for the wrapper object
        JLPaymentCalloutHelper.JournalLineWraper wrapper = result[0];
        System.assertEquals('Salesforce', wrapper.sourcesystem, 'Source system should be Salesforce');
        System.assertEquals('SAMANA_DEV_LEDGER', wrapper.ledger, 'Ledger should be SAMANA_DEV_LEDGER');
        System.assertEquals(memo.Currency__c, wrapper.currencyType, 'Currency type should match');
        System.assertEquals(memo.Credit_Amount_Number__c, wrapper.InvoiceAmount, 'Invoice amount should match');
    }

    @isTest
    static void testCreditMemoCalloutDataWithMultipleItems() {
        Customer_Unit__c custUnit = [
            SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                   Project__r.Project_Code__c, Customer_Unit_Code__c,
                   Sales_Booking__r.Name
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];

        Credit_Memo__c memo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 500,
            Exchange_Rate__c = 1,
            Memo_Description__c = 'Test Credit Memo Items',
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 500,
            Vat__c = 5,
            Transaction_Type__c = transType.Id
        );
        insert memo;

        List<Credit_Memo_Item__c> items = new List<Credit_Memo_Item__c>{
            new Credit_Memo_Item__c(
                Credit_Memo__c = memo.Id,
                Amount__c = 100,
                VAT__c = 5,
                Transaction_Type__c = transType.Id,
                Item_Type__c = 'Service'
            ),
            new Credit_Memo_Item__c(
                Credit_Memo__c = memo.Id,
                Amount__c = 200,
                VAT__c = 5,
                Transaction_Type__c = transType.Id,
                Item_Type__c = 'Admin'
            )
        };
        insert items;

        Map<Id, Credit_Memo__c> creditMemos = QueryHelper.getCreditMemoRecords(new List<Id>{ memo.Id });

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result =
            JLPaymentCalloutHelper.CreditMemoCalloutData(creditMemos.values(), '');
        Test.stopTest();

        System.assertEquals(1, result.size(), 'One credit memo wrapper should be created');
        System.assertEquals(2, result[0].Lines.size(), 'Multiple credit memo items should create multiple payload lines');
        System.assertEquals('SF-Credit Note', result[0].journalcategory);
    }

    @isTest
    static void testDebitMemoCalloutData() {
       Customer_Unit__c custUnit = [SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                               Project__r.Project_Code__c, Customer_Unit_Code__c,Customer_Unit__c.Name,
                               Sales_Booking__c
                               FROM Customer_Unit__c LIMIT 1];
    
       Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c 
                                   FROM Transaction_Type__c LIMIT 1];
        
        // Create Invoice first
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(30),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;
        // Create Debit Memo
        Debit_Memo__c memo = new Debit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Debit_Amount_Number__c = 300,
            Memo_Description__c = 'Test Debit Memo',
            Debit_Memo_Date__c = Date.today(),
            Transaction_Type__c = transType.AR_Transaction_Type_Name__c,
            Invoice__c = inv.Id,
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300
        );
        insert memo;
        
        Test.startTest();
        // Query the Debit Memo with all related fields before passing to the method
        Debit_Memo__c memoWithRelations = [
            SELECT Id, Name, Customer_Unit__c, Currency__c, Debit_Amount_Number__c,
            Memo_Description__c, Debit_Memo_Date__c, CreatedDate, GL_Date__c,
            Customer_Unit__r.Account__r.Name, Customer_Unit__r.Account__r.Account_Number__c,
            Customer_Unit__r.Project__r.Project_Code__c, Customer_Unit__r.Customer_Unit_Code__c,
            Customer_Unit__r.Sales_Booking__r.Name,
            Invoice__r.Name__c, Invoice__r.Tax_Classification_Code__c,
            Transaction_Type__c, Applied_Amount_Number__c
            FROM Debit_Memo__c
            WHERE Id = :memo.Id
        ];
        List<ID> idLst = new List<ID>();
        idLst.add(memo.Id);
        Map<Id, Debit_Memo__c> debitMemos = QueryHelper.getDebitMemoRecords(idLst);
        
        //List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.DebitMemoCalloutData(new List<Debit_Memo__c>{memoWithRelations});
        List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.DebitMemoCalloutData(debitMemos.values(),'Actual');
       // List<JLPaymentCalloutHelper.JournalLineWraper> result1 = JLPaymentCalloutHelper.DebitMemoCalloutData(debitMemos.values(),'Reversal');
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one wrapper');
        System.assertEquals(memo.Id, result[0].RecordId, 'Record ID should match');
        System.assertEquals('SF-Debit Note', result[0].journalcategory, 'Journal category should be SF-Debit Note');
        
        // Additional assertions for the wrapper object
        JLPaymentCalloutHelper.JournalLineWraper wrapper = result[0];
        System.assertEquals('Salesforce', wrapper.sourcesystem, 'Source system should be Salesforce');
        System.assertEquals('SAMANA_DEV_LEDGER', wrapper.ledger, 'Ledger should be SAMANA_DEV_LEDGER');
        System.assertEquals(memo.Currency__c, wrapper.currencyType, 'Currency type should match');
        System.assertEquals(memo.Debit_Amount_Number__c, wrapper.InvoiceAmount, 'Invoice amount should match');
        
        // Test the line items
        System.assertNotEquals(null, wrapper.Lines, 'Lines should not be null');
        System.assertEquals(1, wrapper.Lines.size(), 'Should have one line item');
        
        // Verify line item details
        JLPaymentCalloutHelper.JournalLineWraperLine line = wrapper.Lines[0];
        System.assertEquals('Invoice', line.ContextFlexField, 'Context flex field should be Invoice');
        System.assertEquals(custUnit.Account__r.Name, line.ATTRIBUTE1, 'ATTRIBUTE1 should match account name');
        System.assertEquals(custUnit.Account__r.Account_Number__c, line.ATTRIBUTE2, 'ATTRIBUTE2 should match account number');
        System.assertEquals(custUnit.Project__r.Project_Code__c, line.ATTRIBUTE3, 'ATTRIBUTE3 should match project code');
    }
    @isTest
    static void testReceiptCalloutData() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Receipt
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            GL_Date__C = Date.today(),
            Receipt_Method_Name__c = 'Cash',
            Exchange_Rate__c = 1.0
        );
        insert receipt;
        
        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> identifiedResult = JLPaymentCalloutHelper.RecieptCalloutData(new List<Receipt__c>{receipt}, 'Identified');
        //List<JLPaymentCalloutHelper.JournalLineWraper> unidentifiedResult = JLPaymentCalloutHelper.RecieptCalloutData(new List<Receipt__c>{receipt}, 'unidentified');
        
        // test receipt reversal
        receipt.Is_Receipt_Reversed__c = true;
        receipt.Sync_Receipt_Reversal_to_Oracle__c=true;
        update receipt;
 JLPaymentCalloutHelper.RecieptCalloutData(new List<Receipt__c>{receipt}, 'unidentified');
        receipt.Unidentified__c = false;
        receipt.Is_Receipt_Reversed__c = true;
        receipt.Sync_Receipt_Reversal_to_Oracle__c=true;
        update receipt;
 JLPaymentCalloutHelper.RecieptCalloutData(new List<Receipt__c>{receipt}, 'identified');
        
        
        Test.stopTest();
       
    }

    @isTest
    static void testReceiptCalloutDataChequeBranch() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Name = 'Cheque Receipt Method',
            Mode_Of_Payment__c = 'Check'
        );
        insert receiptMethod;

        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            GL_Date_Unidentified__c = Date.today(),
            Receipt_Method__c = receiptMethod.Id,
            Mode_of_Payment__c = 'Cheque',
            Cheque__c = 'CHQ-001',
            Unidentified__c = true,
            Exchange_Rate__c = 1.0
        );
        insert receipt;

        Receipt__c receiptWithRelations = [
            SELECT Id, Name, CreatedBy.Name, CreatedDate, Receipt_Name__c, Customer_Name__c,
                   Currency__c, Receipt_Amount_Number__c, Receipt_Date__c, GL_Date__c,
                   GL_Date_Unidentified__c, Unidentified__c,
                   Receipt_Method__r.Name, Mode_of_Payment__c, Cheque__c, Payment_ReferenceId__c,
                   Customer_Unit__c, Customer_Unit__r.Account__r.Name, Description__c,
                   Exchange_Rate__c, Is_Migrated__c, EOI__c, EOI__r.Name
            FROM Receipt__c
            WHERE Id = :receipt.Id
        ];

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraperLine> result =
            JLPaymentCalloutHelper.RecieptCalloutLines(receiptWithRelations, 'unidentified');
        Test.stopTest();

        System.assertEquals(1, result.size(), 'One receipt wrapper should be created');
        System.assertEquals('CHQ-001', result[0].ReconciliationReference, 'Cheque number should be used when payment reference is blank');
    }

    @isTest
    static void testReceiptApplyUnapplyCalloutData() {
         Customer_Unit__c custUnit = [SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                               Project__r.Project_Code__c, Customer_Unit_Code__c,
                               Sales_Booking__c
                               FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;
        
        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Description__c = 'Test Item'
        );
        insert invItem;
        // Create Receipt
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = booking.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            Receipt_Method_Name__c = 'Cash',
            Exchange_Rate__c = 1.0,
            GL_Date__c = Date.today()
        );
        insert receipt;
        
        // Create Transaction
        Transaction__c trans = new Transaction__c(
            Receipt__c = receipt.Id,
            Amount_Number__c = 1000,
            Invoice_Item__c = invItem.Id
        );
        insert trans;
        
        Test.startTest();
    
    // Query the Transaction with all related fields
    Transaction__c transWithRelations = [
        SELECT Id, CreatedDate, Amount_Number__c,
               Receipt__r.Receipt_Name__c, Receipt__r.Currency__c,
               Receipt__r.Receipt_Amount_Number__c, Receipt__r.Receipt_Date__c,
               Receipt__r.Receipt_Method_Name__c, Receipt__r.Exchange_Rate__c,
               Receipt__r.GL_Date__c, Receipt__r.Sales_Booking__r.Account__r.Name,
               Receipt__r.Sales_Booking__r.Account__r.Account_Number__c,
               Receipt__r.Sales_Booking__r.Project__r.Project_Code__c,
               Receipt__r.Customer_Unit__r.Name,
               Invoice_Item__r.Invoice__r.Name__c
        FROM Transaction__c
        WHERE Id = :trans.Id
    ];
    
    // Test Application
    List<JLPaymentCalloutHelper.JournalLineWraper> applyResult = 
        JLPaymentCalloutHelper.RecieptApplyUnapplyCalloutData(
            new List<Transaction__c>{transWithRelations}, 
            'Application'
        );
    
    // Test Unapplication
    List<JLPaymentCalloutHelper.JournalLineWraper> unapplyResult = 
        JLPaymentCalloutHelper.RecieptApplyUnapplyCalloutData(
            new List<Transaction__c>{transWithRelations}, 
            'Unapplication'
        );
        
      
    Test.stopTest();
   
    }

    @isTest
    static void testCreditMemoApplyUnapplyCalloutData() {
         Customer_Unit__c custUnit = [SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                               Project__r.Project_Code__c, Customer_Unit_Code__c,
                               Sales_Booking__c
                               FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;
        
        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Description__c = 'Test Item'
        );
        insert invItem;
        // Create Receipt
       /* Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = booking.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            Receipt_Method_Name__c = 'Cash',
            Exchange_Rate__c = 1.0,
            GL_Date__c = Date.today()
        );
        insert receipt;*/

        Credit_Memo__c memo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 500,
            Memo_Description__c = 'Test Credit Memo',
            Credit_Memo_Date__c = Date.today(),
            Invoice__c = inv.Id,        // Link to Invoice
            GL_Date__c = Date.today(),  // Add GL Date
            Applied_Amount_Number__c = 500  // Add Applied Amount
        );
        insert memo;
        
        // Create Transaction
        Transaction__c trans = new Transaction__c(
            //Receipt__c = receipt.Id,
            Credit_Memo__c = memo.Id,
            Amount_Number__c = 1000,
            Invoice_Item__c = invItem.Id
        );
        insert trans;
        
        Test.startTest();
    
    // Query the Transaction with all related fields
    Transaction__c transWithRelations = [
        SELECT Id, CreatedDate, Amount_Number__c,
               Receipt__r.Receipt_Name__c, Receipt__r.Currency__c,
               Receipt__r.Receipt_Amount_Number__c, Receipt__r.Receipt_Date__c,
               Receipt__r.Receipt_Method_Name__c, Receipt__r.Exchange_Rate__c,
               Receipt__r.GL_Date__c, Receipt__r.Sales_Booking__r.Account__r.Name,
               Receipt__r.Sales_Booking__r.Account__r.Account_Number__c,
               Receipt__r.Sales_Booking__r.Project__r.Project_Code__c,
               Receipt__r.Customer_Unit__r.Name,
               Invoice_Item__r.Invoice__r.Name__c
        FROM Transaction__c
        WHERE Id = :trans.Id
    ];
     
    List<ID> idLst = new List<ID>();
    idLst.add(trans.Id);
    Map<Id, Transaction__c>  transactions = QueryHelper.getTransactionRecordsForCM(idLst);
    // Test Application
    List<JLPaymentCalloutHelper.JournalLineWraper> applyResult = 
        JLPaymentCalloutHelper.creditMemoApplyUnapplyCalloutData(
            new List<Transaction__c>{transactions.values()}, 
            ''
        );
    
    // Test Unapplication
    /*List<JLPaymentCalloutHelper.JournalLineWraper> unapplyResult = 
        JLPaymentCalloutHelper.RecieptApplyUnapplyCalloutData(
            new List<Transaction__c>{transWithRelations}, 
            ''
        );*/
    
    Test.stopTest();
   
    }

    @isTest
    static void testCreditMemoApplyUnapplyCalloutDataWithFullRelations() {
        Customer_Unit__c custUnit = [
            SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                   Project__r.Project_Code__c, Customer_Unit_Code__c,
                   Sales_Booking__c
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];

        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = custUnit.Sales_Booking__c,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(30),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;

        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Description__c = 'Credit Apply Item',
            Due_Amount_Number__c = 100,
            Transaction_Type__c = transType.Id
        );
        insert invItem;

        Credit_Memo__c memo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 100,
            Exchange_Rate__c = 1,
            Memo_Description__c = 'Credit Apply Memo',
            Credit_Memo_Date__c = Date.today(),
            Invoice__c = inv.Id,
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 100,
            Transaction_Type__c = transType.Id
        );
        insert memo;

        Transaction__c trans = new Transaction__c(
            Credit_Memo__c = memo.Id,
            Invoice_Item__c = invItem.Id,
            Amount_Number__c = 100,
            GL_Date__c = Date.today()
        );
        insert trans;

        Map<Id, Transaction__c> transactions = QueryHelper.getTransactionRecordsForCM(new List<Id>{ trans.Id });

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result =
            JLPaymentCalloutHelper.creditMemoApplyUnapplyCalloutData(transactions.values(), 'Application');
        Test.stopTest();

        System.assertEquals(1, result.size(), 'One credit memo application wrapper should be created');
        System.assertEquals(1, result[0].Lines.size(), 'One credit memo application line should be created');
        System.assertEquals('SF-Credit Note', result[0].journalcategory);
    }

    @isTest
    static void testUtilityMethods() {
        Date testDate = Date.newInstance(2024, 1, 15);
        DateTime testDateTime = DateTime.newInstance(2024, 1, 15, 10, 30, 0);
        
        // Test getPeritodStr
        String periodStr = JLPaymentCalloutHelper.getPeritodStr(testDate);
        
        // Test yyyymmddDateFormat
        String dateStr = JLPaymentCalloutHelper.yyyymmddDateFormat(testDate);
        System.assertEquals('2024-01-15', dateStr, 'Date format should match yyyy-mm-dd');
        
        // Test yyyymmddDateTimeFormat
        String dateTimeStr = JLPaymentCalloutHelper.yyyymmddDateTimeFormat(testDateTime);
        System.assertEquals('2024-01-15', dateTimeStr, 'DateTime format should match yyyy-mm-dd');
    }

    @isTest
    static void testMerchantSettlementCalloutDataAndReversal() {
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Name = '1102-CC-AED-TEST',
            Mode_Of_Payment__c = 'Credit Card'
        );
        insert receiptMethod;

        Bank_Transaction__c bankTransaction = new Bank_Transaction__c(
            Reference_ID__c = 'BT-REF-001',
            Bank_Transaction_Date__c = Date.today(),
            Amount__c = 1000,
            CURRENCY_CODE__c = 'AED'
        );
        insert bankTransaction;

        Receipt__c receipt = new Receipt__c(
            Bank_Transaction__c = bankTransaction.Id,
            Receipt_Method__c = receiptMethod.Id,
            Settlement_Bank_Receipt_Method_Name__c = '11006-BT-AED-TEST',
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            GL_Date__c = Date.today()
        );
        insert receipt;

        Merchant_Settlement__c merchantSettlement = new Merchant_Settlement__c(
            Bank_Transaction__c = bankTransaction.Id,
            Receipt__c = receipt.Id,
            Currency__c = 'AED',
            Gross_Amount__c = 1000,
            Net_Amount__c = 950,
            Commission_Amount__c = 40,
            VAT_Amount__c = 10,
            Transaction_Date__c = Date.today()
        );
        insert merchantSettlement;

        Merchant_Settlement__c settlementWithRelations = [
            SELECT Id, Name, CreatedDate, Currency__c, Gross_Amount__c, Net_Amount__c,
                   Bank_Transaction__c, Bank_Transaction__r.Reference_ID__c,
                   Transaction_Date__c, Commission_Amount__c, VAT_Amount__c
            FROM Merchant_Settlement__c
            WHERE Id = :merchantSettlement.Id
        ];
        settlementWithRelations.Bank_Transaction__r = new Bank_Transaction__c(
            Id = bankTransaction.Id,
            Reference_ID__c = 'BT-REF-001'
        );

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> normalResult =
            JLPaymentCalloutHelper.merchantSettlementCallout(
                new List<Merchant_Settlement__c>{ settlementWithRelations }
            );
        List<JLPaymentCalloutHelper.JournalLineWraper> reversalResult =
            JLPaymentCalloutHelper.merchantSettlementCallout(
                new List<Merchant_Settlement__c>{ settlementWithRelations },
                'Reversal'
            );
        Test.stopTest();

        System.assertEquals(1, normalResult.size(), 'Normal merchant settlement payload should be created');
        System.assertEquals(950, normalResult[0].InvoiceAmount, 'Normal payload should use the net amount');
        System.assertEquals('', normalResult[0].Version, 'Normal payload should keep version blank');
        System.assertEquals('', normalResult[0].OldReferenceRecordId, 'Normal payload should keep old reference record id blank');
        System.assertEquals('BT-REF-001', normalResult[0].Lines[0].ReconciliationReference, 'Reconciliation reference should come from BT');

        System.assertEquals(1, reversalResult.size(), 'Reversal merchant settlement payload should be created');
        System.assertEquals(-950, reversalResult[0].InvoiceAmount, 'Reversal payload should use negative net amount');
        System.assertEquals('2', reversalResult[0].Version, 'Reversal payload should use version 2');
        System.assertEquals('', reversalResult[0].OldVersion, 'Reversal payload should keep old version blank');
        System.assertEquals(merchantSettlement.Id, reversalResult[0].OldReferenceRecordId, 'Reversal payload should pass record id as old reference record id');
        System.assertEquals('BT-REF-001', reversalResult[0].Lines[0].ReconciliationReference, 'Reconciliation reference should come from BT');
        System.assertEquals('1102-CC-AED-TEST', reversalResult[0].Lines[0].Attribute4, 'Attribute4 should use receipt method name');
        System.assertEquals('11006-BT-AED-TEST', reversalResult[0].Lines[0].Attribute3, 'Attribute3 should use settlement bank receipt method');
        System.assertEquals('40.00', reversalResult[0].Lines[0].Attribute9, 'Attribute9 should use commission amount');
        System.assertEquals('10.00', reversalResult[0].Lines[0].Attribute7, 'Attribute7 should use VAT amount');
    }

    @isTest
    static void testReceiptReversalIdentifiedAndUnidentifiedPayloads() {
        Customer_Unit__c custUnit = [
            SELECT Id, Name, Account__r.Name, Account__r.Account_Number__c,
                   Sales_Booking__c, Sales_Booking__r.Project__c, Sales_Booking__r.Project__r.Project_Code__c
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Name = 'Cash Receipt Method',
            Mode_Of_Payment__c = 'Cash'
        );
        insert receiptMethod;

        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = custUnit.Sales_Booking__c,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            GL_Date_Unidentified__c = Date.today(),
            Reversal_GL_Date__c = Date.today(),
            Receipt_Method__c = receiptMethod.Id,
            Mode_of_Payment__c = 'Cash',
            Payment_ReferenceId__c = 'PAY-REF-001',
            Description__c = 'Reversal receipt test',
            Is_Converted_To_Identified__c = true,
            Is_Migrated__c = true,
            Exchange_Rate__c = 1.0
        );
        insert receipt;

        Receipt__c receiptWithRelations = [
            SELECT Id, Name, CreatedBy.Name, CreatedDate, Receipt_Name__c, Customer_Name__c,
                   Currency__c, Receipt_Amount_Number__c, Receipt_Amount_Project_Currency__c,
                   Receipt_Date__c, GL_Date__c, GL_Date_Unidentified__c, Reversal_GL_Date__c,
                   Receipt_Method__r.Name, Mode_of_Payment__c, Cheque__c, Payment_ReferenceId__c,
                   Customer_Unit__c, Customer_Unit__r.Name, Customer_Unit__r.Account__r.Name,
                   Customer_Unit__r.Account__r.Account_Number__c, Sales_Booking__c,
                   Sales_Booking__r.Project__c, Sales_Booking__r.Project__r.Project_Code__c,
                   Description__c, Exchange_Rate__c, Exchange_Rate_Type__c, Exchange_Rate_Date__c,
                   Is_Migrated__c, Is_Converted_To_Identified__c, Is_KYC_done_after_receipt__c,
                   EOI__c, EOI__r.Name
            FROM Receipt__c
            WHERE Id = :receipt.Id
        ];

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> identified =
            JLPaymentCalloutHelper.RecieptCalloutData(
                new List<Receipt__c>{ receiptWithRelations },
                'ReversalIdentified'
            );
        List<JLPaymentCalloutHelper.JournalLineWraper> unidentified =
            JLPaymentCalloutHelper.RecieptCalloutData(
                new List<Receipt__c>{ receiptWithRelations },
                'ReversalUnidentified'
            );
        Test.stopTest();

        System.assertEquals(-1000, identified[0].InvoiceAmount, 'Identified reversal should be negative');
        System.assertEquals('2', identified[0].Version, 'Identified reversal version should be 2');
        System.assertEquals('1', identified[0].OldVersion, 'Identified reversal old version should be 1');
        System.assertEquals('Identified', identified[0].Lines[0].ATTRIBUTE8, 'Identified reversal line should be marked identified');

        System.assertEquals(-1000, unidentified[0].InvoiceAmount, 'Unidentified reversal should be negative');
        System.assertEquals('0', unidentified[0].OldVersion, 'Unidentified reversal old version should be 0');
    }

    @isTest
    static void testDebitMemoReversalAndInvoiceFallbackPayloads() {
        Customer_Unit__c custUnit = [
            SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                   Project__r.Project_Code__c, Sales_Booking__c, Sales_Booking__r.Name
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];

        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = custUnit.Sales_Booking__c,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(10),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;

        Debit_Memo__c memo = new Debit_Memo__c(
            Invoice__c = inv.Id,
            Currency__c = 'AED',
            Debit_Amount_Number__c = 300,
            Memo_Description__c = null,
            Debit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Cancellation_GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300,
            Transaction_Type1__c = transType.Id,
            Is_Migrated__c = true
        );
        insert memo;

        Map<Id, Debit_Memo__c> debitMemos = QueryHelper.getDebitMemoRecords(new List<Id>{ memo.Id });

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> reversal =
            JLPaymentCalloutHelper.DebitMemoCalloutData(debitMemos.values(), 'Reversal');
        Test.stopTest();

        System.assertEquals(1, reversal.size(), 'One debit memo reversal wrapper should be created');
        System.assertEquals('1', reversal[0].Version, 'Debit memo reversal version should be 1');
        System.assertEquals('0', reversal[0].OldVersion, 'Debit memo reversal old version should be 0');
        System.assert(reversal[0].InvoiceAmount <= 0, 'Debit memo reversal amount should not be positive');
        System.assertEquals('Y', reversal[0].MigratedFlag, 'Migrated debit memo should set migrated flag');
    }

    @isTest
    static void testCreditMemoAdminInvoiceReversalLines() {
        Customer_Unit__c custUnit = [
            SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                   Project__r.Project_Code__c, Sales_Booking__c, Sales_Booking__r.Name
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];
        Transaction_Type__c payableType = new Transaction_Type__c(
            AR_Transaction_Type_Name__c = 'Admin Payable Type'
        );
        insert payableType;

        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = custUnit.Sales_Booking__c,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(10),
            Transaction_Type__c = transType.Id,
            Transaction_Type2__c = payableType.Id,
            Tax_Classification_Code__c = 'AE_ZERO',
            Is_Migrated__c = true
        );
        insert inv;

        Credit_Memo__c memo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Invoice__c = inv.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 500,
            Exchange_Rate__c = 1,
            Memo_Description__c = null,
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Cancellation_GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 500,
            Vat__c = 5,
            Due_Amount__c = 300,
            Immediate_Registration_fees__c = 200,
            Credit_Memo_Type__c = 'Admin fee Invoice',
            Transaction_Type__c = transType.Id,
            Transaction_Type_2__c = payableType.Id,
            Is_Migrated__c = true
        );
        insert memo;

        Map<Id, Credit_Memo__c> creditMemos = QueryHelper.getCreditMemoRecords(new List<Id>{ memo.Id });

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> reversal =
            JLPaymentCalloutHelper.CreditMemoCalloutData(creditMemos.values(), 'Reversal');
        Test.stopTest();

        System.assertEquals(1, reversal.size(), 'One credit memo reversal wrapper should be created');
        System.assertEquals('1', reversal[0].Version, 'Credit memo reversal version should be 1');
        System.assertEquals('0', reversal[0].OldVersion, 'Credit memo reversal old version should be 0');
        System.assertEquals('Y', reversal[0].MigratedFlag, 'Migrated credit memo should set migrated flag');
        System.assertEquals(2, reversal[0].Lines.size(), 'Admin memo should create revenue and payable lines');
        System.assertEquals('Admin Payable Type', reversal[0].Lines[0].ATTRIBUTE9, 'Payable line should use transaction type 2');
    }

    @isTest
    static void testCreditMemoMultipleItemsAgainstInvoice() {
        Customer_Unit__c custUnit = [
            SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                   Project__r.Project_Code__c, Sales_Booking__c, Sales_Booking__r.Name
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];

        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = custUnit.Sales_Booking__c,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(10),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO',
            Is_Migrated__c = true
        );
        insert inv;

        insert new List<Invoice_Item__c>{
            new Invoice_Item__c(Invoice__c = inv.Id, Item_Type__c = 'Service A', Due_Amount_Number__c = 100, Transaction_Type__c = transType.Id),
            new Invoice_Item__c(Invoice__c = inv.Id, Item_Type__c = 'Service B', Due_Amount_Number__c = 200, Transaction_Type__c = transType.Id)
        };

        Credit_Memo__c memo = new Credit_Memo__c(
            Invoice__c = inv.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 300,
            Exchange_Rate__c = 1,
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Cancellation_GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300,
            Vat__c = 5,
            Transaction_Type__c = transType.Id
        );
        insert memo;

        insert new List<Credit_Memo_Item__c>{
            new Credit_Memo_Item__c(Credit_Memo__c = memo.Id, Amount__c = 100, VAT__c = 5, Transaction_Type__c = transType.Id, Item_Type__c = 'Service A'),
            new Credit_Memo_Item__c(Credit_Memo__c = memo.Id, Amount__c = 200, VAT__c = 5, Transaction_Type__c = transType.Id, Item_Type__c = 'Service B')
        };

        Map<Id, Credit_Memo__c> creditMemos = QueryHelper.getCreditMemoRecords(new List<Id>{ memo.Id });

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result =
            JLPaymentCalloutHelper.CreditMemoCalloutData(creditMemos.values(), 'Reversal');
        Test.stopTest();

        System.assertEquals(1, result.size(), 'One credit memo wrapper should be created');
        System.assertEquals(2, result[0].Lines.size(), 'Two credit memo item lines should be created');
        System.assertEquals('Y', result[0].Lines[0].Attribute12, 'Migrated invoice should mark item line as migrated');
    }

    @isTest
    static void testCreditMemoDebitMemoRelationBranches() {
        Customer_Unit__c custUnit = [
            SELECT Id, Account__r.Name, Account__r.Account_Number__c,
                   Project__r.Project_Code__c, Sales_Booking__c, Sales_Booking__r.Name
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Transaction_Type__c transType = [SELECT Id, AR_Transaction_Type_Name__c FROM Transaction_Type__c LIMIT 1];

        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Sales_Booking__c = custUnit.Sales_Booking__c,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(10),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert inv;

        Debit_Memo__c debitMemo = new Debit_Memo__c(
            Invoice__c = inv.Id,
            Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Debit_Amount_Number__c = 300,
            Memo_Description__c = 'Debit for credit memo',
            Debit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300,
            Transaction_Type1__c = transType.Id,
            Is_Migrated__c = true
        );
        insert debitMemo;

        Credit_Memo__c memoWithItems = new Credit_Memo__c(
            Debit_Memo__c = debitMemo.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 300,
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Cancellation_GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300,
            Vat__c = 5,
            Transaction_Type__c = transType.Id
        );
        insert memoWithItems;

        insert new List<Credit_Memo_Item__c>{
            new Credit_Memo_Item__c(Credit_Memo__c = memoWithItems.Id, Amount__c = 100, VAT__c = 5, Transaction_Type__c = transType.Id, Item_Type__c = 'DM A'),
            new Credit_Memo_Item__c(Credit_Memo__c = memoWithItems.Id, Amount__c = 200, VAT__c = 5, Transaction_Type__c = transType.Id, Item_Type__c = 'DM B')
        };

        Credit_Memo__c memoWithoutItems = new Credit_Memo__c(
            Debit_Memo__c = debitMemo.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 300,
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Cancellation_GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300,
            Vat__c = 0,
            Transaction_Type__c = transType.Id
        );
        insert memoWithoutItems;

        Map<Id, Credit_Memo__c> creditMemos = QueryHelper.getCreditMemoRecords(
            new List<Id>{ memoWithItems.Id, memoWithoutItems.Id }
        );

        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result =
            JLPaymentCalloutHelper.CreditMemoCalloutData(creditMemos.values(), 'Reversal');
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Both debit memo linked credit memos should be processed');
        Integer totalLines = 0;
        for (JLPaymentCalloutHelper.JournalLineWraper wrapper : result) {
            totalLines += wrapper.Lines.size();
        }
        System.assertEquals(3, totalLines, 'One memo should create two item lines and the other one line');
    }

    @isTest
    static void testUtilityNullDateBranches() {
        System.assertEquals(null, JLPaymentCalloutHelper.yyyymmddDateFormat(null));
        System.assertEquals(null, JLPaymentCalloutHelper.yyyymmddDateTimeFormat(null));
    }
    
    @isTest
    static void testAdminFeeInvoice() {
        Transaction_Type__c transType = [SELECT Id FROM Transaction_Type__c LIMIT 1];
        Credit_Memo__c cm = new Credit_Memo__c(
            Currency__c = 'AED',
            Credit_Amount_Number__c = 500,
            Memo_Description__c = 'Test Credit Memo',
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 500,
            Credit_Memo_Type__c = 'Admin fee Invoice',
            Transaction_Type_2__c = transType.Id
        );
        insert cm;
        
        JLPaymentCalloutHelper.CreditMemoCalloutLines(cm, '',null);
    }
    
    @isTest
    static void testNegativeCases() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
     
        // Test with invalid Invoice (missing required fields)
        Invoice__c invalidInv = new Invoice__c(Customer_Unit__c = custUnit.Id);
        insert invalidInv;
        
        Test.startTest();
        List<JLPaymentCalloutHelper.JournalLineWraper> result = JLPaymentCalloutHelper.InvoiceCalloutData(new List<Invoice__c>{invalidInv});
        Test.stopTest();
        
        // Should not throw exception but return empty list due to error handling
      //  System.assertEquals(0, result.size(), 'Should return empty list for invalid invoice');
    }
}
