/* Test class - PrintAdvanceControllerTest and Test class - PrintInvoiceControllerTest*/
@IsTest
public class SharepointIntegrationHelperTest {
	@TestSetup
    static void setupTestData() {
        User testUser = TestDataFactoryClass.createTestUser('standt');
        System.runAs(testUser){
        BrandTemplate letterhead = [SELECT Id FROM BrandTemplate LIMIT 1];
        
        EmailTemplate mockTemplate = new EmailTemplate(
            DeveloperName = 'SalesOfferGeneratedNotification',
            Subject = 'SalesOfferGeneratedNotification',
            HtmlValue = '<p>Hello {!Account.Name},</p>',
            Name = 'Receipt Acknowledgement Template',
            FolderId = UserInfo.getUserId(), 
            TemplateType = 'Custom',
            BrandTemplateId = letterhead.Id
        );
        insert mockTemplate;
        }
        // Create Account
        Account acc = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert acc;
        
        // Create Project
        Project__c proj = new Project__c(
            Name = 'Test Project'
        );
        insert proj;
        
        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c();
        insert booking;
        
        // Create Customer Unit
        Customer_Unit__c custUnit = new Customer_Unit__c(
            Name = 'TEST-001',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = booking.Id
        );
        insert custUnit;
        
        // Create Receipt
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Is_Receipt_Reversed__c = false,
             Receipt_Date__c = Date.today(),
             Receipt_Amount_Number__c = 100.00,
             Mode_of_Payment__c = 'Credit Card'
        );
        insert receipt;
		List<Building__c> builId = TestDataFactoryClass.createBuildingRecord(1, proj.Id, true);
        List<Inventory__c> inventory = TestDataFactoryClass.createInventoryRecords(1, proj.id, builId[0].Id, true);
        // Create Sales Offer
        Sales_Offer__c salesOffer = new Sales_Offer__c(
            Customer_Name__c = 'Test Customer',
            Customer_Email__c = 'test@example.com',
            Created_by_Batch__c = true,
            Inventory__c = inventory[0].Id
        );
        insert salesOffer;
        
        // Create Case
        Case testCase = new Case(
            Subject = 'Test Case',
            New_Customer_Unit__c = custUnit.Id
        );
        insert testCase;
        
        // Create Document
        Document__c doc = new Document__c(
            Document_Type__c = 'Receipt',
            Receipt__c = receipt.Id,
            File_URL__c = 'https://test.sharepoint.com/test/file.pdf',
            FileExtension__c = 'pdf',
            Unique_Id__c = 'test-unique-id'
        );
        insert doc;
    }
    
    @isTest
    static void testGetAccessToken() {
        Test.startTest();
        
        // Create mock response
        Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('token'));
        
        String token = SharepointIntegrationHelper.getAccessToken();
        
        Test.stopTest();
        
        System.assertNotEquals('', token, 'Token should not be empty');
    }
    
    @isTest
    static void testCallSharepointFileCreationEndpoint() {
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        
        
        SharepointIntegrationHelper.fileWrapper wrapper = new SharepointIntegrationHelper.fileWrapper();
        wrapper.VersionData = Blob.valueOf('Test Content');
        wrapper.PathOnClient = 'test.pdf';
        wrapper.DocType = 'Receipt';
        wrapper.fileExtension = 'pdf';
        
               
        Test.startTest();
        
        // Create mock response
        Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('file'));
        
        SharepointIntegrationHelper.callSharepointFileCreationEndpoint(
            JSON.serialize(wrapper),
            receipt.Id,
            null,
            'Receipt__c'
        );
        
        Test.stopTest();
        
        List<Document__c> docs = [SELECT Id FROM Document__c WHERE Receipt__c = :receipt.Id];
        System.assert(!docs.isEmpty(), 'Document should be created');
    }
    
    @isTest
    static void testCallSharepointFileCreationEndpointForAttachments() {
        Sales_Offer__c salesOffer = [SELECT Id FROM Sales_Offer__c LIMIT 1];
        EmailTemplate template = [SELECT Id, Subject, HtmlValue, Body
                                  FROM EmailTemplate WHERE DeveloperName = 'SalesOfferGeneratedNotification' LIMIT 1];
        // Create test attachment
        Attachment att = new Attachment();
        att.Name = 'Test.pdf';
        att.Body = Blob.valueOf('Test Content');
        att.ParentId = salesOffer.Id;
        insert att;
        
        Test.startTest();
        
        // Create mock response
        Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('file'));
        
        SharepointIntegrationHelper.callSharepointFileCreationEndpoint(
            new Set<Id>{att.Id},
            'Sales_Offer__c',
            true
        );
        
        Test.stopTest();
        
        List<Document__c> docs = [SELECT Id FROM Document__c WHERE Sales_Offer__c = :salesOffer.Id];
        System.assert(!docs.isEmpty(), 'Document should be created');
    }
    
    @isTest
    static void testCallSharepointFileCreationEndpointForLOA() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        // Create test attachment
        Attachment att = new Attachment();
        att.Name = 'Test_LOA.pdf';
        att.Body = Blob.valueOf('Test Content');
        att.ParentId = testCase.Id;
        insert att;
        
        Test.startTest();
        
        // Create mock response
        Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('file'));
        
        SharepointIntegrationHelper.callSharepointFileCreationEndpoint(
            new Set<Id>{att.Id},
            'Case',
            true,
            new Set<Id>{testCase.Id}
        );
        
        Test.stopTest();
        
        List<Document__c> docs = [SELECT Id FROM Document__c WHERE Case__c = :testCase.Id];
        System.assert(!docs.isEmpty(), 'Document should be created');
    }
    
    @isTest
    static void testCallSharepointFileCreationEndpointForHandoverNotices() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        custUnit.Notice_Type__c = 'Test Notice';
        update custUnit;
        
        // Create test attachment
        Attachment att = new Attachment();
        att.Name = 'Test_Notice.pdf';
        att.Body = Blob.valueOf('Test Content');
        att.ParentId = custUnit.Id;
        insert att;
        EmailTemplate template = [SELECT Id, Subject, HtmlValue, Body
                                  FROM EmailTemplate WHERE DeveloperName = 'SalesOfferGeneratedNotification' LIMIT 1];
        
        
        // Create mock response
        Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('file'));
        
        Sharepoint_Credentials__mdt spCreds = [SELECT Id FROM Sharepoint_Credentials__mdt LIMIT 1];
        
        Set<Id> attachmentIds = new Set<Id>{att.Id};
        Set<Id> customerUnitIds = new Set<Id>{custUnit.Id};
        String documentType = 'Customer_Unit__c';
        Boolean deleteAttachments = true;
        
        Test.startTest();
        SharepointIntegrationHelper.callSharepointFileCreationEndpointForHandoverNotices(
            new Set<Id>{att.Id},
            new Set<Id>{custUnit.Id},
            'Customer_Unit__c',
            true
        );
        
        Test.stopTest();
        
        List<Document__c> docs = [SELECT Id FROM Document__c WHERE Customer_Unit__c = :custUnit.Id];
        System.assert(!docs.isEmpty(), 'Document should be created');
        
        List<Attachment> remainingAttachments = [SELECT Id FROM Attachment WHERE Id = :att.Id];
        if (deleteAttachments) {
            System.assertEquals(0, remainingAttachments.size(), 'The attachment should be deleted');
        } else {
            System.assertEquals(1, remainingAttachments.size(), 'The attachment should not be deleted');
        }
    }
    
    @isTest
    static void testGetSPFileUsingFileId() {
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        
        Test.startTest();
        
        // Create mock response
        Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('file'));
        
        SharepointIntegrationHelper.FileDataResponse response = 
            SharepointIntegrationHelper.GetSPFileUsingFileId(doc.Id);
        
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
    }
    
    @isTest
    static void testContentTypeMethod() {
        System.assertEquals('application/pdf', SharepointIntegrationHelper.ContentType('pdf'));
        System.assertEquals('image/png', SharepointIntegrationHelper.ContentType('png'));
        System.assertEquals('image/jpeg', SharepointIntegrationHelper.ContentType('jpg'));
    }
    
    @isTest
    static void testGetExtensionMethod() {
        System.assertEquals('pdf', SharepointIntegrationHelper.getExtension('application/pdf'));
        System.assertEquals('png', SharepointIntegrationHelper.getExtension('image/png'));
        System.assertEquals('jpeg', SharepointIntegrationHelper.getExtension('image/jpeg'));
    }
     @isTest
    static void testGetSharepointFileByDocumentId() {
         Document__c doc = [SELECT Id FROM Document__c LIMIT 1];

        Test.startTest();
        
        Sharepoint_Credentials__mdt spCreds = [SELECT Id FROM Sharepoint_Credentials__mdt LIMIT 1];

        String mockResponseBody = '{"d": {"StatusCode": 200, "Body": "Mock file content"}}';
       Test.setMock(HttpCalloutMock.class, new SharepointMockHttpResponseGenerator('file'));

        SharepointIntegrationHelper.FileDataResponse result = SharepointIntegrationHelper.getSharepointFileByDocumentId(doc.Id);

        System.assertNotEquals(null, result, 'FileDataResponse should not be null');
        
        Test.stopTest();
    }
    
    // Mock HTTP Response Generator
    public class SharepointMockHttpResponseGenerator implements HttpCalloutMock {
        private String type;
        
        public SharepointMockHttpResponseGenerator(String type) {
            this.type = type;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            if (type == 'token') {
                res.setBody('{"access_token":"mock_token","token_type":"bearer"}');
            } else if (type == 'file') {
                res.setBody('{"d":{"UniqueId":"test-id","ServerRelativeUrl":"/test/path/file.pdf"}}');
            }
            
            return res;
        }
        
        
    }
    
}