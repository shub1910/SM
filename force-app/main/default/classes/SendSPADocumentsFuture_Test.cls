@isTest
public class SendSPADocumentsFuture_Test {
    
    // Create a mock UUID for testing
    private static String MOCK_UUID = '00000000-0000-0000-0000-000000000000';
    
    @TestSetup
    static void setupTestData() {
        // Create Operating Unit
        Operating_Units__c operatingUnit = new Operating_Units__c(
            Name = 'Test OU',
            SPA_Authorize_Signatory__c = 'Test Signatory',
            SPA_Authorize_Signatory_Email__c = 'test.signatory@test.com'
        );
        insert operatingUnit;
        
        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Operating_Unit__c = operatingUnit.Id
        );
        insert project;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            POA_Email__c = 'poa@test.com',
            POA_Name__c = 'POA Test'
        );
        insert salesBooking;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = salesBooking.Id,
            Project__c = project.Id
        );
        insert customerUnit;
        
        // Create Buyers
        List<Buyer__c> buyers = new List<Buyer__c>{
            new Buyer__c(
                Name = 'Test Buyer 1',
                Email__c = 'buyer1@test.com',
                Primary_Party__c = true,
                Status__c='Active',
                Sales_Booking__c = salesBooking.Id
            ),
            new Buyer__c(
                Name = 'Test Buyer 2',
                Email__c = 'buyer2@test.com',
                Primary_Party__c = false,
                Status__c='Active',
                Sales_Booking__c = salesBooking.Id
            )
        };
        insert buyers;
        
        // Create Email Templates
        createEmailTemplates();
        
        // Create Content Version and Document for SPA
        ContentVersion cvSPA = new ContentVersion(
            Title = 'Test SPA Document',
            PathOnClient = 'testSPA.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'SPA'
        );
        insert cvSPA;
        
        // Get Content Document Id for SPA
        Id conDocIdSPA = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cvSPA.Id].ContentDocumentId;
        
        // Create Content Document Link for SPA
        ContentDocumentLink cdlSPA = new ContentDocumentLink(
            LinkedEntityId = customerUnit.Id,
            ContentDocumentId = conDocIdSPA,
            ShareType = 'V'
        );
        insert cdlSPA;
        
        // Create Content Version and Document for URRF
        ContentVersion cvURRF = new ContentVersion(
            Title = 'Test URRF Document',
            PathOnClient = 'testURRF.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'Generated URRF'
        );
        insert cvURRF; 
        
        // Get Content Document Id for URRF
        Id conDocIdURRF = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cvURRF.Id].ContentDocumentId;
        
        // Create Content Document Link for URRF
        ContentDocumentLink cdlURRF = new ContentDocumentLink(
            LinkedEntityId = customerUnit.Id,
            ContentDocumentId = conDocIdURRF,
            ShareType = 'V'
        );
        insert cdlURRF;
    }
    
    // Helper method to create required email templates
    private static void createEmailTemplates() {
        try {
            // Check if templates already exist to prevent duplicates
            List<EmailTemplate> existingTemplates = [
                SELECT Id, DeveloperName 
                FROM EmailTemplate 
                WHERE DeveloperName IN ('SPA_DoCusign', 'RC_Docusign')
                LIMIT 2
            ];
            
            Set<String> existingDevNames = new Set<String>();
            for(EmailTemplate template : existingTemplates) {
                existingDevNames.add(template.DeveloperName);
            }
            
            // Only create templates that don't exist
            if(!existingDevNames.contains('SPA_DoCusign')) {
                EmailTemplate spaTpl = new EmailTemplate(
                    FolderId = UserInfo.getUserId(),
                    Name = 'SPA DocuSign Template',
                    DeveloperName = 'SPA_DoCusign',
                    Subject = 'SPA Document for {!Customer_Unit__c.Name}',
                    Body = 'Please sign the SPA document.',
                    TemplateType = 'text',
                    IsActive = true
                );
                insert spaTpl;
            }
            
            if(!existingDevNames.contains('RC_Docusign')) {
                EmailTemplate urTpl = new EmailTemplate(
                    FolderId = UserInfo.getUserId(),
                    Name = 'RC DocuSign Template',
                    DeveloperName = 'RC_Docusign',
                    Subject = 'URRF Document for {!Customer_Unit__c.Name}',
                    Body = 'Please sign the URRF document.',
                    TemplateType = 'text',
                    IsActive = true
                );
                insert urTpl;
            }
        } catch(Exception e) {
            System.debug('Error creating email templates: ' + e.getMessage());
        }
    }
    
    @isTest
    static void testSendSPADocumentForSignature() {
        Customer_Unit__c customerUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Set<Id> customerUnitIds = new Set<Id>{customerUnit.Id};
        
        Test.startTest();
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new DocuSignCalloutMock());
        
        SendSPADocumentsFuture.sendDocumentForSignature(customerUnitIds, 'SPA', MOCK_UUID);
        Test.stopTest();
    }
    
    @isTest
    static void testSendURRFDocumentForSignature() {
        Customer_Unit__c customerUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Set<Id> customerUnitIds = new Set<Id>{customerUnit.Id};
        
        Test.startTest();
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new DocuSignCalloutMock());
        
        SendSPADocumentsFuture.sendDocumentForSignature(customerUnitIds, 'URRF', MOCK_UUID);
        Test.stopTest();
    }
    
    @isTest
    static void testSendDocumentWithoutPOA() {
        Customer_Unit__c customerUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Set<Id> customerUnitIds = new Set<Id>{customerUnit.Id};
        
        // Update Sales Booking to remove POA information
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c WHERE Id = :customerUnit.Sales_Booking__c];
        salesBooking.POA_Email__c = null;
        salesBooking.POA_Name__c = null;
        update salesBooking;
        
        Test.startTest();
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new DocuSignCalloutMock());
        
        SendSPADocumentsFuture.sendDocumentForSignature(customerUnitIds, 'SPA', MOCK_UUID);
        Test.stopTest();
    }
    
    // Mock class for DocuSign callouts
    private class DocuSignCalloutMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"success":true}');
            return response;
        }
    }
}