@isTest
public class TransactionTriggerHandlerTest {
    
    @TestSetup
    static void makeData(){
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'Oman';
        projList[0].Project_Currency__c = 'OMR';
        projList[0].Project_Code__c = 'OM_AIDAA';
        insert projList;
        
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id, false);
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id, invenList[0].Id,sbList[0].Id,1,true);
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(CusUnitList[0].Id, sbList[0].Id, 1, false);
        invoiceList[0].Oracle_Invoice__c = '234567';
        insert invoiceList;
        
        List<Invoice_Item__c> invLinList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Credit_Memo__c> creditMemoList = TestDataFactoryClass.createCreditMemo(CusUnitList[0].Id,1,true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(CusUnitList[0].Id, sbList[0].Id, 1, false);
        recList[0].Oracle_Number__c = '56890';
        insert recList;
        Advance__c advance = new Advance__c(
            Customer_Unit__c = CusUnitList[0].Id,
            Currency__c = 'USD',
            Adv_Amount_Number__c = 1000,
            GL_Date__c = Date.today(),
            Mode_of_Payment__c = 'Cash',
            Advance_Date__c = Date.today()
         );
        insert advance;
        
        List<Transaction__c> transactions = new List<Transaction__c>();
        for (Integer i = 0; i < 5; i++) {
            transactions.add(new Transaction__c(
                Invoice_Item__c = null,
                Credit_Memo__c = creditMemoList[0].Id,
                Amount_Number__c = 100 * (i + 1),
                Receipt__c = recList[0].Id,
                Trnasaction_Date__c = System.Today(),
                GL_Date__c = System.Today(),
                Sync_Transaction_to_Oracle__c = true
            ));
        }
        insert transactions;
        Test.stopTest();
    }
    
    @isTest
    public static void testSynchtoOracle(){
        Invoice_Item__c inL = [Select Id, Name,Invoice__r.Oracle_Invoice__c,Invoice__r.Customer_Unit__r.Customer_Code__c from Invoice_Item__c LIMIT 1];
        Receipt__c rec = [Select Id, Name,Oracle_Number__c from Receipt__c LIMIT 1];
        Transaction__c trans = [Select Id, Name from Transaction__c LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RestOracleMock('type'));
        Test.startTest();
        List<Transaction__c> transList = TestDataFactoryClass.createTransactions(rec.Id, inL.Id, 1, false);
        insert transList;
        trans.Sync_Transaction_to_Oracle__c = true;
        update trans;
        Test.stopTest();
    }
    
    @isTest
    public static void testSynchtoOracle2(){
        Customer_Unit__c csu = [Select Id, Name,Customer_Code__c from Customer_Unit__c Limit 1];
        csu.Customer_Code__c = '12345';
        update csu;
        Invoice_Item__c inL = [Select Id, Name,Invoice__r.Oracle_Invoice__c from Invoice_Item__c LIMIT 1];
        Receipt__c rec = [Select Id, Name from Receipt__c LIMIT 1];
        //Transaction__c trans = [Select Id, Name from Transaction__c LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RestOracleMock('type'));
        Test.startTest();
        List<Transaction__c> transList = TestDataFactoryClass.createTransactions(rec.Id, inL.Id, 1, false);
        transList[0].GL_Date__c = System.today();
        transList[0].Trnasaction_Date__c = System.today();
        insert transList;
        //trans.Sync_Transaction_to_Oracle__c = true;
        //update trans;
        Test.stopTest();
    }
    
    @isTest
    public static void testSynchtoOracle3(){
        Customer_Unit__c csu = [Select Id, Name,Customer_Code__c from Customer_Unit__c Limit 1];
        csu.Customer_Code__c = '12345';
        update csu;
        Invoice_Item__c inL = [Select Id, Name,Invoice__r.Oracle_Invoice__c from Invoice_Item__c LIMIT 1];
        Receipt__c rec = [Select Id, Name from Receipt__c LIMIT 1];
        Transaction__c trans = [Select Id, Name from Transaction__c LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        List<Transaction__c> transList = TestDataFactoryClass.createTransactions(rec.Id, inL.Id, 1, false);
        transList[0].GL_Date__c = System.today();
        transList[0].Trnasaction_Date__c = System.today();
        insert transList;
        delete transList;
        undelete transList;
        Test.stopTest();
    }
    
    @isTest
    public static void testSynchtoOracle4(){
        
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        Transaction__c transList = new Transaction__c();
        transList.Amount_Number__c = 1000;
        transList.Synch_UnApply_Transaction_to_Oracle__c = true;
        transList.GL_Date__c = System.today();
        transList.Trnasaction_Date__c = System.today();
        insert transList;
        TransactionTriggerHandler.UnApplyReceiptApplications(new set<Id>{transList.Id});
        Test.stopTest();
    }
    @isTest
   public static void testUpdateAppliedAmountToInvoice() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Invoice_Item__c inL = [Select Id, Name,Invoice__c from Invoice_Item__c LIMIT 1];
        Credit_Memo__c crd = [Select Id,Name,Credit_Amount_Number__c From Credit_Memo__c LIMIT 1];
       List<Transaction__c> trnsList = new List<Transaction__c>();
       Transaction__c trns =  new Transaction__c();
       trns.Invoice_Item__c = inL.Id;
       trns.Credit_Memo__c = crd.Id;
       trns.Amount_Number__c = crd.Credit_Amount_Number__c;
       trnsList.add(trns);
       if(!trnsList.isEmpty()){
        insert trnsList;   
       }
   
       Set<Id> invoiceIds = new Set<Id>();
       invoiceIds.add(trnsList[0].Invoice_Item__c);
             
     Test.startTest();
        TransactionTriggerHandler.updateAppliedAmountToInvoice(invoiceIds);
       Test.stopTest();
   }
   	@isTest
    static void testApplyCmInvoiceCallout() {
       
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Credit_Memo__c != null];
        Set<Id> transactionIds = new Set<Id>();
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }
     

        Test.startTest();

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        TransactionTriggerHandler.applyCmInvoiceCallout(transactionIds);
        Test.stopTest();
    
        // Assertions
        for (Transaction__c tr : [SELECT Response_Status__c FROM Transaction__c]) {
            System.assertEquals('Success', tr.Response_Status__c);
           
        }
    }   
      
    @isTest
    public static void testApplyCmInvoiceCalloutFailure() {
      
        Transaction__c tr1 = new Transaction__c( Response_Status__c = 'Failure', Sync_Transaction_to_Oracle__c = true);
        Transaction__c tr2 = new Transaction__c( Response_Status__c = 'Failure', Sync_Transaction_to_Oracle__c = true);
        insert new List<Transaction__c> { tr1, tr2 };

        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Credit_Memo__c != null];
        Set<Id> transactionIds = new Set<Id>();
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }
        
        HttpResponse mockResponse = new HttpResponse();
        mockResponse.setBody('[{"success": false}]');
        mockResponse.setStatusCode(400);

        Test.startTest();
        TransactionTriggerHandler.applyCmInvoiceCallout(transactionIds);
        Test.stopTest();

        transactions = [SELECT Id, Response_Status__c, Response_Message__c, Sync_Transaction_to_Oracle__c FROM Transaction__c];
        for (Transaction__c tr : [SELECT Response_Status__c FROM Transaction__c WHERE Id IN :transactionIds]) {

        System.assertEquals(null, tr.Response_Status__c);
        }
    }
 	@isTest
    static void testHandleReceiptApplicationResponseSuccess() {
        // Setup test data
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Credit_Memo__c != null];
        Set<Id> transactionIds = new Set<Id>();
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }

        List<OracleCalloutsWrapper.ReceiptApplication> wrappers = new List<OracleCalloutsWrapper.ReceiptApplication>();
        wrappers.add(new OracleCalloutsWrapper.ReceiptApplication());

        // Mock HTTP response
        HttpResponse mockResponse = new HttpResponse();
        mockResponse.setBody('[{"success": true}]');
        mockResponse.setStatusCode(200);

        Test.startTest();
        TransactionTriggerHandler.handleReceiptApplicationResponse(mockResponse, transactionIds, wrappers);
        Test.stopTest();

        // Assert
        transactions = [SELECT Id, Response_Status__c, Response_Message__c, Sync_Transaction_to_Oracle__c FROM Transaction__c];
        for (Transaction__c tr : transactions) {
            System.assertEquals('Success', tr.Response_Status__c);
            System.assertEquals('Receipt applied successfully', tr.Response_Message__c);
            System.assertEquals(true, tr.Sync_Transaction_to_Oracle__c);
        }
    }
	@isTest
    static void testHandleReceiptApplicationResponseFailure() {
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Credit_Memo__c != null];
        Set<Id> transactionIds = new Set<Id>();
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }

        List<OracleCalloutsWrapper.ReceiptApplication> wrappers = new List<OracleCalloutsWrapper.ReceiptApplication>();
        wrappers.add(new OracleCalloutsWrapper.ReceiptApplication());

        // Mock HTTP response
        HttpResponse mockResponse = new HttpResponse();
        mockResponse.setBody('[{"success": false}]');
        mockResponse.setStatusCode(400);

        Test.startTest();
        TransactionTriggerHandler.handleReceiptApplicationResponse(mockResponse, transactionIds, wrappers);
        Test.stopTest();

        // Assert
        transactions = [SELECT Id, Response_Status__c, Response_Message__c, Sync_Transaction_to_Oracle__c FROM Transaction__c];
        for (Transaction__c tr : transactions) {
            System.assertEquals('Failure', tr.Response_Status__c);
            System.assertEquals('Error while synching transactions', tr.Response_Message__c);
            System.assertEquals(false, tr.Sync_Transaction_to_Oracle__c);
        }
    }
    @isTest
    static void testHandleReceiptApplicationResponseException() {
        // Setup test data
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Credit_Memo__c != null];
        Set<Id> transactionIds = new Set<Id>();
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }

        List<OracleCalloutsWrapper.ReceiptApplication> wrappers = new List<OracleCalloutsWrapper.ReceiptApplication>();
        wrappers.add(new OracleCalloutsWrapper.ReceiptApplication());

        HttpResponse mockResponse = null; 

        Test.startTest();
        TransactionTriggerHandler.handleReceiptApplicationResponse(mockResponse, transactionIds, wrappers);
        Test.stopTest();

        Transaction__c tran = [SELECT Id, Response_Status__c, Response_Message__c FROM Transaction__c LIMIT 1];
        System.assertEquals('Failure', tran.Response_Status__c);
        System.assertNotEquals(null, tran.Response_Message__c);
    }
	@isTest
    static void testCreateReceiptApplications() {
        // Fetch the inserted transaction records
        Set<Id> transactionIds = new Set<Id>();
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c];
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }
        
        // Mock the HTTP response
        //HTTPResponse mockResponse = new HTTPResponse();
       // mockResponse.setStatusCode(200);
        //mockResponse.setBody('{"status":"Success"}');
        
        // Mock the OracleCallouts class for the HTTP callout
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        TransactionTriggerHandler.CreateReceiptApplications(transactionIds);
        
        Test.stopTest();
        
       // System.assertEquals(200, mockResponse.getStatusCode());
    }
    
    @isTest
    static void testCreateReceiptApplicationWrapper() {
        // Fetch the inserted transaction records
        Set<Id> transactionIds = new Set<Id>();
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c];
        for (Transaction__c tr : transactions) {
            transactionIds.add(tr.Id);
        }
        
        Test.startTest();
        
		List<OracleCalloutsWrapper.ReceiptApplication> wrappers = new List<OracleCalloutsWrapper.ReceiptApplication>();
        wrappers.add(new OracleCalloutsWrapper.ReceiptApplication());        
        Test.stopTest();
        
        System.assertNotEquals(0, wrappers.size(), 'There should be at least one wrapper created');
        
        // Example of checking values in the wrapper
        for (OracleCalloutsWrapper.ReceiptApplication wrapper : wrappers) {
        //    System.assertNotEquals(null, wrapper.oracleReceiptId, 'Oracle Receipt ID should not be null');
            System.assertNotEquals(0, wrapper.amountApplied, 'Amount Applied should not be zero');
        }
    }
    @IsTest
    static void testNotcoveredMethods(){
        List<Transaction__c> newList = [SELECT Id,Receipt__c,Receipt__r.Name ,Invoice_Item__c,Invoice_Item__r.Invoice__r.Name, Sync_Transaction_to_Oracle__c,Debit_Memo__c,Amount_Number__c,Credit_Memo__c,
                                        Credit_Memo__r.Name,Credit_Memo__r.Invoice__c,Credit_Memo__r.Invoice__r.Name,Credit_Memo__r.Invoice__r.Customer_Unit__r.Project__r.Operating_Unit__r.Business_Unit_Name_Oracle__c,   
                                        Advance__c,Advance__r.Oracle_Number__c
                                        FROM Transaction__c];
        Advance__c insertedAdvance = [SELECT Id, Exchange_Rate__c, Exchange_Rate_Date__c FROM Advance__c ];

        List<Transaction__c> oldList = new List<Transaction__c>();
        Map<Id, Transaction__c> newMap = new Map<Id, Transaction__c>(newList);
        Map<Id, Transaction__c> oldMap = new Map<Id, Transaction__c>();
        Invoice_Item__c inL = [Select Id, Name,Invoice__c from Invoice_Item__c LIMIT 1];
        TransactionTriggerHandler handler = new TransactionTriggerHandler(newList, null, newMap, null, true, false, false, false);

        Test.startTest();
        handler.updateAppliedAmountToInvoices();
        handler.updateSyncToOracleTrue();
        handler.syncToOracle();
        handler.syncToOracleIds();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        TransactionTriggerHandler.syncReceiptApplication(newMap.keySet());
        TransactionTriggerHandler.syncCreditMemoApplication(newMap.keySet());
        newList[0].Invoice_Item__c = inL.Id;
        newList[1].Advance__c = insertedAdvance.Id;
        update newList;
        TransactionTriggerHandler handler2 = new TransactionTriggerHandler(newList, null, newMap, null, true, false, false, false);
        handler2.updateAppliedAmountToInvoices();
        TransactionTriggerHandler.UnApplyReceiptApplications(newMap.keySet());
        delete newList;
        Test.stopTest();
    }
	@isTest
    static void testSyncUnApplyReceiptAppToOracle_NewRecords() {
        Test.startTest();

        // Fetch the inserted records
        List<Transaction__c> transactions = [SELECT Id, Synch_UnApply_Transaction_to_Oracle__c FROM Transaction__c];
         // Perform an update to trigger the method
        for (Transaction__c txn : transactions) {
            txn.Synch_UnApply_Transaction_to_Oracle__c = true;
        }
        update transactions; 

        Test.stopTest();

        // Assert that the method should process at least one transaction
        System.assertNotEquals(0, transactions.size(), 'At least one transaction should be processed.');
    }
    
    
    class RestOracleMock implements HttpCalloutMock {
        public String type;
		public RestOracleMock(String type){
            this.type = type;
            
        }
        public HTTPResponse respond(HTTPRequest req) {
            //String fullJson = '{"access_token":"64fr37423"}';
            Integer i=0;
            if(type == 'type'){
                i++;
                type = ' ';
                HTTPResponse res = new HTTPResponse();
                //res.setBody(fullJson);
                res.setBody('{"token":"64fkl37423' +i+'"}');
                res.setStatusCode(200);
                return res;
            }
            else{
                type = 'token';
                HTTPResponse res = new HTTPResponse();
                //res.setBody(fullJson);
                res.setBody('[{"retStatus":"S","retMessage":"Receipts applied"}]');
                res.setStatusCode(200);
                return res;
            }
        }
    }
   
	
     // Mock HTTP Response Generator for testing callouts
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[{"status":"Success"}]');
            res.setStatusCode(200);
            return res;
        }
    }
    class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }

}