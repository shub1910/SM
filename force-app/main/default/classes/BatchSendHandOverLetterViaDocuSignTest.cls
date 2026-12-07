/**
* @File Name : BatchSendHandOverLetterViaDocuSignTest.cls
* @Description :
* @Author :Amar Mishra
* @Last Modified By :
* @Last Modified On : August 4, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | August 4, 2025 |   | Initial Version
**/


@isTest
Public class BatchSendHandOverLetterViaDocuSignTest {
    
	private static String MOCK_UUID = '00000000-0000-0000-0000-000000000000';

	@TestSetup
    static void setupTestData() {
        // Create Operating Unit with signatory info
        /*Operating_Unit__c ou = new Operating_Unit__c(
            Name = 'Test Operating Unit',
            Handover_Letter_Authorize_Signatory__c = 'Test Signatory',
            HandoverLetter_Authorize_Signatory_Email__c = 'signatory@test.com'
        );
        insert ou;*/

        // Create Project linked to Operating Unit
        Project__c proj = new Project__c(
            Name = 'Test Project'
            //Operating_Unit__c = ou.Id
        );
        insert proj;

        // Create Sales Booking with POA info
        Sales_Booking__c sb = new Sales_Booking__c(
            POA_Email__c = 'poa@test.com',
            POA_Name__c = 'POA Test'
        );
        insert sb;

        // Create Customer Unit linked to Sales Booking and Project
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c = sb.Id,
            SPA_Status__c = 'Active',
            Project__c = proj.Id
        );
        insert cu;

        // Create ContentVersion for Handover Letter document
        ContentVersion cv = new ContentVersion(
            Title = 'Test Handover Letter',
            PathOnClient = 'handover.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'Handover Letter'
        );
        insert cv;
		cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];

        // Link ContentDocument to Customer Unit
        ContentDocument cd = [SELECT Id FROM ContentDocument WHERE Id = :cv.ContentDocumentId LIMIT 1];
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cd.Id,
            LinkedEntityId = cu.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert cdl;
        Id folderId = '00ldx000000KlUDAA0';
		Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
		User testUser = new User(
            Alias = 'tuser',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'TestUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'testuser' + DateTime.now().getTime() + '@example.com'
        );
        insert testUser;
        System.runAs(testUser) {
			//EmailFolder folder = [SELECT Id FROM EmailFolder WHERE Name = 'Unfiled Public Email Templates' LIMIT 1];
			/*BrandTemplate bt = [SELECT Id FROM BrandTemplate LIMIT 1];
			
			EmailTemplate et = new EmailTemplate(
            Name = 'Handover_Letter_Docusign',
            DeveloperName = 'Handover_Letter_Docusign',
            Subject = 'Handover Letter for {!Customer_Unit__c.Name}',
            HtmlValue = '<html><body>Test Body</body></html>',
            Body = 'Test Body',
			FolderId = folderId,
        	TemplateType = 'html',
			BrandTemplateId = bt.Id,
			TemplateStyle = 'style1'
            );
            insert et;*/
		}

        // Create Email Template for Handover Letter
       

        // Create Account and Case linked to Account
        Account acc = new Account(Name = 'Test Account', Email_Address__c = 'account@test.com');
        insert acc;

        Case c = new Case(AccountId = acc.Id, Status = 'New');
        insert c;
    }
	@isTest
    static void testBatchExecution() {
        // Query test data
        Sales_Booking__c sb = [SELECT Id, POA_Email__c, POA_Name__c FROM Sales_Booking__c LIMIT 1];
        Case c = [SELECT Id FROM Case LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :sb.Id LIMIT 1];

        // Get ContentDocumentLink to retrieve LatestPublishedVersionId as template ID
        ContentDocumentLink cdl = [SELECT ContentDocument.LatestPublishedVersionId FROM ContentDocumentLink WHERE LinkedEntityId = :cu.Id LIMIT 1];
        String tempID = cdl.ContentDocument.LatestPublishedVersionId;

        Test.startTest();
		Batch_Send_Handover_Letter_via_Docusign batch = new Batch_Send_Handover_Letter_via_Docusign( sb.Id,c.Id,'Handover Letter',MOCK_UUID);
        //Batch_Send_Handover_Letter_via_Docusign batch = new Batch_Send_Handover_Letter_via_Docusign(sb.Id, c.Id, 'Handover Letter', tempID);
        Database.executeBatch(batch, 1);

        Test.stopTest();

        // Verify Sales Booking updated fields
        Sales_Booking__c updatedSB = [SELECT Deal_Status__c, Handover_Letter_Status__c, Is_Handover_Letter_Sent__c FROM Sales_Booking__c WHERE Id = :sb.Id];
        System.assertEquals('Handover Letter - Execution in Progress', updatedSB.Deal_Status__c);
        System.assertEquals('Handover Letter Sent for Buyer Signature', updatedSB.Handover_Letter_Status__c);
        System.assertEquals(true, updatedSB.Is_Handover_Letter_Sent__c);
    }

	@isTest
    static void testGetAllRecepientsFromSalesBooking() {
        Sales_Booking__c sb = [SELECT Id, POA_Email__c, POA_Name__c FROM Sales_Booking__c LIMIT 1];
        Case c = [SELECT Id FROM Case LIMIT 1];

        Batch_Send_Handover_Letter_via_Docusign batch = new Batch_Send_Handover_Letter_via_Docusign(sb.Id, c.Id, 'Handover Letter', MOCK_UUID);

        List<dfsle.Recipient> recipients = batch.getAllRecepientsFromSalesBooking(
            sb.Id,
            sb.POA_Email__c,
            sb.POA_Name__c,
            'Test Signatory',
            'signatory@test.com'
        );

        System.assertNotEquals(null, recipients);
        System.assert(recipients.size() > 0, 'Recipients list should not be empty');
    }

	@isTest
    static void testBatchExecutionWithoutAccountEmail() {
        // Remove Account email to test fallback scenario
        Case c = [SELECT Id, Account.Email_Address__c FROM Case LIMIT 1];
        Account acc = [SELECT Id, Email_Address__c FROM Account WHERE Id = :c.AccountId];
        acc.Email_Address__c = null;
        update acc;

        Sales_Booking__c sb = [SELECT Id, POA_Email__c, POA_Name__c FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :sb.Id LIMIT 1];
        ContentDocumentLink cdl = [SELECT ContentDocument.LatestPublishedVersionId FROM ContentDocumentLink WHERE LinkedEntityId = :cu.Id LIMIT 1];
        String tempID = cdl.ContentDocument.LatestPublishedVersionId;

        Test.startTest();
        Batch_Send_Handover_Letter_via_Docusign batch = new Batch_Send_Handover_Letter_via_Docusign(sb.Id, c.Id, 'Handover Letter', MOCK_UUID);
        Database.executeBatch(batch, 1);
        Test.stopTest();

        // Just ensure no exceptions and batch runs
        System.assert(true);
    }
}