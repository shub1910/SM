@isTest
public class CRM_SyncDocumentToSharepointTest {
	@isTest
    public static void testCRM_callSharepointFileCreationEndpoint(){
        
        // Create a new ContentVersion record
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'testfile.txt',
            VersionData = Blob.valueOf('Test file content'),
            IsMajorVersion = true
        );
        insert contentVersion;
        
        Id contentDocumentId  = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id limit 1].ContentDocumentId;
        
        // Retrieve the ContentDocument Id from the ContentVersion record
        ContentDocument contentDocument = [SELECT Id,Title FROM ContentDocument WHERE Id = :contentDocumentId];
           
        Document__c doc = new Document__c();
        doc.Document_Type__c = 'CRF';
        
        insert doc;
        test.startTest();
        Test.setMock(HttpCalloutMock.class, new SharepointIntegrationHelperMock());
        CRM_SyncDocumentToSharepoint.crm_callSharepointFileCreationEndpoint(contentDocument.Id, doc, true,contentDocument.Title);
        test.stopTest();
        CRM_SyncDocumentToSharepoint.getExtension('text/plain');

        
        
    }
}