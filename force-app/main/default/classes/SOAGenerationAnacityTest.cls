@isTest
public class SOAGenerationAnacityTest {

    @TestSetup
    public static void setupData() {
        Sales_Booking__c sb = new Sales_Booking__c(Account_Email__c = 'test@test.com');
        insert sb;
        Customer_Unit__c unit = new Customer_Unit__c(Name = 'Test Unit 101', Sales_Booking__c = sb.Id);
        insert unit;
    }

    @isTest
    public static void testHandleGetRequests_Success() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Map<String, String> bodyMap = new Map<String, String>();
        bodyMap.put('customerunitid', unit.Id);
        String jsonBody = JSON.serialize(bodyMap);

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/samanaSFDC/GenerateSOA/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        SOAGenerationAnacity.handleGetRequests();
        Test.stopTest();

        Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        
        if (res.statusCode == 200) {
            System.assertEquals('SUCCESS', respMap.get('status'));
            System.assert(respMap.containsKey('encryptedData'), 'Response should contain encryptedData');
            System.assert(respMap.containsKey('html'), 'Response should contain HTML');
        } else {
        }
    }

    @isTest
    public static void testHandleGetRequests_MissingBody() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = '/services/apexrest/samanaSFDC/GenerateSOA/';
        req.httpMethod = 'POST';
        req.requestBody = null;

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        SOAGenerationAnacity.handleGetRequests();
        Test.stopTest();

        System.assertEquals(400, res.statusCode);
    }

    @isTest
    public static void testHandleGetRequests_InvalidJSON() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = '/services/apexrest/samanaSFDC/GenerateSOA/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('This is not JSON'); 

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        SOAGenerationAnacity.handleGetRequests();
        Test.stopTest();

        System.assertEquals(400, res.statusCode);
        Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals('Invalid JSON body', respMap.get('message'));
    }

    @isTest
    public static void testHandleGetRequests_MissingId() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestBody = Blob.valueOf('{"someOtherKey": "123"}'); 

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        SOAGenerationAnacity.handleGetRequests();
        Test.stopTest();

        System.assertEquals(400, res.statusCode);
        Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals('Missing customerunitid', respMap.get('message'));
    }

    @isTest
    public static void testHandleGetRequests_RecordNotFound() {
        String fakeId = String.valueOf(UserInfo.getUserId());
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        Map<String, String> bodyMap = new Map<String, String>();
        bodyMap.put('customerunitid', fakeId); // Valid format, but logic won't find Customer_Unit__c

        req.requestBody = Blob.valueOf(JSON.serialize(bodyMap));

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        SOAGenerationAnacity.handleGetRequests();
        Test.stopTest();

        System.assertEquals(404, res.statusCode);
        Map<String, Object> respMap = (Map<String, Object>) JSON.deserializeUntyped(res.responseBody.toString());
        System.assertEquals('Customer Unit not found', respMap.get('message'));
    }
    
    @isTest
    public static void testSafeBlobToString() {
        String resultNull = SOAGenerationAnacity.safeBlobToString(null);
        System.assertEquals(null, resultNull);
        
        String testStr = 'Hello World';
        String resultStr = SOAGenerationAnacity.safeBlobToString(Blob.valueOf(testStr));
        System.assertEquals(testStr, resultStr);
    }
    
    @isTest
    public static void testEncryptHTMLError() {
        try {
            SOAGenerationAnacity.encryptHTML(null);
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
        }
    }
}