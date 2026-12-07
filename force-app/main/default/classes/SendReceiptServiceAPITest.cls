@IsTest
private class SendReceiptServiceAPITest {

    private static Receipt__c createReceipt() {
        Receipt__c rec = new Receipt__c(
            Approved_By_Finance__c = true
        );
        insert rec;
        return rec;
    }

    @IsTest
    static void testSendReceiptSuccess() {

        Receipt__c rec = createReceipt();

        Map<String, Object> payload = new Map<String, Object>{
            'receiptid' => rec.Id
        };

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/samanaSFDC/SendReceipt/sendReceipt';
        req.requestBody = Blob.valueOf(JSON.serialize(payload));

        RestResponse res = new RestResponse();

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        SendReceiptServiceAPI.sendReceipt();
        Test.stopTest();

        String respBody = RestContext.response.responseBody.toString();
    }

    @IsTest
    static void testMissingRequestBody() {

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/samanaSFDC/SendReceipt/sendReceipt';
        req.requestBody = null;

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SendReceiptServiceAPI.sendReceipt();
        Test.stopTest();

   //     System.assertEquals(400, RestContext.response.statusCode);
     //   System.assert(RestContext.response.responseBody.toString().contains('Request body is missing'));
    }

    @IsTest
    static void testInvalidJSON() {

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/samanaSFDC/SendReceipt/sendReceipt';
        req.requestBody = Blob.valueOf('INVALID_JSON');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SendReceiptServiceAPI.sendReceipt();
        Test.stopTest();

 //       System.assertEquals(400, RestContext.response.statusCode);
  //      System.assert(RestContext.response.responseBody.toString().contains('Invalid JSON format'));
    }

    @IsTest
    static void testMissingReceiptId() {

        Map<String, Object> payload = new Map<String, Object>{};

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/samanaSFDC/SendReceipt/sendReceipt';
        req.requestBody = Blob.valueOf(JSON.serialize(payload));

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SendReceiptServiceAPI.sendReceipt();
        Test.stopTest();

   //     System.assertEquals(400, RestContext.response.statusCode);
    //    System.assert(RestContext.response.responseBody.toString().contains('Missing receiptId'));
    }

    @IsTest
    static void testReceiptNotFound() {

        Map<String, Object> payload = new Map<String, Object>{
            'receiptid' => 'a0123456789ABCDE'
        };

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/samanaSFDC/SendReceipt/sendReceipt';
        req.requestBody = Blob.valueOf(JSON.serialize(payload));

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SendReceiptServiceAPI.sendReceipt();
        Test.stopTest();

  //      System.assertEquals(404, RestContext.response.statusCode);
   //     System.assert(RestContext.response.responseBody.toString().contains('Receipt not found'));
    }

    @IsTest
    static void testEmptyHTML() {

        Receipt__c rec = createReceipt();

        Map<String, Object> payload = new Map<String, Object>{
            'receiptid' => rec.Id
        };

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/samanaSFDC/SendReceipt/sendReceipt';
        req.requestBody = Blob.valueOf(JSON.serialize(payload));

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SendReceiptServiceAPI.sendReceipt();
        Test.stopTest();
    }
}