@IsTest
private class DocumentBlobAPITest {
    
    private static ContentVersion createTestContent() {
        ContentVersion cv = new ContentVersion(
            Title = 'TestDoc.pdf',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Sample file content'),
            IsMajorVersion = true
        );
        insert cv;
        
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        return cv;
    }

    @IsTest
    static void test_getDocumentBlob_Success() {
        ContentVersion cv = createTestContent();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';
        req.addParameter('documentId', cv.ContentDocumentId);

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        DocumentBlobAPI.getDocumentBlob();

        // Assert
        System.assertEquals(200, res.statusCode, 'Should return 200 for valid document');
        System.assert(res.responseBody != null, 'Response body should contain blob data');
        System.assert(res.headers.get('Content-Type') == 'application/octet-stream');
        System.assert(res.headers.get('Content-Disposition').contains('TestDoc.pdf'));
    }

    @IsTest
    static void test_getDocumentBlob_MissingParam() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        DocumentBlobAPI.getDocumentBlob();

        // Assert
        System.assertEquals(400, res.statusCode, 'Should return 400 when documentId missing');
        System.assert(res.responseBody.toString().contains('Missing required parameter'));
    }

    @IsTest
    static void test_getDocumentBlob_NotFound() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';
        req.addParameter('documentId', 'fakeId123');

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        DocumentBlobAPI.getDocumentBlob();

        // Assert
        System.assertEquals(404, res.statusCode, 'Should return 404 for invalid documentId');
        System.assert(res.responseBody.toString().contains('Document not found'));
    }

    @IsTest
    static void test_getDocumentBlob_ExceptionHandling() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';
        req.addParameter('documentId', null);

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        try {
            DocumentBlobAPI.getDocumentBlob();
        } catch (Exception e) {
            System.assert(false, 'Exception should be handled within the method');
        }

        // Assert
        System.assertEquals(400, res.statusCode, 'Missing documentId should trigger 400');
    }
}