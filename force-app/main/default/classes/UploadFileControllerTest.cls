/*
Test Class for UploadFileController

*/
@isTest
public class UploadFileControllerTest {
   @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        EOI__c eoi = new EOI__c(Resident_Type__c = 'UAE',Status__c = 'Pending Documents Upload');
        INSERT eoi;
    }
    @isTest
    static String generateBase64Content() {
        return EncodingUtil.base64Encode(Blob.valueOf('Test Content'));
    }
    
    @isTest
    static void testUploadFile() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        String docType = 'Test Document';
        
        Test.startTest();
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            docType
        );
        Test.stopTest();
        
        System.assertNotEquals(null, contentDocId, 'Content Document Id should not be null');
        
        List<ContentVersion> cvList = [SELECT Id, Title, Document_Type__c 
                                     FROM ContentVersion 
                                     WHERE ContentDocumentId = :contentDocId];
        System.assertEquals(1, cvList.size(), 'Should have created one ContentVersion');
        System.assertEquals(filename, cvList[0].Title, 'File name should match');
        System.assertEquals(docType, cvList[0].Document_Type__c, 'Document type should match');
    }
    
    @isTest
    static void testGetLatestDocument() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        
        // First create a document
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            'Test Document'
        );
        
        Test.startTest();
        String result = UploadFileController.getLatestDocument(
            base64Content,
            'updatedFile.txt',
            acc.Id,
            contentDocId
        );

        UploadFileController.uploadDocument(
            base64Content,
            'updatedFile.txt',
            acc.Id,
            contentDocId
        );

        UploadFileController.deleteFile(contentDocId, acc.Id);
        Test.stopTest();
        
    }
    
    @isTest
    static void testNewVersion() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        
        // First create a document
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            'Test Document'
        );
        
        Test.startTest();
        List<UploadFileController.docWrapper> result = 
            UploadFileController.newVersion(
                base64Content,
                'newVersion.txt',
                contentDocId,
                acc.Id,
                'Updated Document'
            );
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return document wrapper list');
        System.assert(!result.isEmpty(), 'Should have at least one document in the list');
    }
    
    @isTest
    static void testUpdateDocumentType() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        
        // First create a document
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            'Test Document'
        );
        
        Test.startTest();
        String result = UploadFileController.updateDocumentType(
            contentDocId,
            'Updated Type'
        );
        Test.stopTest();
        
        System.assertEquals('Success', result, 'Should return success message');
        
        ContentVersion cv = [SELECT Document_Type__c 
                           FROM ContentVersion 
                           WHERE ContentDocumentId = :contentDocId 
                           AND IsLatest = true];
        System.assertEquals('Updated Type', cv.Document_Type__c, 'Document type should be updated');
    }
    
    @isTest
    static void testGetDocumentListFromContent() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        
        // First create a document
        UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            'Test Document'
        );
        
        Test.startTest();
        List<UploadFileController.docWrapper> result = 
            UploadFileController.getDocumentListfromcontent(acc.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return document wrapper list');
        System.assertEquals(1, result.size(), 'Should have one document in the list');
        System.assertEquals(filename, result[0].name, 'Document name should match');
    }
    
    @isTest
    static void testGetPreviewURLForDoc() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        
        // First create a document
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            'Test Document'
        );
        
        Test.startTest();
        List<ContentVersion> result = 
            UploadFileController.getPriviewURLForDoc(contentDocId);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return ContentVersion list');
        System.assertEquals(1, result.size(), 'Should have one ContentVersion');
        System.assertEquals(filename, result[0].Title, 'File name should match');
    }
    
    @isTest
    static void testUpdateContentVersion() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        
        // First create a document
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            acc.Id, 
            'Test Document'
        );
        
        Test.startTest();
        ContentVersion result = UploadFileController.updateContentVersion(
            base64Content,
            'updatedFile.txt',
            contentDocId
        );
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return updated ContentVersion');
        System.assertEquals('updatedFile.txt', result.Title, 'File name should be updated');
    }
    @isTest
    static void testUpdateEOIStatus(){
        EOI__c eoi = new EOI__c(Resident_Type__c = 'UAE',Status__c = 'Pending Documents Upload');
        INSERT eoi;
        String base64Content = generateBase64Content();
        String filename = 'testFile.txt';
        String docType = 'Passport';
        
        Test.startTest();
        String contentDocId = UploadFileController.uploadFile(
            base64Content, 
            filename, 
            eoi.Id, 
            docType
        );
        UploadFileController.updateEOIStatus(eoi.Id);
        Test.stopTest();
        List<ContentVersion> cvList = [SELECT Id, Title, Document_Type__c 
                                     FROM ContentVersion 
                                     WHERE ContentDocumentId = :contentDocId];
    }
}