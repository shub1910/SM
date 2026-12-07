@isTest
Public class DocumentListUploadFileControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test Lead
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            MobilePhone = '12345678',
            Email = 'test@example.com',
            Status = 'New'
        );
        insert testLead;
        
        
        // Create test Document
        Document__c doc = new Document__c(
            Document_Type__c = 'Test Type',
            Lead__c = testLead.Id,
            FileExtension__c = 'pdf'
        );
        insert doc;
        
        // Create ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test File';
        cv.PathOnClient = 'TestFile.pdf';
        cv.VersionData = Blob.valueOf('Test file  Content');
        cv.IsMajorVersion = true;
        insert cv;
        
        // Get ContentDocument Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create ContentDocumentLink
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = doc.Id;
        cdl.ShareType = 'V';
        insert cdl;
    }
    @isTest
    static void testGetLeadId() {
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Test.startTest();
        String leadName = DocumentListUploadFileController.getLeadId(testLead.Id);
        Test.stopTest();
        System.assertEquals('Test Lead', leadName, 'Lead name should match');
    }
    
    @isTest
    static void testGetObjectName() {
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Test.startTest();
        String objName = DocumentListUploadFileController.getObjectName(testLead.Id);
        Test.stopTest();
        System.assertEquals('Lead__c', objName, 'Object name should be Lead__c');
    }
    
    @isTest
    static void testGetData() {
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Test.startTest();
        List<DocumentWrapper> docs = DocumentListUploadFileController.getData(testLead.Id);
        Test.stopTest();
        System.assertNotEquals(0, docs.size(), 'Should return at least one document');
        System.assertEquals('Test Type', docs[0].documentType, 'Document type should match');
    }
    
    @isTest
    static void testGetContentVersionBlob() {
        ContentVersion cv = [SELECT Id FROM ContentVersion LIMIT 1];
        Test.startTest();
        Blob content = DocumentListUploadFileController.getContentVersionBlob(cv.Id);
        Test.stopTest();
        System.assertNotEquals(null, content, 'Content should not be null');
    }
    
    @isTest
    static void testGetContentVersionBlobs() {
        ContentVersion cv = [SELECT Id FROM ContentVersion LIMIT 1];
        List<Id> cvIds = new List<Id>{cv.Id};
        Test.startTest();
        Map<Id, Blob> contents = DocumentListUploadFileController.getContentVersionBlobs(cvIds);
        Test.stopTest();
        System.assertEquals(1, contents.size(), 'Should return one content version');
        System.assert(contents.containsKey(cv.Id), 'Should contain the test content version');
    }
    
    @isTest
    static void testGetUploadedFilesSize() {
        ContentVersion cv = [SELECT Id FROM ContentVersion LIMIT 1];
        List<Id> cvIds = new List<Id>{cv.Id};
        Test.startTest();
        Map<Id, String> sizes = DocumentListUploadFileController.getUploadedFilesSize(cvIds);
        Test.stopTest();
        System.assertEquals(1, sizes.size(), 'Should return one file size');
        System.assert(sizes.containsKey(cv.Id), 'Should contain the test content version');
    }
    
    @isTest
    static void testUploadData() {
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
		ContentVersion cv = [SELECT Id FROM ContentVersion LIMIT 1];
        
        DocumentWrapper wrapper = new DocumentWrapper();
        wrapper.documentNumber = 'DOC-001';
        wrapper.documentType = 'Test Type';
        wrapper.sObjectName = 'Lead__c';
        wrapper.sObjId = testLead.Id;
        wrapper.documentName = 'Test Document';
        wrapper.fileType = 'pdf';
        wrapper.contentVersionId = cv.Id;
        wrapper.leadId = 'TEST-001';
        
        List<DocumentWrapper> wrappers = new List<DocumentWrapper>{wrapper};
        String jsonData = JSON.serialize(wrappers);
        
        Test.startTest();
        String result = DocumentListUploadFileController.uploadData(jsonData);
        Test.stopTest();
        
      ///  System.assert(result.contains('Success'), 'Should return success message');
    }
    
    @isTest
    static void testUploadDataAndReturnDocuments() {
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        DocumentWrapper wrapper = new DocumentWrapper();
        wrapper.documentNumber = 'DOC-001';
        wrapper.documentType = 'Test Type';
        wrapper.sObjectName = 'Lead__c';
        wrapper.sObjId = testLead.Id;
        wrapper.documentName = 'Test Document';
        wrapper.fileType = 'pdf';
        wrapper.contentVersionId = [SELECT Id FROM ContentVersion LIMIT 1].Id;
        wrapper.leadId = 'TEST-001';
        
        List<DocumentWrapper> wrappers = new List<DocumentWrapper>{wrapper};
        String jsonData = JSON.serialize(wrappers);
        
        Test.startTest();
        List<Document__c> docs = DocumentListUploadFileController.uploadDataAndReturnDocuments(jsonData, 'Test Type');
        Test.stopTest();
        
        System.assertNotEquals(null, docs, 'Should return document list');
        System.assertNotEquals(0, docs.size(), 'Should return at least one document');
    }
    
    @isTest
    static void testUploadOtherData() {
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        ContentVersion cv = [SELECT Id FROM ContentVersion LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        Test.startTest();
        String result = DocumentListUploadFileController.uploadOtherData(
            cv.Id,
            'Test File',
            doc.Id,
            testLead.Id,
            'pdf'
        );
        Test.stopTest();
        
        System.assert(result.contains('Success'), 'Should return success message');
    }
    
    @isTest
    static void testGetPreviewURL() {
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        Test.startTest();
        String url = DocumentListUploadFileController.getPriviewURL(doc.Id);
        Test.stopTest();
    }
    @isTest
    static void testUpdateContentVersion() {
        ContentVersion cv = [SELECT Id FROM ContentVersion LIMIT 1];
        Test.startTest();
        String result = DocumentListUploadFileController.updateContentVersion(cv.Id, 'Updated Type');
        Test.stopTest();
        System.assertEquals(cv.Id, result, 'Should return the content version Id');
    }
    
    @isTest
    static void testUpdateAgency() {
        // Create test Agency
        Agency__c agency = new Agency__c();
        insert agency;
        
        Test.startTest();
        String result = DocumentListUploadFileController.updateAgency(agency.Id, 'Test Bank');
        Test.stopTest();
        
        Agency__c updatedAgency = [SELECT Other_Bank_Value__c, Other_Bank_Attribute__c FROM Agency__c WHERE Id = :agency.Id];
        System.assertEquals('Test Bank', updatedAgency.Other_Bank_Value__c, 'Bank value should be updated');
        System.assertEquals('Others', updatedAgency.Other_Bank_Attribute__c, 'Bank attribute should be updated');
    }
    
     @isTest
    static void testGetUploadedFileSize() {
  
        ContentVersion contentVersionSmall = new ContentVersion(
            Title = 'TestFileSmall',
            PathOnClient = 'TestFileSmall.txt',
            VersionData = Blob.valueOf('Sample')
          
        );
        insert contentVersionSmall;

        ContentVersion insertedContentVersionSmall = [SELECT Id, ContentSize FROM ContentVersion WHERE Id = :contentVersionSmall.Id LIMIT 1];

        Test.startTest();
        String resultSmall = DocumentListUploadFileController.getUploadedFileSize(insertedContentVersionSmall.Id);
        Test.stopTest();
    
    }
    @isTest
    static void testInsertFileData() {
    
        Buyer__c buyer = new Buyer__c();
        insert buyer;

    
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Sample Content')
           
        );
        insert contentVersion;
        ContentDocument contentDocument = [
            SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :contentVersion.Id
        ];


        Map<String, ContentVersion> documentFileInsertMap = new Map<String, ContentVersion>();
        documentFileInsertMap.put('TestKey', contentVersion);

        Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
        documentInsertMap.put('TestKey', new Document__c());

        Map<String, Map<String, String>> docnametoproofOfPaymentDocMap = new Map<String, Map<String, String>>();
        Map<String, String> proofOfPaymentDocMap = new Map<String, String>{
            'docType' => 'Invoice',
            'fileType' => 'PDF'
        };
        docnametoproofOfPaymentDocMap.put('TestKey', proofOfPaymentDocMap);

        Test.startTest();
        DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap, docnametoproofOfPaymentDocMap, buyer.Id);
        Test.stopTest();
    }
}