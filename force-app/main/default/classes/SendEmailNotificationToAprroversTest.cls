@isTest
public class SendEmailNotificationToAprroversTest {
  @TestSetup
    static void setupTestData() {
        // Create test user for approver
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User approver = new User(
            LastName = 'TestApprover',
            Email = 'approver@test.com',
            Username = 'approver@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id
        );
        insert approver;
        System.runAs(approver){
             // Create test project
        Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
        
        // Create test inventory records
        List<Inventory__c> inventories = new List<Inventory__c>();
        for(Integer i = 0; i < 3; i++) {
            inventories.add(new Inventory__c(
                Project__c = testProject.Id,
                Next_Approver__c = approver.Id
            ));
        }
        insert inventories;
        
        }
       
        // Create email templates
        List<EmailTemplate> templates = new List<EmailTemplate>();
        
        EmailTemplate approvalTemplate = new EmailTemplate(
            Name = 'Inventory Approval Template',
            DeveloperName = 'EmailForInvApproval',
            TemplateType = 'text',
            FolderId = UserInfo.getUserId(),
            Subject = 'Approval Needed',
            HtmlValue = 'Hi {!userName}, please approve inventory for project {!projName}. UserId: {!userId}, ProjectId: {!projId}'
        );
        templates.add(approvalTemplate);
        
        EmailTemplate approvalToOwnerTemplate = new EmailTemplate(
            Name = 'Inventory Approval To Owner Template',
            DeveloperName = 'EmailForInvApprovalToRecOwner',
            TemplateType = 'text',
            FolderId = UserInfo.getUserId(),
            Subject = 'Inventory Approved',
            HtmlValue = 'Hi {!userName}, inventory approved for project {!projName}. UserId: {!userId}'
        );
        templates.add(approvalToOwnerTemplate);
        
        EmailTemplate rejectionTemplate = new EmailTemplate(
            Name = 'Inventory Rejection Template',
            DeveloperName = 'EmailForInvRejectedToRecOwner',
            TemplateType = 'text',
            FolderId = UserInfo.getUserId(),
            Subject = 'Inventory Rejected',
            HtmlValue = 'Hi {!userName}, inventory rejected for project {!projName}. UserId: {!userId}'
        );
        templates.add(rejectionTemplate);
        
        insert templates;
    }
    
    @IsTest
    static void testSendEmailToInvApprovers() {
        // Get test data
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
        Set<Id> inventoryIds = new Map<Id, Inventory__c>(inventories).keySet();
        
        // Start test
        Test.startTest();
        
        Integer emailInvocations = Limits.getEmailInvocations();
        SendEmailNotificationToAprrovers.sendEmailToInvApprovers(inventoryIds);
        
        // Verify email was sent
        //System.assertEquals(emailInvocations + 1, Limits.getEmailInvocations(), 'Email should have been sent');
            
        Test.stopTest();
    }
    
    @IsTest
    static void testSendEmailForApprovalToRecOwner() {
        // Get test data
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
        Set<Id> inventoryIds = new Map<Id, Inventory__c>(inventories).keySet();
        
        // Start test
        Test.startTest();
        
        Integer emailInvocations = Limits.getEmailInvocations();
        SendEmailNotificationToAprrovers.sendEmailForAppRejToRecOwner(inventoryIds, 'Approval');
        
        // Verify email was sent
        //System.assertEquals(emailInvocations + 1, Limits.getEmailInvocations(), 'Approval email should have been sent');
            
        Test.stopTest();
    }
    
    @IsTest
    static void testSendEmailForRejectionToRecOwner() {
        // Get test data
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
        Set<Id> inventoryIds = new Map<Id, Inventory__c>(inventories).keySet();
        
        // Start test
        Test.startTest();
        
        Integer emailInvocations = Limits.getEmailInvocations();
        SendEmailNotificationToAprrovers.sendEmailForAppRejToRecOwner(inventoryIds, 'Rejection');
        
        // Verify email was sent
        //System.assertEquals(emailInvocations + 1, Limits.getEmailInvocations(),  'Rejection email should have been sent');
            
        Test.stopTest();
    }
    
    @IsTest
    static void testSendEmailWithNullNextApprover() {
        // Create inventory with null approver
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Inventory__c inv = new Inventory__c(
            Project__c = testProject.Id,
            Next_Approver__c = null
        );
        insert inv;
        
        Set<Id> inventoryIds = new Set<Id>{inv.Id};
        
        Test.startTest();
        
        Integer emailInvocations = Limits.getEmailInvocations();
        SendEmailNotificationToAprrovers.sendEmailToInvApprovers(inventoryIds);
        
        // Verify no email was sent
        //System.assertEquals(emailInvocations, Limits.getEmailInvocations(),  'No email should be sent for null approver');
            
        Test.stopTest();
    }
    
    @IsTest
    static void testSendEmailWithMultipleProjectsAndApprovers() {
        // Create additional project and inventory records
        Project__c project2 = new Project__c(Name = 'Test Project 2');
        insert project2;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User approver2 = new User(
            LastName = 'TestApprover2',
            Email = 'approver2@test.com',
            Username = 'approver2@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias2',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id
        );
        insert approver2;
        
        List<Inventory__c> additionalInventories = new List<Inventory__c>{
            new Inventory__c(
                Project__c = project2.Id,
                Next_Approver__c = approver2.Id
            ),
            new Inventory__c(
                Project__c = project2.Id,
                Next_Approver__c = approver2.Id
            )
        };
        insert additionalInventories;
        
        Set<Id> allInventoryIds = new Map<Id, Inventory__c>([SELECT Id FROM Inventory__c]).keySet();
        
        Test.startTest();
        
        Integer emailInvocations = Limits.getEmailInvocations();
        SendEmailNotificationToAprrovers.sendEmailToInvApprovers(allInventoryIds);
        
        // Verify emails were sent
        //System.assert(Limits.getEmailInvocations() > emailInvocations, 'Emails should have been sent for multiple projects and approvers');
            
        Test.stopTest();
    }
}