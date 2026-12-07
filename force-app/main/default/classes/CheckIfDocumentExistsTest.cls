@isTest
public class CheckIfDocumentExistsTest {
    
    @testSetup
    static void setupTestData() {

        Sales_Booking__c sb=new Sales_Booking__c(Deal_Status__c='Sold');
        insert sb;

        Commission_Detail__c comDetail = new Commission_Detail__c(Sales_Booking__c = sb.Id);
        insert comDetail;
        
        // Step 2: Insert ContentVersion (which auto-creates ContentDocument)
        ContentVersion testVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'Test.pdf',
            VersionData = Blob.valueOf('Test Data'),
            Document_Type__c = 'Invoice'
            // FirstPublishLocationId = comDetail.Id 
        );
        insert testVersion;

        // Step 3: Retrieve the auto-created ContentDocument ID
        Id contentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :testVersion.Id LIMIT 1].ContentDocumentId;

        // Step 4: Create a ContentDocumentLink to associate ContentDocument with Account
        ContentDocumentLink testLink = new ContentDocumentLink(
            LinkedEntityId = comDetail.Id,
            ContentDocumentId = contentDocumentId,
            ShareType = 'I' // Internal share type
        );
        insert testLink;
    }
    
    @isTest
    static void testDoesDocumentExist() {
        List<CheckIfDocumentExists.Request> requests = new List<CheckIfDocumentExists.Request>();
        CheckIfDocumentExists.Request request = new CheckIfDocumentExists.Request();
        request.objectId = [SELECT Id FROM Commission_Detail__c LIMIT 1].Id;
        request.documentType = 'Invoice';
        requests.add(request);
        
        Test.startTest();
        List<CheckIfDocumentExists.Response> responses = CheckIfDocumentExists.doesDocumentExist(requests);
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'One response should be returned');
        System.assertEquals(request.objectId, responses[0].objectId, 'Object ID should match');
        System.assertEquals(true, responses[0].documentExists, 'Document should exist');
    }
    
    @isTest
    static void testDoesDocumentNotExist() {
        List<CheckIfDocumentExists.Request> requests = new List<CheckIfDocumentExists.Request>();
        CheckIfDocumentExists.Request request = new CheckIfDocumentExists.Request();
        request.objectId = [SELECT Id FROM Commission_Detail__c LIMIT 1].Id;
        request.documentType = 'NonExistingType';
        requests.add(request);
        
        Test.startTest();
        List<CheckIfDocumentExists.Response> responses = CheckIfDocumentExists.doesDocumentExist(requests);
        Test.stopTest();
        
        System.assertEquals(1, responses.size(), 'One response should be returned');
        System.assertEquals(request.objectId, responses[0].objectId, 'Object ID should match');
        System.assertEquals(false, responses[0].documentExists, 'Document should not exist');
    }
}