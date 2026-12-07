@isTest
private class S3DocumentMigrateActionTest {

    private class S3Mock implements HttpCalloutMock {
        public Integer statusCode;
        public String body;
        public S3Mock(Integer sc, String b) { 
            this.statusCode = sc; 
            this.body = b; 
        }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(body);
            return res;
        }
    }

    @TestSetup
    static void setup() {
        // Create a parent record (Account) to link the document to.
        // Account is a valid picklist value in DocLink__c.Object__c
        Account acc = new Account(Name = 'Test S3 Account');
        insert acc;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.pdf',
            VersionData = Blob.valueOf('Test Content Data'),
            Document_Type__c = 'Passport' // valid typical value
        );
        insert cv;
        
        Id cdId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1].ContentDocumentId;
        
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cdId,
            LinkedEntityId = acc.Id,
            ShareType = 'V'
        );
        insert cdl;
    }

    @isTest
    static void testMigrateFromFlow() {
        // Set mock callout for the S3 upload
        Test.setMock(HttpCalloutMock.class, new S3Mock(200, 'OK'));
        
        List<ContentVersion> cvs = [SELECT ContentDocumentId FROM ContentVersion WHERE Title = 'Test Document' LIMIT 1];
        System.assert(!cvs.isEmpty(), 'Test ContentVersion should exist');
        String cdId = cvs[0].ContentDocumentId;
        
        List<List<String>> inputIdsList = new List<List<String>>();
        List<String> innerList = new List<String>{ cdId };
        inputIdsList.add(innerList);
        
        Test.startTest();
        // This will enqueue the @future method migrateFromFlowFuture
        S3DocumentMigrateAction.migrateFromFlow(inputIdsList);
        Test.stopTest();
        
        // After stopTest(), all async @future calls have completed
        List<Document_Repo__c> docs = [SELECT Id, Migreated_Doc_Id__c, Upload_Status__c FROM Document_Repo__c];
        System.assert(!docs.isEmpty(), 'A Document_Repo__c record should have been created by the future method');
        System.assertEquals('Success', docs[0].Upload_Status__c, 'The document upload status should be Success');
        System.assertEquals(cdId, docs[0].Migreated_Doc_Id__c, 'The migrated ContentDocumentId should match the original file');
    }
}