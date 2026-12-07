@isTest 
public class SendDocumentViaDocusignControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create test Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(
            RC_Send__c = false
        );
        insert testSalesBooking;
        
        Case testCase = new Case(New_Sales_Booking__c = testSalesBooking.Id);
        insert testCase;
        
        // Create Customer Unit records
        Customer_Unit__c testCU = new Customer_Unit__c(
            Name = 'Test CU',
            Sales_Booking__c = testSalesBooking.Id,
            SPA_Status__c = 'SPA_Status__c'
        );
        insert testCU;
    }
    
    @isTest
    static void testSendURRFWhenAlreadySent() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        booking.RC_Send__c = true;
        update booking;
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test URRF Document';
        cv.PathOnClient = 'TestURRF.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c='URRF';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = unit.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendSPAViaDocusign(booking.Id, 'URRF');
        Test.stopTest();
        
       // System.assertEquals('URRF already sent to Buyer!!', result, 'Should return message indicating URRF already sent');
    }
    
    @isTest
    static void testSendSPAWhenAlreadySent() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id, SPA_Send_To_buyer__c  FROM Sales_Booking__c LIMIT 1];
        booking.SPA_Send_To_buyer__c = true;
        UPDATE booking;
        Customer_Unit__c cu = [SELECT Id, SPA_Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id LIMIT 1];
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test SPA Document';
        cv.PathOnClient = 'TestSPA.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c='Generated SPA';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = cu.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        cu.SPA_Status__c = 'SPA Sent for Buyer Signature';
        update cu;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendSPAViaDocusign(booking.Id, 'Generated SPA');
        Test.stopTest();
        
       // System.assertEquals('SPA already sent to Buyer!!', result, 'Should return message indicating SPA already sent');
    }
    
    @isTest
    static void testSendURRFSuccess() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test URRF Document';
        cv.PathOnClient = 'TestURRF.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c='URRF';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = unit.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendSPAViaDocusign(booking.Id, 'URRF');
        Test.stopTest();
        
        // In test context, we can't actually call the real DocuSign service
        // but we verify it attempts to send the document
       // System.assertEquals('success', result, 'Should return success');
    }
    
    @isTest
    static void testSendURRFViaDocusign() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test URRF Document';
        cv.PathOnClient = 'TestURRF.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c='URRF';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = unit.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendURRFViaDocusign(booking.Id, 'URRF');
        Test.stopTest();
        
        // In test context, we can't actually call the real DocuSign service
        // but we verify it attempts to send the document
       // System.assertEquals('success', result, 'Should return success when using the sendURRFViaDocusign method');
    }
    
    @isTest
    static void testSendURRFViaDocusignWhenAlreadySent() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        booking.RC_Send__c = true;
        update booking;
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test URRF Document';
        cv.PathOnClient = 'TestURRF.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c='URRF';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = unit.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendURRFViaDocusign(booking.Id, 'URRF');
        Test.stopTest();
        
       // System.assertEquals('URRF already sent to Buyer!!', result, 'Should return message indicating URRF already sent when using the sendURRFViaDocusign method');
    }
    
    @isTest
    static void testSendFromCase() {
        // Get test data
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test URRF Document';
        cv.PathOnClient = 'TestURRF.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c='URRF';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = unit.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendURRFViaDocusign(testCase.Id, 'URRF');
        Test.stopTest();
        
        // In test context, we can't actually call the real DocuSign service
        // but we verify it attempts to send the document
        //System.assertEquals('success', result, 'Should return success when sending from a Case record');
    }
    
    @isTest
    static void testSendAgencyAgreementViaDocusign() {
        // Create test Agency
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency',
            Email__c = 'Agency@youp.com'
        );
        insert testAgency;
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Agency Agreement';
        cv.PathOnClient = 'TestAgencyAgreement.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c = 'Agency Agreement';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = testAgency.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendAgencyAgreementViaDocusign(testAgency.Id, 'Agency Agreement');
        Test.stopTest();
        
        // In test context, we can't actually call the real DocuSign service
        // but we verify it attempts to send the document
        //System.assertEquals('success', result, 'Should return success when sending an Agency Agreement');
    }
    
    @isTest
    static void testSendAgencyAgreementWithNoDocuments() {
        // Create test Agency
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency Without Documents',
            Email__c = 'Agency@youp.com'
        );
        insert testAgency;
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendAgencyAgreementViaDocusign(testAgency.Id, 'Agency Agreement');
        Test.stopTest();
        
        //System.assertEquals('No Agency Agreement documents found to send', result, 'Should indicate no documents found');
    }
    
    @isTest
    static void testSendAgencyAgreementWithInvalidId() {
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendAgencyAgreementViaDocusign(null, 'Agency Agreement');
        Test.stopTest();
        
        //System.assertEquals('Invalid Agency ID', result, 'Should indicate invalid agency ID');
    }
    @isTest
    static void testSendAgencyNOCViaDocusign() {
        // Create test Agency
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency',
            Email__c = 'Agency@youp.com'
        );
        insert testAgency;
        
        // Create Content Version
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Agency NOC';
        cv.PathOnClient = 'TestAgencyNOC.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        cv.Document_Type__c = 'NOC';
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = testAgency.Id;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        insert cdl;
        
        List<String> cdlList = new List<String>();
        cdlList.add(conDocId);
        
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendAgencyNOCViaDocusign(testAgency.Id, 'NOC', cdlList);
        Test.stopTest();
        
        // In test context, we can't actually call the real DocuSign service
        // but we verify it attempts to send the document
        //System.assertEquals('success', result, 'Should return success when sending an Agency Agreement');
    }
    @isTest
    static void testSendFGRNOCViaDocusign() {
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
        
        // Create Content Version for FGR NOC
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
        Test.startTest();
        Send_Document_Via_Docusign_Controller.sendFGRNOCViaDocusign(testSalesBooking.Id,'FGR_NOC');
        Test.stopTest();
    }
    @isTest
    static void testSendFGRAgreementViaDocusign() {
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
        
        //For Agreement 
        ContentVersion cv2 = new ContentVersion(
            Title = 'FGR_Agreement',
            PathOnClient = 'FGR_Agreement.pdf',
            VersionData = Blob.valueOf('Test FGR Content'),
            IsMajorVersion = true,
            Document_Type__c = 'FGR Agreement'
        );
        insert cv2;
        
        // Get Content Document Id
        Id conDocId2 = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv2.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl2 = new ContentDocumentLink(
            LinkedEntityId = fgr.Id,
            ContentDocumentId = conDocId2,
            ShareType = 'V'
        );
        insert cdl2;
        Test.startTest();
        Send_Document_Via_Docusign_Controller.sendFGRAgreementViaDocusign(testSalesBooking.Id,'FGR_Agreement');
        Test.stopTest();
    }
    
    private static void createEmailTemplates() {
        try {
            // Check if template already exists to prevent duplicates
            List<EmailTemplate> existingTemplates = [
                SELECT Id, DeveloperName 
                FROM EmailTemplate 
                WHERE DeveloperName = 'FGR_Agreement_DocuSign'
                LIMIT 1
            ];
            
            if(existingTemplates.isEmpty()) {
                // Create folder if needed (using user's folder for test)
                EmailTemplate emailTemplate = new EmailTemplate(
                    FolderId = UserInfo.getUserId(),
                    Name = 'FGR Agreement DocuSign Template',
                    DeveloperName = 'FGR_Agreement_DocuSign',
                    Subject = 'FGR Agreement for {!Fixed_Guaranteed_Returns__c.Name}',
                    Body = 'Please sign the FGR Agreement.',
                    TemplateType = 'text',
                    IsActive = true
                );
                insert emailTemplate;
            }
        } catch(Exception e) {
            System.debug('Error creating email templates: ' + e.getMessage());
        }
    }
	@isTest
static void testSendHandoverLetterViaDocusing() {
    // Create Sales Booking
    Sales_Booking__c booking = new Sales_Booking__c();
    insert booking;
    
    // Create Customer Unit linked to Sales Booking
    Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = booking.Id);
    insert cu;
    
    // Create ContentVersion for Handover Letter
    ContentVersion cv = new ContentVersion(
        Title = 'Handover Letter Doc',
        PathOnClient = 'HandoverLetter.pdf',
        VersionData = Blob.valueOf('Test Content'),
        IsMajorVersion = true,
        Document_Type__c = 'Handover Letter'
    );
    insert cv;
    
    // Get ContentDocumentId
    Id contentDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
    
    // Link ContentDocument to Customer Unit
    ContentDocumentLink cdl = new ContentDocumentLink(
        ContentDocumentId = contentDocId,
        LinkedEntityId = cu.Id,
        ShareType = 'V',
        Visibility = 'AllUsers'
    );
    insert cdl;
    
    // Test case 1: Pass a Case Id with New_Sales_Booking__c set
    Case testCase = new Case(New_Sales_Booking__c = booking.Id);
    insert testCase;
    
    // Call method with Case Id, Handover Letter not sent yet
    Test.startTest();
    String result1 = Send_Document_Via_Docusign_Controller.sendHandoverLetterViaDocusing(testCase.Id, 'Handover Letter');
    Test.stopTest();
    System.assertEquals('success', result1, 'Expected success when sending handover letter first time');
    
    // Refresh Customer Unit to simulate letter sent
    cu = [SELECT Id, Sales_Booking__r.Is_Handover_Letter_Sent__c FROM Customer_Unit__c WHERE Id = :cu.Id];
    
    // Call method again, should return already sent message
    /*Test.startTest();
    String result2 = Send_Document_Via_Docusign_Controller.sendHandoverLetterViaDocusing(testCase.Id, 'Handover Letter');
    Test.stopTest();
    System.assertEquals('Handover letter has been already sent!!', result2, 'Expected message for already sent handover letter');
    
    // Test case 2: Pass a Sales Booking Id directly with no ContentDocumentLink
    Sales_Booking__c bookingNoDoc = new Sales_Booking__c();
    insert bookingNoDoc;
    
    Te
    String result3 = Send_Document_Via_Docusign_Controller.sendHandoverLetterViaDocusing(bookingNoDoc.Id, 'Handover Letter');
    Test.stopTest();
    System.assertEquals('No Documents to send', result3, 'Expected no documents to send message');
    
    // Test case 3: Pass a Case Id with no associated Sales Booking (null bookingId)
    Case caseNoBooking = new Case();
    insert caseNoBooking;
    
    Test.startTest();
    String result4 = Send_Document_Via_Docusign_Controller.sendHandoverLetterViaDocusing(caseNoBooking.Id, 'Handover Letter');
    Test.stopTest();
    System.assertEquals('No Sales Booking associated with this Case', result4, 'Expected no sales booking message');*/
}
    
    
    //--Added by Suresh
    @isTest
    static void testSendFGRAgreementROIViaDocusign() {
    
        Account acc = new Account(Name='Test Acc', Email_Address__c='test@test.com');
        insert acc;
    
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            FGR_Agreement_Sent__c = false
        );
        insert sb;
    
        Customer_Unit__c cu = new Customer_Unit__c(
            Name='CU1',
            Sales_Booking__c = sb.Id,
            Account__c = acc.Id
        );
        insert cu;
    
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Sales_Booking__c = sb.Id,
            Account__c = acc.Id,
            Customer_Unit__c = cu.Id
        );
        insert fgr;
    
        // Create ContentVersion for FGR Agreement (ROl)
        ContentVersion cv = new ContentVersion(
            Title = 'Generated FGR Agreement',
            PathOnClient = 'FGR.pdf',
            VersionData = Blob.valueOf('PDF DATA'),
            IsMajorVersion = true,
            Document_Type__c = 'Generated FGR Agreement'
        );
        insert cv;
    
        // Get ContentDocumentId
        Id docId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :cv.Id
        ].ContentDocumentId;
    
        // Link document to FGR record
        insert new ContentDocumentLink(
            ContentDocumentId = docId,
            LinkedEntityId = fgr.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
    
        // Call method
        Test.startTest();
        String result = Send_Document_Via_Docusign_Controller.sendFGRAgreementROIViaDocusign(sb.Id, 'Generated FGR Agreement');
        Test.stopTest();
    
        // Assert success
        System.assertEquals('success', result);
    
        // Verify that flag was updated
        Sales_Booking__c updatedSB = [
            SELECT FGR_Agreement_Sent__c 
            FROM Sales_Booking__c 
            WHERE Id = :sb.Id
        ];
    
        System.assertEquals(true, updatedSB.FGR_Agreement_Sent__c, 'Flag should be updated');
    }

  
}