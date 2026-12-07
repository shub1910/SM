@isTest
public class SendFGRNOCFutureTest {
    
    // Create a mock UUID for testing
    private static final String MOCK_UUID = '00000000-0000-0000-0000-000000000000';
    
    @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'FGRNOC@yopmail.com');
        insert testAccount;
        
        // Create test Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create test Customer Units
        Customer_Unit__c existingCU = new Customer_Unit__c(Name = 'Existing CU', Sales_Booking__c = testSalesBooking.Id, Account__c = testAccount.Id);
        insert existingCU;
        
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Sales_Booking__c = testSalesBooking.Id,
            Account__c = testAccount.Id,
            Customer_Unit__c = existingCU.Id
        );
        INSERT fgr;
        
        // Create Email Templates if they don't exist
        createEmailTemplates();
        
        // Create Content Version for Agency Agreement
        ContentVersion cv = new ContentVersion(
            Title = 'FGR_NOC',
            PathOnClient = 'FGR_NOC.pdf',
            VersionData = Blob.valueOf('Test FGR Content'),
            IsMajorVersion = true,
            Document_Type__c = 'FGR NOC'
        );
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink(
            LinkedEntityId = fgr.Id,
            ContentDocumentId = conDocId,
            ShareType = 'V'
        );
        insert cdl;
    }
    
    // Helper method to create required email templates
    private static void createEmailTemplates() {
        try {
            // Check if template already exists to prevent duplicates
            List<EmailTemplate> existingTemplates = [
                SELECT Id, DeveloperName 
                FROM EmailTemplate 
                WHERE DeveloperName = 'FGR_NOC_DocuSign'
                LIMIT 1
            ];
            
            if(existingTemplates.isEmpty()) {
                // Create folder if needed (using user's folder for test)
                EmailTemplate emailTemplate = new EmailTemplate(
                    FolderId = UserInfo.getUserId(),
                    Name = 'FGR NOC DocuSign Template',
                    DeveloperName = 'FGR_NOC_DocuSign',
                    Subject = 'FGR NOC for {!Fixed_Guaranteed_Returns__c.Name}',
                    Body = 'Please sign the FGR NOC.',
                    TemplateType = 'text',
                    IsActive = true
                );
                insert emailTemplate;
            }
        } catch(Exception e) {
            System.debug('Error creating email templates: ' + e.getMessage());
        }
    }
    
    // Test to verify sending document for signature
    @isTest
    static void testSendDocumentForSignature() {
        // Get agency Id
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        Set<Id> fgrIds = new Set<Id>{fgr.Id};
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        
        // Set up custom label mocks using Test.setFixedSearchResults
        setMockLabels();
        
        Test.startTest();
        // Mock DocuSign callout
        Test.setMock(HttpCalloutMock.class, new DocuSignCalloutMock());
        // Call the method to test
        SendFGRNOCFuture.sendDocumentForSignature(fgrIds, 'FGR_NOC', MOCK_UUID);
        Test.stopTest();
        
        // Verify results - we can only verify the method completed without errors
        // since we can't access private DocuSign service results directly
    }
    
    // Test when no documents are found
    @isTest
    static void testSendDocumentNoDocumentsFound() {
        // Create a new agency without attached documents
        Sales_Booking__c testSalesBooking = new Sales_Booking__c();
        insert testSalesBooking;
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Sales_Booking__c = testSalesBooking.Id
        );
        INSERT fgr;
        
        Set<Id> fgrIds = new Set<Id>{fgr.Id};
        
        Test.startTest();
        // Mock DocuSign callout
        Test.setMock(HttpCalloutMock.class, new DocuSignCalloutMock());
        
        // Call the method to test
        SendFGRNOCFuture.sendDocumentForSignature(fgrIds, 'FGR_NOC', MOCK_UUID);
        Test.stopTest();
        
        // No assertions needed - we're just verifying it completes without errors
    }
    
    // Test when agencies list is empty
    /*@isTest
    static void testSendDocumentNoAgenciesFound() {
        // Create an ID that doesn't exist in the system
        Id fakeBookingId = getTestId(Sales_Booking__c.SObjectType);
        Set<Id> agencyIds = new Set<Id>{fakeBookingId};
        
        Test.startTest();
        // Mock DocuSign callout
        Test.setMock(HttpCalloutMock.class, new DocuSignCalloutMock());
        
        // Call the method to test
        SendAgencyAgreementFuture.sendDocumentForSignature(agencyIds, 'FGR_NOC', MOCK_UUID);
        Test.stopTest();
        
        // No assertions needed - we're just verifying it doesn't throw errors
    }*/
    
    
    // Helper to create test ID of correct format
    private static Id getTestId(Schema.SObjectType sot) {
        String keyPrefix = sot.getDescribe().getKeyPrefix();
        String mockId = keyPrefix + '000000000001AAA';
        return Id.valueOf(mockId);
    }
    
    // Helper to mock custom labels
    private static void setMockLabels() {
        // In a real implementation, you would need to use Test.setFixedSearchResults or
        // dependency injection to replace Label references.
        // For this test, we're assuming the labels exist in the org
    }
    
    // Mock for DocuSign callouts
    public class DocuSignCalloutMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"success":true}');
            return response;
        }
    }
}