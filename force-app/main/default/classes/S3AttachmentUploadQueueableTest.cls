@isTest
private class S3AttachmentUploadQueueableTest {

    private class S3Mock implements HttpCalloutMock {
        private Integer statusCode;
        private String body;
        S3Mock(Integer sc, String b) { this.statusCode = sc; this.body = b; }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(body);
            return res;
        }
    }

    private static Document_Repo__c makeDoc() {
        Document_Repo__c doc = new Document_Repo__c();
        doc.File_Name__c         = 'test.pdf';
        doc.File_Display_Name__c = 'Test';
        doc.Document_Type__c     = 'General';
        doc.Folder_Path__c       = 'General/2025/04';
        insert doc;
        return doc;
    }

    private static S3Service.UploadRequest buildReq(Id docId, String fileName, String data) {
        S3Service.UploadRequest req = new S3Service.UploadRequest();
        req.documentId  = docId;
        req.fileName    = fileName;
        req.base64Data  = EncodingUtil.base64Encode(Blob.valueOf(data));
        req.contentType = 'application/pdf';
        return req;
    }

    @isTest
    static void testExecuteEmptyRequests() {
        Test.startTest();
        new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>()).execute(null);
        Test.stopTest();
    }

    @isTest
    static void testExecuteNullDocId() {
        S3Service.UploadRequest req = buildReq(null, 'test.pdf', 'data');
        Test.startTest();
        new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }).execute(null);
        Test.stopTest();
    }

    @isTest
    static void testExecuteSuccess() {
        Document_Repo__c doc = makeDoc();
        S3Service.UploadRequest req = buildReq(doc.Id, 'test.pdf', 'pdfdata');

        Test.setMock(HttpCalloutMock.class, new S3Mock(200, 'OK'));
        Test.startTest();
        new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }).execute(null);
        Test.stopTest();
    }

    @isTest
    static void testExecuteUploadFail() {
        Document_Repo__c doc = makeDoc();
        S3Service.UploadRequest req = buildReq(doc.Id, 'test.pdf', 'data');

        Test.setMock(HttpCalloutMock.class, new S3Mock(403, 'Forbidden'));
        Test.startTest();
        try {
            new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }).execute(null);
        } catch (Exception e) { /* coverage */ }
        Test.stopTest();
    }

    @isTest
    static void testExecuteRetryableError() {
        Document_Repo__c doc = makeDoc();
        S3Service.UploadRequest req = buildReq(doc.Id, 'test.pdf', 'data');

        Test.setMock(HttpCalloutMock.class, new S3Mock(503, 'Unavailable'));
        Test.startTest();
        try {
            new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }).execute(null);
        } catch (Exception e) { /* coverage */ }
        Test.stopTest();
    }

    @isTest
    static void testExecuteCatchBlock() {
        Document_Repo__c doc = makeDoc();
        S3Service.UploadRequest req = buildReq(doc.Id, 'bad.exe', 'data');

        Test.startTest();
        new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }).execute(null);
        Test.stopTest();
    }

    @isTest
    static void testExecuteMultipleRequests() {
        Document_Repo__c doc1 = makeDoc();
        Document_Repo__c doc2 = new Document_Repo__c(
            File_Name__c = 'b.pdf', File_Display_Name__c = 'B',
            Document_Type__c = 'General', Folder_Path__c = 'General/2025/04'
        );
        insert doc2;

        S3Service.UploadRequest r1 = buildReq(doc1.Id, 'test.pdf', 'data1');
        S3Service.UploadRequest r2 = buildReq(doc2.Id, 'b.pdf',    'data2');

        Test.setMock(HttpCalloutMock.class, new S3Mock(200, 'OK'));
        Test.startTest();
        new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ r1, r2 }).execute(null);
        Test.stopTest();
    }

    @isTest
    static void testEnqueueJobCoverage() {
        Test.setMock(HttpCalloutMock.class, new S3Mock(200, 'OK'));
        Document_Repo__c doc = makeDoc();
        S3Service.UploadRequest req = buildReq(doc.Id, 'test.pdf', 'data');

        Test.startTest();
        System.enqueueJob(new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }));
        Test.stopTest();
    }
}