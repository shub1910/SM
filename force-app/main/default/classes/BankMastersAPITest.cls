@isTest
public class BankMastersAPITest {
	/*@IsTest
    static void testCreateBankMaster_ValidRequest() {
        // Set up mock data for related objects
        BankBranch__c bankBranch = new BankBranch__c(FusionBranchID__c = 'BR001');
        insert bankBranch;

        Project__c project = new Project__c(Project_Code__c = 'PC001', Name = 'Test Project');
        insert project;

        // Prepare test request data (valid)
        BankMastersAPI.RequestBodyData requestData = new BankMastersAPI.RequestBodyData();
        requestData.FusionBankAccountID = 'FB001';
        requestData.FusionBranchID = 'BR001';
        requestData.accountName = 'Test Account';
        requestData.AccountNumber = '123456789';
        requestData.CurrencyType = 'USD';
        requestData.accountType = 'Savings';
        requestData.iban = 'IBAN12345';
        requestData.active = 'Yes';
        requestData.multicurrencyAccount = 'No';
        requestData.LegalEntity = 'Legal Entity Test';
        requestData.ProjectCodeOracleID = 'PC001';

        List<BankMastersAPI.RequestBodyData> requestDataList = new List<BankMastersAPI.RequestBodyData>{ requestData };

        // Serialize the request data to JSON
        String requestBody = JSON.serialize(requestDataList);

        // Set the mock REST request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        req.httpMethod = 'POST';
        RestContext.request = req;

        // Set the mock REST response
        RestResponse res = new RestResponse();
        RestContext.response = res;

        // Call the method
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();

        // Verify the response
        String responseBody = res.responseBody.toString();
        System.assert(responseBody.contains('Success'), 'Expected a successful response');
        System.assert(responseBody.contains('FB001'), 'Expected the FusionBankAccountID in the response');

        // Verify database changes
        Bank_Master__c createdBankMaster = [SELECT Id, FusionBankAccountID__c, Account_Name__c FROM Bank_Master__c WHERE FusionBankAccountID__c = 'FB001' LIMIT 1];
        System.assertNotEquals(null, createdBankMaster, 'Expected a Bank Master record to be created');
        System.assertEquals('Test Account', createdBankMaster.Account_Name__c, 'Expected Account Name to match');
    }*/
       @TestSetup
    static void setupTestData() {
        // Create test Bank Branch
        BankBranch__c testBranch = new BankBranch__c(
            Name = 'Test Branch',
            FusionBranchID__c = 'BRANCH001'
        );
        insert testBranch;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            OracleProjectId__c = 'PROJ001'
        );
        insert testProject;
        
        // Create test Bank Master
        Bank_Master__c testBank = new Bank_Master__c(
            Name = 'Test Bank Account',
            FusionBankAccountID__c = 'BANK001',
            Bank_Branch__c = testBranch.Id,
            Project__c = testProject.Id,
            Account_Name__c = 'Test Account',
            Account__c = '12345',
            Account_Type__c = 'Current Account',
            Currency__c = 'USD',
            IBAN__c = 'TEST123',
            Active__c = true,
            Multicurrency__c = false,
            LegalEntity__c = 'Test Entity'
        );
        insert testBank;
    }
    
    @IsTest
    static void testCreateBankMaster_Success() {
        // Prepare test data
        List<BankMastersAPI.RequestBodyData> requestList = new List<BankMastersAPI.RequestBodyData>();
        BankMastersAPI.RequestBodyData reqData = new BankMastersAPI.RequestBodyData();
        reqData.FusionBranchID = 'BRANCH001';
        reqData.FusionBankAccountID = 'BANK001';
        reqData.accountName = 'New Test Account';
        reqData.AccountNumber = '67890';
        reqData.CurrencyType = 'EUR';
        reqData.accountType = 'Current Account';
        reqData.iban = 'TEST456';
        reqData.active = 'Yes';
        reqData.multicurrencyAccount = 'No';
        reqData.LegalEntity = 'New Test Entity';
        reqData.OracleProjectId = 'PROJ001';
        reqData.bankName = 'ADCB';
        requestList.add(reqData);
        
        // Prepare RestRequest
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        system.debug('responseBody======>'+responseBody);
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
    
        
        // Verify database
        Bank_Master__c insertedRecord = [
            SELECT Id, Name, FusionBankAccountID__c, Account_Name__c 
            FROM Bank_Master__c 
            WHERE FusionBankAccountID__c = 'BANK001'
            LIMIT 1
        ];
    }
    
    @IsTest
    static void testCreateBankMaster_Update() {
        // Get existing Bank Master record
        Bank_Master__c existingBank = [SELECT Id FROM Bank_Master__c WHERE FusionBankAccountID__c = 'BANK001' LIMIT 1];
        
        // Prepare test data
        List<BankMastersAPI.RequestBodyData> requestList = new List<BankMastersAPI.RequestBodyData>();
        BankMastersAPI.RequestBodyData reqData = new BankMastersAPI.RequestBodyData();
        reqData.SFID = existingBank.Id;
        reqData.FusionBranchID = 'BRANCH001';
        reqData.FusionBankAccountID = 'BANK001';
        reqData.accountName = 'Updated Test Account';
        reqData.AccountNumber = '13579';
        reqData.CurrencyType = 'GBP';
        reqData.accountType = 'Current Account';
        reqData.iban = 'TEST789';
        reqData.active = 'No';
        reqData.multicurrencyAccount = 'Yes';
        reqData.LegalEntity = 'Updated Test Entity';
        reqData.OracleProjectId = 'PROJ001';
        requestList.add(reqData);
        system.debug('requestList====> '+requestList);
        // Prepare RestRequest
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        system.debug('req.requestBody ======>'+req.requestBody);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
                
        // Verify database
        Bank_Master__c updatedRecord = [
            SELECT Id, Name, Account_Name__c, Active__c, Multicurrency__c 
            FROM Bank_Master__c 
            WHERE Id = :existingBank.Id
        ];

        Set<Id> idSet = new Set<Id> ();
        idSet.add(updatedRecord.Id);
        BankMastersAPI.convertSetIdToListString(idSet);

    }
    
    @IsTest
    static void testCreateBankMaster_InvalidBranch() {
        // Prepare test data with invalid branch
        List<BankMastersAPI.RequestBodyData> requestList = new List<BankMastersAPI.RequestBodyData>();
        BankMastersAPI.RequestBodyData reqData = new BankMastersAPI.RequestBodyData();
        reqData.FusionBranchID = 'INVALID_BRANCH';
        reqData.FusionBankAccountID = 'BANK003';
        reqData.accountName = 'Test Account';
        reqData.OracleProjectId = 'PROJ001';
        requestList.add(reqData);
        
        // Prepare RestRequest
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
    
    }
    
    @IsTest
    static void testCreateBankMaster_InvalidProject() {
        // Prepare test data with invalid project
        List<BankMastersAPI.RequestBodyData> requestList = new List<BankMastersAPI.RequestBodyData>();
        BankMastersAPI.RequestBodyData reqData = new BankMastersAPI.RequestBodyData();
        reqData.FusionBranchID = 'BRANCH001';
        reqData.FusionBankAccountID = 'BANK003';
        reqData.accountName = 'Test Account';
        reqData.OracleProjectId = 'INVALID_PROJECT';
        requestList.add(reqData);
        
        // Prepare RestRequest
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(1, responses.size());
        System.assertEquals('Failure', responses[0].status);
        System.assertEquals(400, responses[0].statusCode);
        System.assert(responses[0].message.contains('Provided OracleProjectId do not exist'));
    }
    
    @IsTest
    static void testCreateBankMaster_MissingRequiredFields() {
        // Prepare test data with missing required fields
        List<BankMastersAPI.RequestBodyData> requestList = new List<BankMastersAPI.RequestBodyData>();
        BankMastersAPI.RequestBodyData reqData = new BankMastersAPI.RequestBodyData();
        reqData.accountName = 'Test Account';
        requestList.add(reqData);
        
        // Prepare RestRequest
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(1, responses.size());
        System.assertEquals('Failure', responses[0].status);
        System.assertEquals(400, responses[0].statusCode);
        System.assert(responses[0].message.contains('Records with No FusionBankAccountID will not be synced in saleforce'));
    }
    
    @IsTest
    static void testCreateBankMaster_EmptyRequest() {
        // Prepare empty request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf('[]');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(1, responses.size());
        System.assertEquals('Failure', responses[0].status);
        System.assertEquals(400, responses[0].statusCode);
        System.assertEquals('Request with Blank Body', responses[0].message);
    }
    
    @IsTest
    static void testCreateBankMaster_InvalidJson() {
        // Prepare invalid JSON request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf('{invalid json}');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        BankMastersAPI.createBankMaster();
        Test.stopTest();
        
        // Verify response
        String responseBody = RestContext.response.responseBody.toString();
        List<BankMastersAPI.ResponseWrapper> responses = (List<BankMastersAPI.ResponseWrapper>)JSON.deserialize(
            responseBody, 
            List<BankMastersAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(1, responses.size());
        System.assertEquals('Failure', responses[0].status);
        System.assertEquals(400, responses[0].statusCode);
        System.assert(responses[0].message.contains('JSON'));
    }

}