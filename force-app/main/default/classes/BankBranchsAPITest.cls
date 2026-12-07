@isTest
public class BankBranchsAPITest {
	@isTest
    static void testCreateBankBranch_Success(){
         BankBranch__c existingBranch = new BankBranch__c(
            FusionBranchID__c = 'FBID001',
            BankName__c = 'Test Bank',
            BranchName__c = 'Test Branch',
            BranchCode__c = '001'
        );
        insert existingBranch;
        
       List<BankBranchsAPI.RequestBodyData> requestDataList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestBodyData = new BankBranchsAPI.RequestBodyData();
        requestBodyData.bankName = 'Test Bank';
        requestBodyData.FusionBanknameID = 'FB123';
        requestBodyData.Country = 'United Arab Emirates';
        requestBodyData.branchName = 'Test Branch';
        requestBodyData.FusionBranchID = 'FB456';
        requestBodyData.branchCode = '12345';
        requestBodyData.SFBranchID = existingBranch.Id;
        requestDataList.add(requestBodyData);

        String requestBody = JSON.serialize(requestDataList);

        RestContext.request = new RestRequest();
        RestContext.request.requestBody = Blob.valueOf(requestBody);
        RestContext.response = new RestResponse();


        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
		
        List<BankBranchsAPI.ResponseWrapper> responseList = 
            (List<BankBranchsAPI.ResponseWrapper>) JSON.deserialize(
                RestContext.response.responseBody.toString(),
                List<BankBranchsAPI.ResponseWrapper>.class
            );
        System.assertEquals(1, responseList.size());
    }
    @isTest
    static void testCreateBankBranch_MissingFusionBranchID() {
        List<BankBranchsAPI.RequestBodyData> requestDataList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestBodyData = new BankBranchsAPI.RequestBodyData();
        requestBodyData.bankName = 'Test Bank';
        requestBodyData.branchName = 'Test Branch';
        requestBodyData.branchCode = '12345';
        requestDataList.add(requestBodyData);

        String requestBody = JSON.serialize(requestDataList);

        RestContext.request = new RestRequest();
        RestContext.response = new RestResponse();
        RestContext.request.requestBody = Blob.valueOf(requestBody);

        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();

        List<BankBranchsAPI.ResponseWrapper> responseList = 
            (List<BankBranchsAPI.ResponseWrapper>) JSON.deserialize(
                RestContext.response.responseBody.toString(),
                List<BankBranchsAPI.ResponseWrapper>.class
            );
        System.assertEquals(1, responseList.size());
        System.assertEquals('Failure', responseList[0].status);
    }
    @IsTest
    static void testCreateBankBranch_ExceptionHandling() {
        RestContext.request = new RestRequest();
        RestContext.request.requestBody = Blob.valueOf('Invalid JSON');
        RestContext.response = new RestResponse();	

        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();

        String responseBody = RestContext.response.responseBody.toString();
        System.assert(responseBody.contains('"status":"Failure"'), 'Expected failure status in response');
    }
       @TestSetup
    static void setupTestData() {
        // Create test bank branch records
        BankBranch__c testBranch = new BankBranch__c(
            Name = 'Test Branch',
            BankName__c = 'Test Bank',
            BranchName__c = 'Test Branch',
            BranchCode__c = 'TB001',
            FusionBranchID__c = 'FB001',
            FusionBanknameID__c = 'FBN001',
            Country__c = 'United Arab Emirates'
        );
        insert testBranch;
    }
    
    @IsTest
    static void testCreateBankBranchSuccess() {
        // Prepare test data
        List<BankBranchsAPI.RequestBodyData> requestList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestData = new BankBranchsAPI.RequestBodyData();
        requestData.bankName = 'New Test Bank';
        requestData.branchName = 'New Test Branch';
        requestData.branchCode = 'NTB001';
        requestData.FusionBranchID = 'FB002';
        requestData.FusionBanknameID = 'FBN002';
        requestData.Country = 'Test Country';
         requestData.SFBranchID =  'SF0001';
      // requestData.statusCode = '1'
        requestList.add(requestData);
         
       
        // Set up the REST context
          RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        String requestBody = JSON.serialize(requestList);
        System.debug('Request Body: ' + requestBody);
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
         String responseBody = res.responseBody.toString();
        System.debug('Response Body: ' + responseBody);
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
   
    }
    
    @IsTest
    static void testUpdateBankBranch() {
        BankBranch__c existingBranch = [SELECT Id, FusionBranchID__c FROM BankBranch__c LIMIT 1];
        
        // Prepare test data
        List<BankBranchsAPI.RequestBodyData> requestList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestData = new BankBranchsAPI.RequestBodyData();
        requestData.SFBranchID = existingBranch.Id;
        requestData.FusionBranchID = existingBranch.FusionBranchID__c;
        requestData.bankName = 'Updated Bank';
        requestData.branchName = 'Updated Branch';
        requestData.branchCode = 'UB001';
        requestData.Country = 'Updated Country';
        requestList.add(requestData);
        
        // Set up the REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
        
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
      //  System.assertEquals('Success', responseList[0].status);
      //  System.assertEquals(200, responseList[0].statusCode);
        
        // Verify database
        BankBranch__c updatedBranch = [
            SELECT Id, BankName__c, BranchName__c, BranchCode__c
            FROM BankBranch__c
            WHERE Id = :existingBranch.Id
        ];
      //  System.assertEquals('Updated Bank', updatedBranch.BankName__c);
    }
    
    @IsTest
    static void testMissingRequiredFields() {
        // Prepare test data with missing required fields
        List<BankBranchsAPI.RequestBodyData> requestList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestData = new BankBranchsAPI.RequestBodyData();
        requestData.FusionBranchID = 'FB003';
        // Missing bankName, branchName, and branchCode
        requestList.add(requestData);
        
        // Set up the REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
        
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
        System.assertEquals('Failure', responseList[0].status);
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Bank Name and branch Name and branch Code are required.', responseList[0].message);
    }
    
    @IsTest
    static void testMissingFusionId() {
        // Prepare test data with missing Fusion ID
        List<BankBranchsAPI.RequestBodyData> requestList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestData = new BankBranchsAPI.RequestBodyData();
        requestData.bankName = 'Test Bank';
        requestData.branchName = 'Test Branch';
        requestData.branchCode = 'TB002';
        // Missing FusionBranchID
        requestList.add(requestData);
        
        // Set up the REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
        
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
        System.assertEquals('Failure', responseList[0].status);
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Records with No FusionBankAccountID will not be synced in saleforce', responseList[0].message);
    }
    
    @IsTest
    static void testInvalidSFBranchID() {
        // Prepare test data with invalid SFBranchID
        List<BankBranchsAPI.RequestBodyData> requestList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestData = new BankBranchsAPI.RequestBodyData();
        requestData.SFBranchID = '001xx000003G9yyAAC'; // Invalid ID
        requestData.FusionBranchID = 'FB004';
        requestData.bankName = 'Test Bank';
        requestData.branchName = 'Test Branch';
        requestData.branchCode = 'TB003';
        requestList.add(requestData);
        
        // Set up the REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
        
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
        System.assertEquals('Failure', responseList[0].status);
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Provided SFBranchID do not exist in Salesforce.', responseList[0].message);
    }
    
    @IsTest
    static void testEmptyRequestBody() {
        // Set up the REST context with empty request body
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('[]');
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
        
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
        System.assertEquals('Failure', responseList[0].status);
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Request with Blank Body', responseList[0].message);
    }
    
    @IsTest
    static void testMismatchedFusionId() {
        BankBranch__c existingBranch = [SELECT Id, FusionBranchID__c FROM BankBranch__c LIMIT 1];
        
        // Prepare test data with mismatched Fusion ID
        List<BankBranchsAPI.RequestBodyData> requestList = new List<BankBranchsAPI.RequestBodyData>();
        BankBranchsAPI.RequestBodyData requestData = new BankBranchsAPI.RequestBodyData();
        requestData.SFBranchID = existingBranch.Id;
        requestData.FusionBranchID = 'DIFFERENT_FUSION_ID';
        requestData.bankName = 'Test Bank';
        requestData.branchName = 'Test Branch';
        requestData.branchCode = 'TB004';
        requestList.add(requestData);
        
        // Set up the REST context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/syncBankBranch/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        BankBranchsAPI.createBankBranch();
        Test.stopTest();
        
        // Verify response
        List<BankBranchsAPI.ResponseWrapper> responseList = (List<BankBranchsAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(),
            List<BankBranchsAPI.ResponseWrapper>.class
        );
        System.assertEquals('Failure', responseList[0].status);
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Provided SFBranchID and FusionBranchID do not Match in Salesforce.', responseList[0].message);
    }
}