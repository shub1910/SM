@isTest
public class JLStatusUpdateAPITest {
	@isTest
    static void testJLStatusUpdateAPIMethod() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert customerUnit;
        
        List<Invoice__c> invoices = new List<Invoice__c>();
        List<Receipt__c> receipts = new List<Receipt__c>();
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();

        for (Integer i = 0; i < 5; i++) {
            invoices.add(new Invoice__c(Customer_Unit__c = customerUnit.Id));
            receipts.add(new Receipt__c());
            creditMemos.add(new Credit_Memo__c());
        }

        insert invoices;
        insert receipts;
        insert creditMemos;
        

        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c =  customerUnit.Id,
            Synch_Debit_Memo_to_Oracle__c = false
        );
        insert testDebitMemo;        
        
        
        // Create test invoice item
        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(
            Invoice__c = invoices[0].Id,
            Due_Amount_Number__c = 1000
        );
        insert testInvoiceItem;
        
        
         Transaction__c testTransaction = new Transaction__c(
            Receipt__c = receipts[0].Id,
            Invoice_Item__c = testInvoiceItem.id,
            Amount_Number__c = 500,
            Sync_Transaction_to_Oracle__c = false
        );
        insert testTransaction;
        

        system.debug('invoices>>'+invoices);
        system.debug('receipts>>'+receipts);
        system.debug('creditMemos>>'+creditMemos);


        
        //-------
            
           // Create test request body
        JLStatusUpdateAPI.RequestBodyData requestData1 = new JLStatusUpdateAPI.RequestBodyData();
        requestData1.EntityType = 'SF-Invoice';
        requestData1.version = '0';
        requestData1.EntityRefId = invoices[0].Id;
        requestData1.OracleStatus = 'Paid';
        requestData1.OracleComment = 'Payment received';
        requestData1.OracleUniquekey = '12345';
        
        JLStatusUpdateAPI.RequestBodyData requestData2 = new JLStatusUpdateAPI.RequestBodyData();
        requestData2.EntityType = 'SF-Receipt';
        requestData2.version = '0';
        requestData2.EntityRefId = receipts[0].Id;
        requestData2.OracleStatus = 'Paid';
        requestData2.OracleComment = 'Payment received';
        requestData2.OracleUniquekey = '123452';
        
        JLStatusUpdateAPI.RequestBodyData requestData3 = new JLStatusUpdateAPI.RequestBodyData();
        requestData3.EntityType = 'SF-Credit Note';
        requestData3.version = '0';
        requestData3.EntityRefId = creditMemos[0].Id;
        requestData3.OracleStatus = 'Paid';
        requestData3.OracleComment = 'Payment received';
        requestData3.OracleUniquekey = '123453';
        
        JLStatusUpdateAPI.RequestBodyData requestData4 = new JLStatusUpdateAPI.RequestBodyData();
        requestData4.EntityType = 'SF-Debit Note';
        requestData4.version = '0';
        requestData4.EntityRefId = testDebitMemo.Id;
        requestData4.OracleStatus = 'Paid';
        requestData4.OracleComment = 'Payment received';
        requestData4.OracleUniquekey = '123454';
        
          
        JLStatusUpdateAPI.RequestBodyData requestData5 = new JLStatusUpdateAPI.RequestBodyData();
        requestData5.EntityType = 'SF-Receipt-Application';
        requestData5.version = '0';
        requestData5.EntityRefId = testTransaction.Id;
        requestData5.OracleStatus = 'Paid';
        requestData5.OracleComment = 'Payment received';
        requestData5.OracleUniquekey = '123455';
        
        List<JLStatusUpdateAPI.RequestBodyData> requestList = new List<JLStatusUpdateAPI.RequestBodyData>{requestData1,requestData2,requestData3,requestData4,requestData5};
            
        //----------------

        //String requestBody =
            
            /*'[{' +
                             '"EntityType": "SF-Invoice", ' +
                             '"EntityRefId": "' + invoices[0].Id + '", ' +
                             '"OracleStatus": "Paid", ' +
                             '"OracleComment": "Payment received", ' +
                             '"OracleUniquekey": "12345"},' +
                             '{"EntityType": "RECEIPT", ' +
                             '"EntityRefId": "' + receipts[0].Id + '", ' +
                             '"OracleStatus": "Processed", ' +
                             '"OracleComment": "Receipt processed", ' +
                             '"OracleUniquekey": "54321"}]';
*/
        RestRequest req = new RestRequest();
        req.requestURI = '/GLPaymentStatusUpdate/';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));

        RestContext.request = req;
        RestResponse res = new RestResponse();
        RestContext.response = res;

        Test.startTest();
        JLStatusUpdateAPI.JLStatusUpdateAPIMethod();
        Test.stopTest();

        String responseBody = res.responseBody.toString();
        system.debug('responseBody>>'+responseBody);
        System.assert(responseBody.contains('"status":"Success"'), 'The response should contain a Success status.');
        System.assert(responseBody.contains('"statusCode":200'), 'The response should have a 200 status code.');

        Invoice__c updatedInvoice = [SELECT Oracle_Invoice_Id__c, OraclePaymentStatus__c, OraclePaymentComment__c FROM Invoice__c WHERE Id = :invoices[0].Id];
        Receipt__c updatedReceipt = [SELECT Oracle_Number__c, OraclePaymentStatus__c, OraclePaymentComment__c FROM Receipt__c WHERE Id = :receipts[0].Id];

        System.assertEquals('12345', updatedInvoice.Oracle_Invoice_Id__c, 'The Oracle Invoice ID should match.');
        System.assertEquals('Payment received', updatedInvoice.OraclePaymentComment__c, 'The Oracle Payment Comment should be "Payment received".');

    }
    
    @isTest
    static void testInvalidPayload() {
        String invalidRequestBody = '[{' +
                                    '"EntityType": "INVOICE", ' +
                                    '"EntityRefId": "", ' +
                                    '"OracleStatus": "", ' +
                                    '"OracleComment": "Missing data", ' +
                                    '"OracleUniquekey": "12345"}]';

        RestRequest req = new RestRequest();
        req.requestURI = '/GLPaymentStatusUpdate/';
        req.requestBody = Blob.valueOf(invalidRequestBody);

        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        Test.startTest();
        JLStatusUpdateAPI.JLStatusUpdateAPIMethod();
        Test.stopTest();

        String responseBody = res.responseBody.toString();
        System.assert(responseBody.contains('"status":"Failure"'), 'The response should contain a Failure status.');
        System.assert(responseBody.contains('"statusCode":400'), 'The response should have a 400 status code.');
    }
    @isTest
    static void testLargePayload() {
        String largeRequestBody = '[';
        for (Integer i = 0; i < 100; i++) {
            largeRequestBody += '{"EntityType": "INVOICE", ' +
                                '"EntityRefId": "dummyId", ' +
                                '"OracleStatus": "Paid", ' +
                                '"OracleComment": "Payment received", ' +
                                '"OracleUniquekey": "12345"},';
        }
        largeRequestBody = largeRequestBody.substring(0, largeRequestBody.length() - 1) + ']';

        RestRequest req = new RestRequest();
        req.requestURI = '/GLPaymentStatusUpdate/';
        req.requestBody = Blob.valueOf(largeRequestBody);

        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        Test.startTest();
        JLStatusUpdateAPI.JLStatusUpdateAPIMethod();
        Test.stopTest();

        String responseBody = res.responseBody.toString();
    }
}