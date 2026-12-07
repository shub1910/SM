@isTest
private class ApInvoicePaymentStatusUpdateTest {

    @testSetup
    static void setup() {
        // Create a test AP_Invoice__c record
        AP_Invoice__c inv = new AP_Invoice__c();
        insert inv;
    }

    @isTest
    static void testSuccessUpdate() {
        AP_Invoice__c inv = [SELECT Id FROM AP_Invoice__c LIMIT 1];
        
        String jsonBody = '[{' +
            '"PaymentNumber": "PAY-123",' +
            '"APInvoiceId": "' + inv.Id + '",' +
            '"AmountPaid": 100.50,' +
            '"OraclePayableID": "OP-999",' +
            '"ModeOfPayment": "Cash",' +
            '"Remark": "Test Remark",' +
            '"Status": "Fully Paid"' +
        '}]';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        // Assert
        AP_Invoice__c updatedInv = [SELECT Amount_Paid__c, Mode_of_Payment__c, OraclePaymentID__c, Oracle_Remark__c, Payment_Status__c, Oracle_Payment_Number__c FROM AP_Invoice__c WHERE Id = :inv.Id];
        System.assertEquals(100.50, updatedInv.Amount_Paid__c);
        System.assertEquals('Cash', updatedInv.Mode_of_Payment__c);
        System.assertEquals('OP-999', updatedInv.OraclePaymentID__c);
        System.assertEquals('Test Remark', updatedInv.Oracle_Remark__c);
        System.assertEquals('Fully Paid', updatedInv.Payment_Status__c);
        System.assertEquals('PAY-123', updatedInv.Oracle_Payment_Number__c);
    }

    @isTest
    static void testSuccessCommPayableUpdate() {
        String prefix = CommissionPayable__c.SObjectType.getDescribe().getKeyPrefix();
        String fakeId = prefix + '000000000001AAA';
        
        String jsonBody = '[{' +
            '"APInvoiceId": "' + fakeId + '",' +
            '"AmountPaid": 200.50,' +
            '"OraclePayableID": "OP-1000",' +
            '"ModeOfPayment": "Transfer",' +
            '"Remark": "Test Comm Remark",' +
            '"Status": "Not Paid"' +
        '}]';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        // Assert it properly hit the CommissionPayable branch and returned a failure for non-existent record
        String resBody = res.responseBody.toString();
        System.assert(resBody.contains('Failure'));
    }

    @isTest
    static void testMissingId() {
        String jsonBody = '[{' +
            '"PaymentNumber": "PAY-123",' +
            '"AmountPaid": 100.50' +
        '}]';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        System.assertNotEquals(null, res.responseBody);
        String resBody = res.responseBody.toString();
        System.assert(resBody.contains('Records with No APInvoiceId will not be synced'));
    }
    
    @isTest
    static void testInvalidIdFormat() {
        String jsonBody = '[{' +
            '"APInvoiceId": "INVALID_ID_FORMAT",' +
            '"AmountPaid": 100.50' +
        '}]';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        String resBody = res.responseBody.toString();
        System.assert(resBody.contains('APInvoiceId is not a SF ID type'));
    }
    
    @isTest
    static void testEmptyList() {
        String jsonBody = '[]';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        String resBody = res.responseBody.toString();
        System.assert(resBody.contains('Request with Blank Body'));
    }
    
    @isTest
    static void testException() {
        // Malformed JSON to force an exception
        String jsonBody = 'MALFORMED JSON';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        String resBody = res.responseBody.toString();
        System.assert(resBody.contains('Failure'));
    }
    
    @isTest
    static void testUpdateFailure() {
        // Use a valid format ID that doesn't exist
        String prefix = AP_Invoice__c.SObjectType.getDescribe().getKeyPrefix();
        String fakeId = prefix + '000000000001AAA';
        
        String jsonBody = '[{' +
            '"APInvoiceId": "' + fakeId + '",' +
            '"AmountPaid": 100.50' +
        '}]';
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApInvoicePaymentStatusUpdate/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        Test.startTest();
        ApInvoicePaymentStatusUpdate.syncApInvoicePaymentStatusUpdate();
        Test.stopTest();
        
        String resBody = res.responseBody.toString();
        System.assert(resBody.contains('Failure'));
    }
}