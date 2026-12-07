@isTest
public class QueryHelperTest {
    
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
}

    
  	@istest
  	static void testMethod1() {
        // Create Receipt
        Receipt__c receipt = new Receipt__c(
          //  Customer_Unit__c = custUnit.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            //GL_Date__C = Date.today(),
            Receipt_Method_Name__c = 'Cash',
            Exchange_Rate__c = 1.0
        );
        insert receipt;
        
        QueryHelper.getExchangeRateReceiptRecords(new List<ID>{receipt.id});
        
    }
    
  	@istest
  	static void testGetInvoiceRecords() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
      	Project__c pro =new Project__c();
        insert pro;
        
       	Customer_Unit__c cu = new Customer_Unit__c(Project__c = pro.Id, Sales_Booking__c = sb.Id);
      	insert cu;
        // Create test data for Invoice__c
        List<Invoice__c> invoices = new List<Invoice__c>();
        invoices.add(new Invoice__c(Invoice_Type__c = 'Invoice', Customer_Unit__c = cu.Id));
        invoices.add(new Invoice__c(Invoice_Type__c = 'Invoice', Customer_Unit__c = cu.Id));
        insert invoices;
        
        // Call the method
        Test.startTest();
        Map<Id, Invoice__c> result = QueryHelper.getInvoiveRecords(new List<Id>{invoices[0].Id, invoices[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
    }
    @istest
    static void testGetRecieptRecords() {
        // Create test data for Receipt__c
        List<Receipt__c> receipts = new List<Receipt__c>();
        receipts.add(new Receipt__c());
        receipts.add(new Receipt__c());
        insert receipts;
        
        // Call the method
        Test.startTest();
        Map<Id, Receipt__c> result = QueryHelper.getRecieptRecords(new List<Id>{receipts[0].Id, receipts[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
    }
    @istest
    static void testGetPDCRecords() {
        // Create test data for PDC__c
        List<PDC__c> pdcs = new List<PDC__c>();
        pdcs.add(new PDC__c(Cheque__c = '12345',Inventory_cheque_status__c = 'New'));
        pdcs.add(new PDC__c(Cheque__c = '67890',Inventory_cheque_status__c = 'New'));
        insert pdcs;
        
        // Call the method
        Test.startTest();
        Map<Id, PDC__c> result = QueryHelper.getPDCRecords(new List<Id>{pdcs[0].Id, pdcs[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(pdcs[0].Id).Cheque__c, '12345');
    }
    @istest
    static void testGetTransactionRecords() {
        // Create test data for Transaction__c
        List<Transaction__c> transactions = new List<Transaction__c>();
        transactions.add(new Transaction__c(Amount_Number__c = 100));
        transactions.add(new Transaction__c(Amount_Number__c = 200));
        insert transactions;
        
        // Call the method
        Test.startTest();
        Map<Id, Transaction__c> result = QueryHelper.getTransactionRecords(new List<Id>{transactions[0].Id, transactions[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(transactions[0].Id).Amount_Number__c, 100);
    }

    @istest
    static void testGetTransactionRecordsCM() {
        // Create test data for Transaction__c
        List<Transaction__c> transactions = new List<Transaction__c>();
        transactions.add(new Transaction__c(Amount_Number__c = 100));
        transactions.add(new Transaction__c(Amount_Number__c = 200));
        insert transactions;
        
        // Call the method
        Test.startTest();
        Map<Id, Transaction__c> result = QueryHelper.getTransactionRecordsForCM(new List<Id>{transactions[0].Id, transactions[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(transactions[0].Id).Amount_Number__c, 100);
    }

    @istest
    static void testGetCreditMemoRecords() {
        // Create test data for Credit_Memo__c
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();
        creditMemos.add(new Credit_Memo__c(Credit_Amount_Number__c = 500,GL_Date__c = Date.today()));
        creditMemos.add(new Credit_Memo__c(Credit_Amount_Number__c = 700,GL_Date__c = Date.today()));
        insert creditMemos;
        
        // Call the method
        Test.startTest();
        Map<Id, Credit_Memo__c> result = QueryHelper.getCreditMemoRecords(new List<Id>{creditMemos[0].Id, creditMemos[1].Id});
        Test.stopTest();
        
        // Verify the result
       // System.assertNotEquals(result, null);
       // System.assertEquals(result.size(), 2);
       // System.assertEquals(result.get(creditMemos[0].Id).Credit_Amount_Number__c, 500);
    }
    @istest
    static void testGetDebitMemoRecords() {
        // Create test data for Debit_Memo__c
        List<Debit_Memo__c> debitMemos = new List<Debit_Memo__c>();
        debitMemos.add(new Debit_Memo__c(Debit_Amount_Number__c = 300,GL_Date__c = Date.today()));
        debitMemos.add(new Debit_Memo__c(Debit_Amount_Number__c = 400,GL_Date__c = Date.today()));
        insert debitMemos;
        
        // Call the method
        Test.startTest();
        Map<Id, Debit_Memo__c> result = QueryHelper.getDebitMemoRecords(new List<Id>{debitMemos[0].Id, debitMemos[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(debitMemos[0].Id).Debit_Amount_Number__c, 300);
    }
    @istest
    static void testGetCommissionRecords() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        // Create test data for Commission_Detail__c
        List<Commission_Detail__c> commissions = new List<Commission_Detail__c>();
        commissions.add(new Commission_Detail__c(/*Broker_Commission_Amount__c = 200,*/ Sales_Booking__c = sb.Id));
        commissions.add(new Commission_Detail__c(/*Broker_Commission_Amount__c = 300,*/ Sales_Booking__c = sb.Id));
        insert commissions;

        List<CommissionPayable__c> commissionPayables = new List<CommissionPayable__c>();
        commissionPayables.add(new CommissionPayable__c(CommissionDetail__c = commissions[0].Id, Commission_Amount__c = 300));
        commissionPayables.add(new CommissionPayable__c(CommissionDetail__c = commissions[1].Id, Commission_Amount__c = 200));
        insert commissionPayables;
        
        // Call the method
        Test.startTest();
        Map<Id, Commission_Detail__c> result = QueryHelper.getCommissionRecords(new List<Id>{commissions[0].Id, commissions[1].Id});
        Map<Id, CommissionPayable__c> result2 = QueryHelper.getCommissionPayables(new List<Id>{commissionPayables[0].Id, commissionPayables[1].Id});
        Test.stopTest();

         // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(commissions[0].Id).Broker_Commission_Amount_Formula__c/*Broker_Commission_Amount__c*/, 0);
        
        // Verify the result
        System.assertNotEquals(result2, null);
        System.assertEquals(result2.size(), 2);
    }

    @istest
    static void testGetAgencyRecords() {
        // Create test data for Agency__c
        List<Agency__c> agencies = new List<Agency__c>();
        agencies.add(new Agency__c(Name = 'Test Agency 1', Company_Email__c = 'agency1@test.com'));
        agencies.add(new Agency__c(Name = 'Test Agency 2', Company_Email__c = 'agency2@test.com'));
        insert agencies;
        
        // Call the method
        Test.startTest();
        Map<Id, Agency__c> result = QueryHelper.getAgencyRecords(new List<Id>{agencies[0].Id, agencies[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(agencies[0].Id).Company_Email__c, 'agency1@test.com');
    }

    @istest
    static void testGetUserRecords() {
        // Create test data for User
        List<User> users = new List<User>();
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User']; 
        User u = new User(Alias = 'standtrn', Email='rnstandarduser@testorg.com', 
            EmailEncodingKey='UTF-8', LastName='Testing RN3', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='rnstandarduser@testorg.com');

        users.add(u);

        insert users;
        
        // Call the method
        Test.startTest();
        Map<Id, User> result = QueryHelper.getUserRecords(new List<Id>{users[0].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 1);
        System.assertEquals(result.get(users[0].Id).Name, 'Testing RN3');
    }
    @istest
    static void testGetAccountRecords() {
        // Create test data for Account
        List<Account> accounts = new List<Account>();
        accounts.add(new Account(Name = 'Test Account 1'));
        accounts.add(new Account(Name = 'Test Account 2'));
        insert accounts;
        
        // Call the method
        Test.startTest();
        Map<Id, Account> result = QueryHelper.getAccountRecords(new List<Id>{accounts[0].Id, accounts[1].Id});
        Test.stopTest();
        
        // Verify the result
        System.assertNotEquals(result, null);
        System.assertEquals(result.size(), 2);
        System.assertEquals(result.get(accounts[0].Id).Name, 'Test Account 1');
    }
    
    @istest
    static void testMethodsAll() {
        account acc = new Account(Name = 'Test Account 1');
        QueryHelper.getServiceRequestRecords(new List<ID>{acc.id});
       // QueryHelper.getFGRRecords(new List<ID>{acc.id});
        QueryHelper.getCommissionPayableRecords(new List<ID>{acc.id});
    }

    @istest
    static void testAPAndSettlementQueries() {
        AP_Invoice__c apInv = new AP_Invoice__c(Due_Amount__c = 100);
        insert apInv;

        Test.startTest();
        Map<Id, AP_Invoice__c> fgrResult = QueryHelper.getFGRRecords(new List<Id>{ apInv.Id });
        Map<Id, AP_Invoice__c> apResult = QueryHelper.getAPInvoiceRecords(new List<Id>{ apInv.Id });
        List<Invoice_Item__c> invoiceItems = QueryHelper.getInvoiceItemRecords(new List<Id>());
        Map<Id, Merchant_Settlement__c> settlements = QueryHelper.getMerchantStatementRecords(new List<Id>());
        Map<Id, AP_Credit_Memo__c> creditMemos = QueryHelper.getAPCMRecords(new List<Id>());
        Map<Id, AP_Invoice__c> commissionInvoices = QueryHelper.getAPInvoices(new List<Id>{ apInv.Id });
        Map<Id, List<AP_Invoice_Item__c>> apItems = QueryHelper.getAPInvoiceItems(new Set<Id>{ apInv.Id });
        Test.stopTest();

        System.assert(commissionInvoices.containsKey(apInv.Id), 'Commission AP Invoice query should return the AP Invoice');
        System.assertNotEquals(null, apItems);

        System.assert(fgrResult.containsKey(apInv.Id), 'FGR query should return the AP Invoice');
        System.assert(apResult.containsKey(apInv.Id), 'AP Invoice query should return the AP Invoice');
        System.assertEquals(0, invoiceItems.size());
        System.assertEquals(0, settlements.size());
        System.assertEquals(0, creditMemos.size());
    }
    
}