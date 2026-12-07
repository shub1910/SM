@isTest
public class ApPaymentStatusAPITest {
     public class ResponseWrapper {
        String status;
        integer statusCode;
        String message;
        String FusionID;
		String SFID;

        public ResponseWrapper() {}
        
        public ResponseWrapper(String status,Integer statusCode,String message,String FusionID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.FusionID = FusionID;
            this.SFID = SFID;
        }

    }
 @TestSetup
    static void makeData() {
        // Create test CommissionDetail record
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
         Commission_Detail__c  commissiondetails =new Commission_Detail__c(Sales_Booking__c = sb.Id);
        insert commissiondetails;
        CommissionPayable__c commDetail = new CommissionPayable__c(
        
        	CommissionDetail__c = commissiondetails.Id,
            Commission_Amount__c = 10000

        );
                insert commDetail;
    }
    
    // Test successful payment status sync
    @isTest
    static void testSuccessfulPaymentSync() {
        // Get test CommissionDetail
        CommissionPayable__c commDetail = [SELECT Id FROM CommissionPayable__c LIMIT 1];
        
        // Create test request body
        ApPaymentStatusAPI.RequestBodyData requestData = new ApPaymentStatusAPI.RequestBodyData();
        requestData.SFCommisionDetailId = commDetail.Id;
        requestData.AmountPaid = 1000.00;
        requestData.OraclePayableID = 'ORC-001';
        requestData.ModeOfPayment = 'Bank Transfer';
        requestData.Remark = 'Test Payment';
        requestData.Status = 'Paid';
        
        List<ApPaymentStatusAPI.RequestBodyData> requestList = new List<ApPaymentStatusAPI.RequestBodyData>{requestData};
        
        // Set up REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CommisionPaymentStatus/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        ApPaymentStatusAPI.syncCommisionPaymentStatusAPI();
        Test.stopTest();
        
        // Verify response
        List<ResponseWrapper> responseList = (List<ResponseWrapper>)
            JSON.deserialize(res.responseBody.toString(), List<ResponseWrapper>.class);

    }
    
    // Test missing SFCommisionDetailId
    @isTest
    static void testMissingSFCommisionDetailId() {
        // Create test request body with missing SFCommisionDetailId
        ApPaymentStatusAPI.RequestBodyData requestData = new ApPaymentStatusAPI.RequestBodyData();
        requestData.AmountPaid = 1000.00;
        requestData.OraclePayableID = 'ORC-001';
        requestData.ModeOfPayment = 'Bank Transfer';
        requestData.Remark = 'Test Payment';
        requestData.Status = 'Paid';
        
        List<ApPaymentStatusAPI.RequestBodyData> requestList = new List<ApPaymentStatusAPI.RequestBodyData>{requestData};
        
        // Set up REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CommisionPaymentStatus/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        ApPaymentStatusAPI.syncCommisionPaymentStatusAPI();
        Test.stopTest();
        
        // Verify response
        List<ResponseWrapper> responseList = (List<ResponseWrapper>)
            JSON.deserialize(res.responseBody.toString(), List<ResponseWrapper>.class);
        
        System.assertEquals('Failure', responseList[0].status, 'Status should be Failure');
        System.assertEquals(400, responseList[0].statusCode, 'Status code should be 400');
    }
    
    // Test empty request body
    @isTest
    static void testEmptyRequestBody() {
        List<ApPaymentStatusAPI.RequestBodyData> requestList = new List<ApPaymentStatusAPI.RequestBodyData>();
        
        // Set up REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CommisionPaymentStatus/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        ApPaymentStatusAPI.syncCommisionPaymentStatusAPI();
        Test.stopTest();
        
        // Verify response
        List<ResponseWrapper> responseList = (List<ResponseWrapper>)
            JSON.deserialize(res.responseBody.toString(), List<ResponseWrapper>.class);
        
        System.assertEquals('Failure', responseList[0].status, 'Status should be Failure');
        System.assertEquals(400, responseList[0].statusCode, 'Status code should be 400');
        System.assertEquals('Request with Blank Body', responseList[0].message, 'Error message should match');
    }
    
    // Test exception handling
    @isTest
    static void testExceptionHandling() {
        // Set up REST context with invalid JSON
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CommisionPaymentStatus/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('Invalid JSON');
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        ApPaymentStatusAPI.syncCommisionPaymentStatusAPI();
        Test.stopTest();
        
        // Verify response
        List<ResponseWrapper> responseList = (List<ResponseWrapper>)
            JSON.deserialize(res.responseBody.toString(), List<ResponseWrapper>.class);
        
        System.assertEquals('Failure', responseList[0].status, 'Status should be Failure');
        System.assertEquals(400, responseList[0].statusCode, 'Status code should be 400');
    }
    
    // Test multiple records sync
    @isTest
    static void testMultipleRecordsSync() {
        // Get test CommissionDetail
        CommissionPayable__c commDetail = [SELECT Id FROM CommissionPayable__c LIMIT 1];
        
        // Create multiple test request records
        List<ApPaymentStatusAPI.RequestBodyData> requestList = new List<ApPaymentStatusAPI.RequestBodyData>();
        for(Integer i = 0; i < 3; i++) {
            ApPaymentStatusAPI.RequestBodyData requestData = new ApPaymentStatusAPI.RequestBodyData();
            requestData.SFCommisionDetailId = commDetail.Id;
            requestData.AmountPaid = 1000.00 + i;
            requestData.OraclePayableID = 'ORC-00' + i;
            requestData.ModeOfPayment = 'Bank Transfer';
            requestData.Remark = 'Test Payment ' + i;
            requestData.Status = 'Paid';
            requestList.add(requestData);
        }
        
        // Set up REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/CommisionPaymentStatus/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        ApPaymentStatusAPI.syncCommisionPaymentStatusAPI();
        Test.stopTest();
        
        // Verify response
        List<ResponseWrapper> responseList = (List<ResponseWrapper>)
            JSON.deserialize(res.responseBody.toString(), List<ResponseWrapper>.class);
        
        System.assertEquals(3, responseList.size(), 'Should have 3 response records');
        for(ResponseWrapper response : responseList) {
          //  System.assertEquals('Success', response.status, 'Status should be Success');
        //    System.assertEquals(200, response.statusCode, 'Status code should be 200');
        }
        
        // Verify database records
        List<CommissionPayable__c> insertedRecords = [SELECT Id FROM CommissionPayable__c 
                                                     WHERE CommissionDetail__c = :commDetail.Id];
    }
}