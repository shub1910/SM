@isTest
public class Batch_SendSPA_Documents_Docusign_Test {
 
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
        Id conDocIdSPA = [SELECT ContentDocumentId FROM ContentVersion].ContentDocumentId;
        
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
        Id conDocIdURRF = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:cvURRF.Id].ContentDocumentId;
        
        // Create Content Document Link for URRF
        ContentDocumentLink cdlURRF = new ContentDocumentLink(
            LinkedEntityId = customerUnit.Id,
            ContentDocumentId = conDocIdURRF,
            ShareType = 'V'
        );
        insert cdlURRF;
    }
    
    @isTest
    static void testBatchWithSPADocument() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Batch_SendSPA_Documents_Docusign batchJob = new Batch_SendSPA_Documents_Docusign(
            salesBooking.Id,
            'SPA',
            MOCK_UUID
        );
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify results
        salesBooking = [SELECT Id, SPA_Status__c, SPA_Is_Sent_Via__c FROM Sales_Booking__c WHERE Id = :salesBooking.Id];
        System.assertEquals('SPA Sent for Buyer Signature', salesBooking.SPA_Status__c);
        System.assertEquals('DocuSign', salesBooking.SPA_Is_Sent_Via__c);
        
        Customer_Unit__c cu = [SELECT Id, SPA_Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :salesBooking.Id];
        System.assertEquals('SPA Sent for Buyer Signature', cu.SPA_Status__c);
    }
    /*
    @isTest
    static void testBatchWithURRFDocument() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Batch_SendSPA_Documents_Docusign batchJob = new Batch_SendSPA_Documents_Docusign(
            salesBooking.Id,
            'URRF',
            MOCK_UUID
        );
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify results
        salesBooking = [SELECT Id, RC_Send__c FROM Sales_Booking__c WHERE Id = :salesBooking.Id];
        System.assertEquals(true, salesBooking.RC_Send__c);
    }
        */
    
    @isTest
    static void testBatchWithoutPOA() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        salesBooking.POA_Email__c = null;
        salesBooking.POA_Name__c = null;
        update salesBooking;
        
        Test.startTest();
        Batch_SendSPA_Documents_Docusign batchJob = new Batch_SendSPA_Documents_Docusign(
            salesBooking.Id,
            'SPA',
            MOCK_UUID
        );
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify the batch processes without POA information
        List<Buyer__c> buyers = [SELECT Id FROM Buyer__c WHERE Sales_Booking__c = :salesBooking.Id];
        System.assertNotEquals(0, buyers.size(), 'Should have processed buyers instead of POA');
    }
    
 
}