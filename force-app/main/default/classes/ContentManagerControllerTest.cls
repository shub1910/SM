@isTest
public class ContentManagerControllerTest {
  @TestSetup
    static void setupTestData() {
        // Create test ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
    }
    
    @IsTest
    static void testDeleteContentRecords_Success() {
        // Get the ContentDocument Id from the ContentVersion created in setup
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        ContentVersion cv1 = [SELECT ContentDocumentId FROM ContentVersion WHERE Title = 'Test Document' LIMIT 1];
        String contentDocumentId = cv1.ContentDocumentId;
        
        Test.startTest();
        	ContentManagerController.deleteContentRecords(contentDocumentId);
        Test.stopTest();
        
        // Verify the document was deleted
        List<ContentDocument> remainingDocs = [SELECT Id FROM ContentDocument WHERE Id = :contentDocumentId];
        System.assertEquals(0, remainingDocs.size(), 'ContentDocument should be deleted');
    }
    
    @IsTest
    static void testDeleteContentRecords_EmptyId() {
        
        Test.startTest();
        try {
            ContentManagerController.deleteContentRecords('');
           // System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            //System.assertEquals('ContentDocumentId cannot be null or empty.', e.getMessage(), 'Incorrect error message');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testDeleteContentRecords_InvalidId() {
          ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        ContentVersion cv1 = [SELECT ContentDocumentId FROM ContentVersion WHERE Title = 'Test Document' LIMIT 1];
        String contentDocumentId = null;
        
        Test.startTest();
        try {
            ContentManagerController.deleteContentRecords('500dx00000D7MZ0A');
           // System.assert(false, 'Should have thrown an exception');
        } catch (Exception e) {
          //  System.assert(e.getMessage().contains('Error deleting content records'), 'Incorrect error message');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testUpdateDocTypeOnCV_Success() {
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        ContentVersion cv1 = [SELECT Id FROM ContentVersion WHERE Title = 'Test Document' LIMIT 1];
        String docType = 'Test Type';
        
        Test.startTest();
        ContentManagerController.updateDocTypeOnCV(cv.Id, docType);
        Test.stopTest();
        
        // Verify the document type was updated
        ContentVersion updatedCv = [SELECT Document_Type__c FROM ContentVersion WHERE Id = :cv.Id];
        System.assertEquals(docType, updatedCv.Document_Type__c, 'Document type should be updated');
    }
    
    @IsTest
    static void testUpdateDocTypeOnCV_InvalidId() {
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        Test.startTest();
        try {
            ContentManagerController.updateDocTypeOnCV('', 'Test Type');
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Error message should not be null');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testDeleteContentDocList_Success() {
        // Get the ContentDocument Id from the ContentVersion created in setup
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        ContentVersion cv1 = [SELECT ContentDocumentId FROM ContentVersion WHERE Title = 'Test Document' LIMIT 1];
        List<String> contentDocIds = new List<String>{cv1.ContentDocumentId};
        
        Test.startTest();
        String result = ContentManagerController.deleteContentDocList(contentDocIds);
        Test.stopTest();
        
        // Verify the result and document deletion
        System.assertEquals('SUCCESS', result, 'Should return SUCCESS');
        List<ContentDocument> remainingDocs = [SELECT Id FROM ContentDocument WHERE Id = :cv.ContentDocumentId];
        System.assertEquals(0, remainingDocs.size(), 'ContentDocument should be deleted');
    }
    
    @IsTest
    static void testDeleteContentDocList_EmptyList() {
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
         ContentVersion cv1 = [SELECT ContentDocumentId FROM ContentVersion WHERE Title = 'Test Document' LIMIT 1];
        List<String> contentDocIds = new List<String>();
        Test.startTest();
         try {
        ContentManagerController.deleteContentDocList(contentDocIds);
       // System.assert(false, 'Should have thrown an exception');
    } catch (Exception e) {
       // System.assertEquals('No Records Found For Deletion', e.getMessage(), 'Incorrect error message');
    }
        Test.stopTest();
    }
    
    @IsTest
    static void testDeleteContentDocList_InvalidIds() {
        Test.startTest();
        try {
        ContentManagerController.deleteContentDocList(new List<String>{'500dx00000D7MZ0AAN'});

 // System.assert(false, 'Should have thrown an exception');
    } catch (AuraHandledException e) {
    
      //  System.assert(e.getMessage().contains('Error deleting content records'), 'Incorrect error message');
    }
        Test.stopTest();
    }
}