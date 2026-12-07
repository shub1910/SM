@isTest
public class CRM_UploadDocsControllerTest {

    @TestSetup
    public static void setupData(){
        ContentVersion version = new ContentVersion(
          Title='File Name',
          PathOnClient='sample.jpg',
          VersionData=EncodingUtil.base64Decode('AA=='),
          Origin='H'
        );
        insert version;
        
        Document__c testDocument = new Document__c(
            Document_Type__c = 'Customer POA'
        );
        insert testDocument;
    }
    
    @isTest
    public static void testCase1(){
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        ContentVersion version = [SELECT Id,ContentDocumentId,Title FROM ContentVersion LIMIT 1];
        Document__c testDocument = [SELECT Id FROM Document__c LIMIT 1];
        Crm_UploadDocsController.createDocument(version.ContentDocumentId, 'passport', testDocument.Id,version.Title);
        Test.stopTest();
    }
    
    @isTest
    public static void testCase2(){
        Test.setMock(HttpCalloutMock.class, new RestMock());
        ContentVersion version = [SELECT Id,ContentDocumentId,Title FROM ContentVersion LIMIT 1];
        Document__c testDocument = [SELECT Id FROM Document__c LIMIT 1];
        Crm_UploadDocsController.createDocument(version.ContentDocumentId, 'passport', testDocument.Id,version.Title);
        Crm_UploadDocsController.getAdditionalDocs('','');
    }
    
     @isTest
    public static void testCase3(){
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        Document__c testDocument = [SELECT Id FROM Document__c LIMIT 1];
        Crm_UploadDocsController.getDocDetails(testDocument.Id);
        Test.stopTest();
    }
    
    class RestMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }
}