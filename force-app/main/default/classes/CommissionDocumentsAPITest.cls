@isTest
public class CommissionDocumentsAPITest {

    @testSetup
    static void setupTestData() {
        // Create test Commission Detail and related Commission Payable record
        Commission_Detail__c commissionDetail = new Commission_Detail__c(Approval_Status__c = 'Inactive');
        insert commissionDetail;

        CommissionPayable__c commissionPayable = new CommissionPayable__c(
            CommissionDetail__c = commissionDetail.Id,
            Status__c = 'Paid',
            Commission_Amount__c = 45
        );
        insert commissionPayable;

        // Create test ContentDocument/Version/Link for GET method
        ContentVersion version = new ContentVersion(
            Title = 'TestFile',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test Content')
        );
        insert version;

        ContentVersion insertedVersion = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :version.Id LIMIT 1];

        ContentDocumentLink link = new ContentDocumentLink(
            LinkedEntityId = commissionDetail.Id,
            ContentDocumentId = insertedVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert link;
    }

    @isTest
    static void testUploadDocuments_success() {
        Commission_Detail__c cd = [SELECT Id FROM Commission_Detail__c LIMIT 1];

        AgencyAPI.AttachmentWrapper wrapper = new AgencyAPI.AttachmentWrapper();
        wrapper.recordId = cd.Id;
        wrapper.base64 = EncodingUtil.base64Encode(Blob.valueOf('test content'));
        wrapper.fileName = 'test.pdf';
        wrapper.documentType = 'PDF';

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/commission-documents/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AgencyAPI.ResponseResults response = CommissionDocumentsAPI.uploadDocuments();
        Test.stopTest();

        System.assertEquals(true, response.isSuccess);
        System.assertEquals(200, response.statusCode);
    }

    @isTest
    static void testUploadDocuments_invalidRecordId() {
        AgencyAPI.AttachmentWrapper wrapper = new AgencyAPI.AttachmentWrapper();
        wrapper.recordId = 'abc';
        wrapper.base64 = EncodingUtil.base64Encode(Blob.valueOf('test content'));
        wrapper.fileName = 'test.pdf';
        wrapper.documentType = 'PDF';

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/commission-documents/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AgencyAPI.ResponseResults response = CommissionDocumentsAPI.uploadDocuments();
        Test.stopTest();

        System.assertEquals(false, response.isSuccess);
        System.assertEquals(400, response.statusCode);
    }

    @isTest
    static void testGetDocuments_success() {
        Commission_Detail__c cd = [SELECT Id FROM Commission_Detail__c LIMIT 1];

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/commission-documents/';
        req.httpMethod = 'GET';
        req.addParameter('id', cd.Id);

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionDocumentsAPI.getDocuments();
        Test.stopTest();

        System.assertNotEquals(null, RestContext.response.responseBody);
    }

    @isTest
    static void testGetDocuments_missingId() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/commission-documents/';
        req.httpMethod = 'GET';

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionDocumentsAPI.getDocuments();
        Test.stopTest();

        System.assertNotEquals(null, RestContext.response.responseBody);
        System.assert(RestContext.response.responseBody.toString().contains('Missing record ID'));
    }
}