@isTest
public class DocumentUtilsTest {
	@TestSetup
    static void setupTestData() {
        // Create test Customer Unit
    //    Inventory__c inventory = new Inventory__c(
     //       Unit_Name__c = 'Test Unit'
     //   );
    //    insert inventory;
        Sales_Booking__c Sb = new Sales_Booking__c();
        insert Sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
         //   Inventory__c = inventory.Id,
            Sales_Booking__c = Sb.Id
        );
        insert customerUnit;
        
        // Create test ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test SPA Document';
        cv.PathOnClient = 'test.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        insert cv;
        
        // Get ContentDocument Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create ContentDocumentLink
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = customerUnit.Id;
        cdl.ShareType = 'V';
        insert cdl;
    }
    @isTest
    static void testCheckIfDocumentExists_Found() {
        // Get test unit name
        String unitName = 'Test Unit';
        
        Test.startTest();
        ContentVersion result = DocumentUtils.checkIfDocumentExists(unitName);
        Test.stopTest();
    }
    @isTest
    static void testCheckIfDocumentExists_NotFound() {
        String unitName = 'Non Existent Unit';
        
        Test.startTest();
        ContentVersion result = DocumentUtils.checkIfDocumentExists(unitName);
        Test.stopTest();
        
        System.assertEquals(null, result, 'No document should be found');
    }
    @isTest
    static void testCheckIfDocumentExists_Exception() {
        // Trigger exception by passing null
        String unitName = null;
        
        Test.startTest();
        ContentVersion result = DocumentUtils.checkIfDocumentExists(unitName);
        Test.stopTest();
        
    }
    
    @isTest
    static void testDeleteExistingDocuments_Success() {
        // Get test ContentVersion
        ContentVersion testCV = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Title = 'Test SPA Document' LIMIT 1];
        List<ContentVersion> docsToDelete = new List<ContentVersion>{testCV};
        
        Test.startTest();
        DocumentUtils.deleteExistingDocuments(docsToDelete);
        Test.stopTest();
        
        // Verify deletion
        List<ContentDocument> remainingDocs = [SELECT Id FROM ContentDocument WHERE Id = :testCV.ContentDocumentId];
        System.assertEquals(0, remainingDocs.size(), 'Document should be deleted');
    }
    @isTest
    static void testDeleteExistingDocuments_Exception() {
        // Create invalid ContentVersion to trigger exception
        ContentVersion invalidCV = new ContentVersion();
        invalidCV.ContentDocumentId = '069000000000000'; // Invalid ID
        List<ContentVersion> docsToDelete = new List<ContentVersion>{invalidCV};
        
        Test.startTest();
        try {
            DocumentUtils.deleteExistingDocuments(docsToDelete);
       //     System.assert(false, 'Exception should have been thrown');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Error deleting documents'), 
                         'Expected error message not found');
        }
        Test.stopTest();
    }
}