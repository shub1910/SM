@IsTest
public class SyncReceiptMethodTest {
	@isTest
    static void testCreateReceiptMethod_Success() {
        Operating_Units__c op = new Operating_Units__c();
        op.Name = 'test opp';
        insert op;
        
        Receipt_Method__c receiptmethod = new Receipt_Method__c();
        insert receiptmethod;
        
        List<SyncReceiptMethod.ReceiptMethodData> requestData = new List<SyncReceiptMethod.ReceiptMethodData>();
        SyncReceiptMethod.ReceiptMethodData data1 = new SyncReceiptMethod.ReceiptMethodData();
        data1.name = 'Method1';
        data1.receiptMethodId = '001';
        data1.operatingUnit = op.Name;
        requestData.add(data1);
        
        RestRequest request = new RestRequest();
        request.requestBody = Blob.valueOf(JSON.serialize(requestData));
        RestContext.request = request;
        
        
        Test.startTest();
        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        List<SyncReceiptMethod.ResponseWrapper> response = SyncReceiptMethod.createReceiptMethod();
        Test.stopTest();
        
       
        System.assertEquals(1, response.size());
        SyncReceiptMethod.ResponseWrapper result = response[0];
    }
    
    @isTest
    static void testCreateReceiptMethod_opFailure() {
        Operating_Units__c op = new Operating_Units__c();
        op.Name = 'test opp';
        insert op;
        List<SyncReceiptMethod.ReceiptMethodData> requestData = new List<SyncReceiptMethod.ReceiptMethodData>();
        SyncReceiptMethod.ReceiptMethodData data1 = new SyncReceiptMethod.ReceiptMethodData();
        data1.name = 'Method1';
        data1.receiptMethodId = '001';
        data1.operatingUnit = op.Id;
        requestData.add(data1);
        
        RestRequest request = new RestRequest();
        request.requestBody = Blob.valueOf(JSON.serialize(requestData));
        RestContext.request = request;
        
        
        Test.startTest();
        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        List<SyncReceiptMethod.ResponseWrapper> response = SyncReceiptMethod.createReceiptMethod();
        Test.stopTest();
        
       
        System.assertEquals(1, response.size());
        SyncReceiptMethod.ResponseWrapper result = response[0];
    }

    
    @isTest
    static void testCreateReceiptMethod_Failure() {
        // Create mock request data with missing receiptMethodId
        List<SyncReceiptMethod.ReceiptMethodData> requestData = new List<SyncReceiptMethod.ReceiptMethodData>();
        SyncReceiptMethod.ReceiptMethodData data1 = new SyncReceiptMethod.ReceiptMethodData();
        data1.name = 'Method1';
        data1.receiptMethodId = null; // Missing receiptMethodId
        requestData.add(data1);
        
        // Set up mock request
        RestRequest request = new RestRequest();
        request.requestBody = Blob.valueOf(JSON.serialize(requestData));
        RestContext.request = request;
        
        // Call the createReceiptMethod method
        Test.startTest();
        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        List<SyncReceiptMethod.ResponseWrapper> response = SyncReceiptMethod.createReceiptMethod();
        Test.stopTest();
        
        
        System.assertEquals(1, response.size());
        SyncReceiptMethod.ResponseWrapper result = response[0];
        System.assertEquals('Failure', result.status);
        System.assertEquals('400', result.statusCode);
        System.assertEquals('Receipt Method Id cannot be blank, please try again with correct details.', result.errorMessage);
    }
    
    @isTest
    static void testCreateReceiptMethod_Exception() {
        
        List<SyncReceiptMethod.ReceiptMethodData> requestData = new List<SyncReceiptMethod.ReceiptMethodData>();
        SyncReceiptMethod.ReceiptMethodData data1 = new SyncReceiptMethod.ReceiptMethodData();
        data1.name = 'Method1';
        data1.receiptMethodId = '001';
        requestData.add(data1);
        
        
        RestRequest request = new RestRequest();
        request.requestBody = Blob.valueOf(JSON.serialize(requestData));
        RestContext.request = request;
        
        
        SyncReceiptMethod.ReceiptMethodData methodRec = requestData[0];
        methodRec.name = null; 
        
        
        Test.startTest();
        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        List<SyncReceiptMethod.ResponseWrapper> response = SyncReceiptMethod.createReceiptMethod();
        Test.stopTest();
        
        
        System.assertEquals(1, response.size());
        SyncReceiptMethod.ResponseWrapper result = response[0];
        //System.assertEquals('Failure', result.status);
        //System.assertEquals('400', result.statusCode);
        // Verify that the error message contains 'NullPointerException' indicating the thrown exception
        //System.assert(result.errorMessage.contains('NullPointerException'));
    }
    
}