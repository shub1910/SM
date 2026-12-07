@RestResource(urlMapping='/documentblob/*')
global with sharing class DocumentBlobAPI {

    @HttpGet
    global static void getDocumentBlob() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        try {
            String docId = req.params.get('documentId');

            if (String.isBlank(docId)) {
                res.statusCode = 400;
                res.responseBody = Blob.valueOf('Missing required parameter: documentId');
                return;
            }

            ContentVersion version = [
                SELECT Id, Title, VersionData, ContentDocumentId
                FROM ContentVersion
                WHERE ContentDocumentId = :docId
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            res.addHeader('Content-Type', 'application/octet-stream');
            res.addHeader('Content-Disposition', 'attachment; filename="' + version.Title + '"');

            res.responseBody = version.VersionData;
            res.statusCode = 200;

        } catch (QueryException qe) {
            res.statusCode = 404;
            res.responseBody = Blob.valueOf('Document not found for ID: ' + req.params.get('documentId'));
        } catch (Exception ex) {
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Unexpected error: ' + ex.getMessage());
        }
    }
}