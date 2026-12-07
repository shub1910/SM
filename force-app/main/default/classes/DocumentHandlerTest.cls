@isTest
public class DocumentHandlerTest {
    
    @testSetup
    static void setupTestData() {
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        Operating_Units__c testOU =new Operating_Units__c();
        insert testOU;
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Operating_Unit__c = testOU.Id,
            Project_Code__c ='Project01'
        );
        insert testProject;
        
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Status__c = 'Closed'
            
        );
        insert testBooking;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Sales_Booking__c = testBooking.Id,
            Project__c = testProject.Id
        );
        insert testUnit;
        
        
        Buyer__c testBuyer = new Buyer__c(
            Name = 'Test Buyer',
            First_Name__c = 'Test',
            Last_Name__c = 'Buyer',
            Primary_Party__c = true,
            // Case__c = testCase.Id,
            Sales_Booking__c = testBooking.Id
        );
        insert testBuyer;

        // Create test Document
        Document__c doc = new Document__c(
            Document_Type__c = '',
            // Lead__c = testLead.Id,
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
        cdl.LinkedEntityId = testBuyer.Id;
        cdl.ShareType = 'V';
        insert cdl;
    }

    @isTest
    static void testDeleteDocuments() {
        // Retrieve the test Account ID
        Buyer__c buyer = [SELECT Id FROM Buyer__c LIMIT 1];

        // Step 2: Call the Invocable Method
        List<DocumentHandler.RequestObject> requests = new List<DocumentHandler.RequestObject>();
        DocumentHandler.RequestObject req = new DocumentHandler.RequestObject();
        req.recordId = buyer.Id;
        // req.documentType = ; // Delete only 'Invoice' type documents
        requests.add(req);

        Test.startTest();
        DocumentHandler.deleteDocuments(requests);
        Test.stopTest();
    }
}