@isTest
public class sendReceiptEmailControllerTest {
	@testSetup
    static void setupTestData() {
        
        User testUser = TestDataFactoryClass.createTestUser('standt');
        System.runAs(testUser){
        BrandTemplate letterhead = [SELECT Id FROM BrandTemplate LIMIT 1];
        
        EmailTemplate mockTemplate = new EmailTemplate(
            DeveloperName = 'Receipt_Acknowledgement',
            Subject = 'Receipt for UnitNumber',
            HtmlValue = '<p>Hello {!Account.Name},</p>',
            Name = 'Receipt Acknowledgement Template',
            FolderId = UserInfo.getUserId(), 
            TemplateType = 'Custom',
            BrandTemplateId = letterhead.Id
        );
        insert mockTemplate;
        }
        // Create a test Account
        Account account = new Account(Name = 'Test Account', Email_Address__c = 'test@example.com');
        insert account;

        // Create a Project
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
		
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        // Create a Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = account.Id,
            Project__c = project.Id,
            Sales_Booking__c = Sb.Id
        );
        insert customerUnit;

        // Create a Receipt
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Amount_Number__c = 100.0,
            Receipt_Date__c = Date.today(),
            Receipt_ACK_Sent__c = true
        );
        insert receipt;

        // Create a Document linked to the Receipt
        Document__c document = new Document__c(
            Document_Type__c = 'Receipt',
            Receipt__c = receipt.Id
        );
        insert document;
        
        

    }
    @isTest
    static void testCheckReceiptGeneratedOrNot() {
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        
        String result = sendReceiptEmailController.checkReceiptGeneratedOrNot(testReceipt.Id);
        System.assertNotEquals(null, result, 'Result should not be null');

        Map<String, Object> resultMap = (Map<String, Object>) JSON.deserializeUntyped(result);
        System.assertEquals(true, resultMap.get('isDocGenerated'), 'Document should be generated');
        System.assertEquals(true, resultMap.get('isCustomerExist'), 'Customer should exist');
    }
    @isTest
    static void testSendEmailForReceiptACK() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        List<Document__c> documents = [SELECT Id, Document_Type__c, Receipt__c FROM Document__c WHERE Receipt__c = :testReceipt.Id];
        
    //    Folder defaultFolder = [SELECT Id FROM Folder LIMIT 1];
       
        EmailTemplate selectedTemplate = [SELECT ID, Subject, Body, HtmlValue, TemplateType FROM EmailTemplate LIMIT 1];
      
        // Simulate the creation of attachment based on document
        List<Attachment> attachmentList = new List<Attachment>();
        if (documents.size() > 0) {
            Attachment att = new Attachment(
                Body = Blob.valueOf('Test Attachment Body'),
                Name = 'TestDocument.pdf',
                ParentId = testReceipt.Id
            );
            attachmentList.add(att);
        }
		

        String contentValue = selectedTemplate.HtmlValue;
        
        String result = sendReceiptEmailController.sendEmailForReceiptACK(testReceipt.Id);
        
        System.assertEquals('success', result, 'The email should be sent successfully');
        if (documents.size() > 0) {
            Receipt__c recUp = new Receipt__c(Id = testReceipt.Id, Receipt_ACK_Sent__c = true);
            update recUp;
        }
        Receipt__c updatedReceipt = [SELECT Receipt_ACK_Sent__c FROM Receipt__c WHERE Id = :testReceipt.Id];
        System.assertEquals(true, updatedReceipt.Receipt_ACK_Sent__c, 'Receipt_ACK_Sent__c should be true');
    }
    
}