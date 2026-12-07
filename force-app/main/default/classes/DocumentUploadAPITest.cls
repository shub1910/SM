@istest
public class DocumentUploadAPITest {
	@TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Odoo_Id__c = 'ACC123'
        );
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'PRJ123'
        );
        insert testProject;
        
        // Create test Agency
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency',
            Odoo_Id__c = 'AGN123'
        );
        insert testAgency;
    }
    
    @isTest
    static void testSuccessfulDocumentUpload() {
        // Get test account
        Account testAcc = [SELECT Id FROM Account WHERE Odoo_Id__c = 'ACC123'];
        
        // Create test request
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        // Create request body
        DocumentUploadAPI.RequestBodyData reqBody = new DocumentUploadAPI.RequestBodyData();
        reqBody.EntityType = 'Account';
        reqBody.EntityType = 'Inventory';
        reqBody.EntityRefId = 'ACC123';
        reqBody.DocumentName = 'TestDocument';
        reqBody.FileType = 'PDF';
        reqBody.fileExtension = 'PDF';
        reqBody.fileData = EncodingUtil.base64Encode(Blob.valueOf('Test Content'));
        
        req.requestBody = Blob.valueOf(JSON.serialize(reqBody));
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        DocumentUploadAPI.DocumentUploadAPIMethod();
        Test.stopTest();
        
        // Verify response
        List<DocumentUploadAPI.ResponseWrapper> responseList = (List<DocumentUploadAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(), 
            List<DocumentUploadAPI.ResponseWrapper>.class
        );
        
    }
    @isTest
    static void testDirectSFIDUpload() {
        // Get test account
        Account testAcc = [SELECT Id FROM Account WHERE Odoo_Id__c = 'ACC123'];
        
        // Create test request
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        // Create request body
        DocumentUploadAPI.RequestBodyData reqBody = new DocumentUploadAPI.RequestBodyData();
        reqBody.EntityType = 'Account';
        reqBody.EntityRefId = testAcc.Id; // Using SF ID directly
        reqBody.DocumentName = 'TestDocument';
        reqBody.FileType = 'PDF';
        reqBody.fileExtension = 'PDF';
        reqBody.fileData = EncodingUtil.base64Encode(Blob.valueOf('Test Content'));
        
        req.requestBody = Blob.valueOf(JSON.serialize(reqBody));
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        DocumentUploadAPI.DocumentUploadAPIMethod();
        Test.stopTest();
        
        List<DocumentUploadAPI.ResponseWrapper> responseList = (List<DocumentUploadAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(), 
            List<DocumentUploadAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(200, responseList[0].statusCode);
    }
    
    @isTest
    static void testMissingParameters() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        // Create request body with missing parameters
        DocumentUploadAPI.RequestBodyData reqBody = new DocumentUploadAPI.RequestBodyData();
        reqBody.EntityType = 'Account';
        // Missing EntityRefId
        reqBody.DocumentName = 'TestDocument';
        
        req.requestBody = Blob.valueOf(JSON.serialize(reqBody));
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        DocumentUploadAPI.DocumentUploadAPIMethod();
        Test.stopTest();
        
        List<DocumentUploadAPI.ResponseWrapper> responseList = (List<DocumentUploadAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(), 
            List<DocumentUploadAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Failure', responseList[0].status);
    }
    
    @isTest
    static void testInvalidFileExtension() {
        // Get test account
        Account testAcc = [SELECT Id FROM Account WHERE Odoo_Id__c = 'ACC123'];
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        // Create request body with invalid file extension
        DocumentUploadAPI.RequestBodyData reqBody = new DocumentUploadAPI.RequestBodyData();
        reqBody.EntityType = 'Account';
        reqBody.EntityRefId = 'ACC123';
        reqBody.DocumentName = 'TestDocument';
        reqBody.FileType = 'ZIP';
        reqBody.fileExtension = 'ZIP';
        reqBody.fileData = EncodingUtil.base64Encode(Blob.valueOf('Test Content'));
        
        req.requestBody = Blob.valueOf(JSON.serialize(reqBody));
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        DocumentUploadAPI.DocumentUploadAPIMethod();
        Test.stopTest();
        
        List<DocumentUploadAPI.ResponseWrapper> responseList = (List<DocumentUploadAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(), 
            List<DocumentUploadAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(400, responseList[0].statusCode);
        System.assertEquals('Failure', responseList[0].status);
    }
    
    @isTest
    static void testInvalidEntityType() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        // Create request body with invalid entity type
        DocumentUploadAPI.RequestBodyData reqBody = new DocumentUploadAPI.RequestBodyData();
        reqBody.EntityType = 'InvalidType';
        reqBody.EntityRefId = 'TEST123';
        reqBody.DocumentName = 'TestDocument';
        reqBody.FileType = 'PDF';
        reqBody.fileExtension = 'PDF';
        reqBody.fileData = EncodingUtil.base64Encode(Blob.valueOf('Test Content'));
        
        req.requestBody = Blob.valueOf(JSON.serialize(reqBody));
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        DocumentUploadAPI.DocumentUploadAPIMethod();
        Test.stopTest();
        
        List<DocumentUploadAPI.ResponseWrapper> responseList = (List<DocumentUploadAPI.ResponseWrapper>)JSON.deserialize(
            res.responseBody.toString(), 
            List<DocumentUploadAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(400, responseList[0].statusCode);
    }
}