@isTest
public class JLPaymentCalloutServiceTest {
    @TestSetup
    static void setupTestData() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Customer_Unit__c testunit = new Customer_Unit__c(Sales_Booking__c = sb.id);
        insert testunit;
        
         // Create Transaction Type
        Transaction_Type__c transType = new Transaction_Type__c(
            AR_Transaction_Type_Name__c = 'Test AR Type'
        );
        insert transType;
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testunit.Id,
            Currency__c = 'AED',
            Billing_Date__c = Date.today(),
             GL_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today().addDays(30),
            Transaction_Type__c = transType.Id,
            Tax_Classification_Code__c = 'AE_ZERO'
        );
        insert testInvoice;
        
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();
        for (Integer i = 0; i < 2; i++) {
            Credit_Memo__c cm = new Credit_Memo__c();
            cm.GL_Date__c = Date.today();
            creditMemos.add(cm);
        }
        insert creditMemos;

        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = testunit.Id,
            Currency__c = 'AED',
            Debit_Amount_Number__c = 300,
            Memo_Description__c = 'Test Debit Memo',
            Debit_Memo_Date__c = Date.today(),
            Transaction_Type__c = transType.AR_Transaction_Type_Name__c,
            Invoice__c = testInvoice.Id,
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 300
        );
        insert testDebitMemo;
        
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 1; i <= 5; i++) {
            receipts.add(new Receipt__c(
                //   Cheque_Type__c = (i % 2 == 0) ? 'PDC' : 'Normal',
                //   Unidentified__c = (i % 2 == 0),
                Is_Receipt_Reversed__c = false,
                Receipt_Date__c = Date.today(),
                Receipt_Amount_Number__c = 100.00 * i,
                Mode_of_Payment__c = 'Credit Card'
            ));
        }
        insert receipts;
        
        // Create test Transaction
        Transaction__c testTransaction = new Transaction__c();
        testTransaction.Amount_Number__c = 500;
        insert testTransaction;
    }
    
    // Mock HTTP Response class
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String body;
        
        public MockHttpResponseGenerator(Integer code, String responseBody) {
            this.statusCode = code;
            this.body = responseBody;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(body);
            res.setStatusCode(statusCode);
            return res;
        }
    }
    
    @isTest
    static void testInvoicePushCalloutSuccess() {
        // Prepare mock response
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM Invoice__c LIMIT 1].Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.InvoicePushCallout(new List<Id>{[SELECT Id FROM Invoice__c LIMIT 1].Id});
        Test.stopTest();
        
        // Verify results
        Invoice__c updatedInvoice = [SELECT Id, OIC_Paas_Id__c, Response_Message__c, Synched__c 
                                   FROM Invoice__c LIMIT 1];
       // System.assertEquals('12345', updatedInvoice.OIC_Paas_Id__c);
      //  System.assertEquals('Success', updatedInvoice.Response_Message__c);
      //  System.assertEquals(true, updatedInvoice.Synched__c);
    }
    
    @isTest
    static void testCreditMemoCalloutSuccess() {
        // Prepare mock response
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM Credit_Memo__c LIMIT 1].Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.CreditMemoCallout(new List<Id>{[SELECT Id FROM Credit_Memo__c LIMIT 1].Id}, 'Application');
        Test.stopTest();
        
        // Verify results
        Credit_Memo__c updatedCreditMemo = [SELECT Id, OIC_Paas_Id__c, Response_Message__c 
                                          FROM Credit_Memo__c LIMIT 1];
    //    System.assertEquals('12345', updatedCreditMemo.OIC_Paas_Id__c);
     //   System.assertEquals('Success', updatedCreditMemo.Response_Message__c);
    }

    @isTest
    static void testCreditMemoActualAndReversalUpdatePaasIds() {
        Account acc = new Account(Name = 'CM Account', AccountNumber = 'CM-ACC-001');
        insert acc;

        Project__c project = new Project__c(Name = 'CM Project', Project_Code__c = 'CMP');
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(Project__c = project.Id);
        insert booking;

        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'CM Unit',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = booking.Id
        );
        insert unit;

        Credit_Memo__c cmActual = new Credit_Memo__c(
            Customer_Unit__c = unit.Id,
            Currency__c = 'AED',
            Credit_Amount_Number__c = 100,
            Exchange_Rate__c = 1,
            Memo_Description__c = 'Actual CM',
            Credit_Memo_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Applied_Amount_Number__c = 100
        );
        insert cmActual;

        String actualResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + cmActual.Id +
            '","paas_id":"13579","message":"CM Success","status_code":200}]}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, actualResponse));

        Test.startTest();
        JLPaymentCalloutService.CreditMemoCallout(new List<Id>{ cmActual.Id }, '');
        Test.stopTest();

        Credit_Memo__c updatedActual = [
            SELECT OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c
            FROM Credit_Memo__c
            WHERE Id = :cmActual.Id
        ];
        System.assertEquals('13579', updatedActual.OIC_Paas_Id__c);
        System.assertEquals(null, updatedActual.OIC_Reversal_Paas_Id__c);

    }
    
    @isTest
    static void testDebitMemoCalloutSuccess() {
        // Prepare mock response
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM Debit_Memo__c LIMIT 1].Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.DebitMemoCallout(new List<Id>{[SELECT Id,Customer_Unit__c,Currency__c ,Debit_Amount_Number__c ,Memo_Description__c,Debit_Memo_Date__c,Transaction_Type__c,
                                                                Invoice__c,GL_Date__c,Applied_Amount_Number__c FROM Debit_Memo__c LIMIT 1].Id},'Reversal');
        Test.stopTest();
        
        // Verify results
        Debit_Memo__c updatedDebitMemo = [SELECT Id, OIC_Paas_Id__c, Response_Message__c 
                                        FROM Debit_Memo__c LIMIT 1];
        //System.assertEquals('12345', updatedDebitMemo.OIC_Paas_Id__c);
       // System.assertEquals('Success', updatedDebitMemo.Response_Message__c);
    }

    @isTest
    static void testDebitMemoCalloutActualUpdatesPaasId() {
        Debit_Memo__c debitMemo = [SELECT Id FROM Debit_Memo__c LIMIT 1];
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + debitMemo.Id +
            '","paas_id":"24680","message":"Debit success","status_code":200}]}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));

        Test.startTest();
        JLPaymentCalloutService.DebitMemoCallout(new List<Id>{ debitMemo.Id }, '');
        Test.stopTest();

        Debit_Memo__c updatedDebitMemo = [
            SELECT OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c
            FROM Debit_Memo__c
            WHERE Id = :debitMemo.Id
        ];
        System.assertEquals('24680', updatedDebitMemo.OIC_Paas_Id__c);
        System.assertEquals(null, updatedDebitMemo.OIC_Reversal_Paas_Id__c);
    }
    
    @isTest
    static void testReceiptCalloutSuccess() {
        // Test identified receipt
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM Receipt__c LIMIT 1].Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.RecieptCallout(new List<Id>{[SELECT Id FROM Receipt__c LIMIT 1].Id}, 'Identified');
        Test.stopTest();
        
        // Verify results
        Receipt__c updatedReceipt = [SELECT Id, OIC_Paas_Id__c, Response_Message__c 
                                   FROM Receipt__c LIMIT 1];
        //System.assertEquals('12345', updatedReceipt.OIC_Paas_Id__c);
        //System.assertEquals('Success', updatedReceipt.Response_Message__c);
    }
    
    @isTest
    static void testReceiptCalloutUnidentified() {
        // Update test receipt to unidentified
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        testReceipt.Unidentified__c = true;
        update testReceipt;
        
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + testReceipt.Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.RecieptCallout(new List<Id>{testReceipt.Id}, 'unidentified');
        Test.stopTest();
        
        // Verify results
        Receipt__c updatedReceipt = [SELECT Id, UnIdentifed_OIC_Paas_Id__c, Response_Message__c 
                                   FROM Receipt__c LIMIT 1];
       // System.assertEquals('12345', updatedReceipt.UnIdentifed_OIC_Paas_Id__c);
       // System.assertEquals('Success', updatedReceipt.Response_Message__c);
    }
    
    @isTest
    static void testReceiptCalloutReversed() {
        // Update test receipt to reversed
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        testReceipt.Is_Receipt_Reversed__c = true;
      //  update testReceipt;
        
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + testReceipt.Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.RecieptCallout(new List<Id>{testReceipt.Id}, 'Identified');
        Test.stopTest();
        
        // Verify results
        Receipt__c updatedReceipt = [SELECT Id, Receipt_Reversal_OIC_Paas_Id__c, Receipt_Reversal_Response_Message__c 
                                   FROM Receipt__c LIMIT 1];
    }

    @isTest
    static void testReceiptCalloutReversalUnidentifiedUpdatesReversalFields() {
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Name = 'SERVICE-REVERSAL-RM',
            Mode_Of_Payment__c = 'Credit Card'
        );
        insert receiptMethod;

        Receipt__c receipt = new Receipt__c(
            Receipt_Method__c = receiptMethod.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 750,
            Receipt_Date__c = Date.today(),
            GL_Date_Unidentified__c = Date.today(),
            Reversal_GL_Date__c = Date.today(),
            Unidentified__c = true,
            Is_Receipt_Reversed__c = true,
            Mode_of_Payment__c = 'Credit Card',
            Payment_ReferenceId__c = 'PAY-REV-001'
        );
        insert receipt;

        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + receipt.Id +
            '","paas_id":"67890","message":"Receipt reversal success","status_code":200}]}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));

        Test.startTest();
        JLPaymentCalloutService.RecieptCallout(new List<Id>{ receipt.Id }, 'ReversalUnidentified');
        Test.stopTest();

        Receipt__c updatedReceipt = [
            SELECT Receipt_Reversal_OIC_Paas_Id__c, Receipt_Reversal_Response_Message__c
            FROM Receipt__c
            WHERE Id = :receipt.Id
        ];
        System.assertEquals('67890', updatedReceipt.Receipt_Reversal_OIC_Paas_Id__c);
        System.assertEquals('Receipt reversal success', updatedReceipt.Receipt_Reversal_Response_Message__c);
    }

    @isTest
    static void testReceiptCalloutFailureCreatesLog() {
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Name = 'SERVICE-FAILURE-RM',
            Mode_Of_Payment__c = 'Credit Card'
        );
        insert receiptMethod;

        Receipt__c receipt = new Receipt__c(
            Receipt_Method__c = receiptMethod.Id,
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 650,
            Receipt_Date__c = Date.today(),
            GL_Date_Unidentified__c = Date.today(),
            Reversal_GL_Date__c = Date.today(),
            Unidentified__c = true,
            Is_Receipt_Reversed__c = true,
            Mode_of_Payment__c = 'Credit Card',
            Payment_ReferenceId__c = 'PAY-FAIL-001'
        );
        insert receipt;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, '{"message":"Failure"}'));

        Test.startTest();
        JLPaymentCalloutService.RecieptCallout(new List<Id>{ receipt.Id }, 'ReversalUnidentified');
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Receipt failure branch should create an integration log');
    }
    
    @isTest
    static void testTransactionCallout() {
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM Transaction__c LIMIT 1].Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.RecieptCallout(new List<Id>{[SELECT Id FROM Transaction__c LIMIT 1].Id}, 'Application');
        Test.stopTest();
        
        // Verify results
        Transaction__c updatedTransaction = [SELECT Id, OIC_Paas_Id__c, Response_Message__c 
                                          FROM Transaction__c LIMIT 1];
    }

    @isTest
    static void testTransactionCalloutCM() {
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM Transaction__c LIMIT 1].Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.CreditMemoCallout(new List<Id>{[SELECT Id FROM Transaction__c LIMIT 1].Id}, 'Application');
        Test.stopTest();
        
        // Verify results
        Transaction__c updatedTransaction = [SELECT Id, OIC_Paas_Id__c, Response_Message__c 
                                          FROM Transaction__c LIMIT 1];
    }
    
    @isTest
    static void testMerchantSettlementCalloutSuccess() {
        // Create test Merchant Settlement
        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        insert ms;

        // Prepare mock response
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + ms.Id + 
                            '","paas_id":"12345","message":"Success"}]}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        Test.startTest();
        JLPaymentCalloutService.MerchantSettlementCallout(new List<Id>{ms.Id});
        Test.stopTest();
        
        // Verify results (if fields are updated, they can be checked here)
        List<Exception__c> logs = [SELECT Id FROM Exception__c];
    }

    @isTest
    static void testMerchantSettlementReversalCalloutUpdatesReversalPaasId() {
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Name = '1102-CC-AED-SERVICE',
            Mode_Of_Payment__c = 'Credit Card'
        );
        insert receiptMethod;

        Bank_Transaction__c bankTransaction = new Bank_Transaction__c(
            Reference_ID__c = 'BT-SERVICE-REF',
            Bank_Transaction_Date__c = Date.today(),
            Amount__c = 1000,
            CURRENCY_CODE__c = 'AED'
        );
        insert bankTransaction;

        Receipt__c receipt = new Receipt__c(
            Bank_Transaction__c = bankTransaction.Id,
            Receipt_Method__c = receiptMethod.Id,
            Settlement_Bank_Receipt_Method_Name__c = '11006-BT-AED-SERVICE',
            Currency__c = 'AED',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            GL_Date__c = Date.today()
        );
        insert receipt;

        Merchant_Settlement__c ms = new Merchant_Settlement__c(
            Bank_Transaction__c = bankTransaction.Id,
            Receipt__c = receipt.Id,
            Currency__c = 'AED',
            Gross_Amount__c = 1000,
            Net_Amount__c = 950,
            Commission_Amount__c = 40,
            VAT_Amount__c = 10,
            Transaction_Date__c = Date.today()
        );
        insert ms;

        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + ms.Id +
            '","paas_id":"54321","version":2,"message":"Success","status_code":200}]}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));

        Test.startTest();
        JLPaymentCalloutService.MerchantSettlementCallout(new List<Id>{ ms.Id }, 'Reversal');
        Test.stopTest();

        Merchant_Settlement__c updatedMs = [
            SELECT OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c
            FROM Merchant_Settlement__c
            WHERE Id = :ms.Id
        ];
        System.assertEquals(null, updatedMs.OIC_Paas_Id__c, 'Normal OIC Paas Id should not be updated for reversal');
        System.assertEquals('54321', updatedMs.OIC_Reversal_Paas_Id__c, 'Reversal Paas Id should be updated for reversal response');
    }
    
    @isTest
    static void testErrorScenarios() {
        // Test with error response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, 'Error'));
        
        Test.startTest();
        JLPaymentCalloutService.InvoicePushCallout(new List<Id>{[SELECT Id FROM Invoice__c LIMIT 1].Id});
        JLPaymentCalloutService.CreditMemoCallout(new List<Id>{[SELECT Id FROM Credit_Memo__c LIMIT 1].Id}, 'Application');
        JLPaymentCalloutService.DebitMemoCallout(new List<Id>{[SELECT Id FROM Debit_Memo__c LIMIT 1].Id},'Reversal');
        
        // Add Merchant Settlement Error test
        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        insert ms;
        JLPaymentCalloutService.MerchantSettlementCallout(new List<Id>{ms.Id});
     //   JLPaymentCalloutService.RecieptCallout(new List<Id>{[SELECT Id FROM Receipt__c LIMIT 1].Id}, 'Identified');
        Test.stopTest();
        
        // Verify error logs were created
        List<Exception__c> errorLogs = [SELECT Id FROM Exception__c];
        System.assert(!errorLogs.isEmpty(), 'Error logs should be created for failed callouts');
    }
}
