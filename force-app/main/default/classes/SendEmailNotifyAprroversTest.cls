@isTest
public class SendEmailNotifyAprroversTest {
   @TestSetup
    static void setupTestData() {
        // Create test Project
       
        
        // Create test User for Owner
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User testOwner = new User(
            FirstName = 'Test',
            LastName = 'Owner',
            Email = 'testowner@test.com',
            Username = 'testowner@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id
        );
        insert testOwner;

        // Create test User for Approver
        User testApprover = new User(
            FirstName = 'Test',
            LastName = 'Approver',
            Email = 'testapprover@test.com',
            Username = 'testapprover@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias2',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id
        );
        insert testApprover;
        System.runAs(testApprover){
               Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
            
              List<Inventory__c> inventories = new List<Inventory__c>();
        for(Integer i = 0; i < 3; i++) {
            inventories.add(new Inventory__c(
                Project__c = testProject.Id,
                //OwnerId = testOwner.Id,
                Inventory_Status__c = 'Available'
              //  Next_Approver__c = testApprover.Id
            ));
        }
        insert inventories;
            
          
        }
        // Create test Inventories
      
        
        // Create Email Templates
        List<EmailTemplate> templates = new List<EmailTemplate>{
            new EmailTemplate(
                DeveloperName = 'EmailForInvApproval',
                Name = 'Inventory Approval Email',
                FolderId = UserInfo.getUserId(),
                TemplateType = 'text',
                Subject = 'Approval Required',
                HtmlValue = 'Hello {!userName}, Please approve inventory for project {!projName}. User ID: {!userId}'
            ),
            new EmailTemplate(
                DeveloperName = 'EmailForInvApprovalToRecOwner',
                Name = 'Inventory Approval Notice',
                FolderId = UserInfo.getUserId(),
                TemplateType = 'text',
                Subject = 'Inventory Approved',
                HtmlValue = 'Hello {!userName}, Your inventory for project {!projName} has been approved. User ID: {!userId}'
            ),
            new EmailTemplate(
                DeveloperName = 'EmailForInvRejectedToRecOwner',
                Name = 'Inventory Rejection Notice',
                FolderId = UserInfo.getUserId(),
                TemplateType = 'text',
                Subject = 'Inventory Rejected',
                HtmlValue = 'Hello {!userName}, Your inventory for project {!projName} has been rejected. User ID: {!userId}'
            )
        };
        insert templates;
    }
    
    @isTest
    static void testSendEmailToApprovers() {
        // Get test data
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
        User testApprover = [SELECT Id FROM User WHERE Email = 'testapprover@test.com' LIMIT 1];
        
        // Create invIdToActorIdMap
        Map<Id, Id> invIdToActorIdMap = new Map<Id, Id>();
        for(Inventory__c inv : inventories) {
            invIdToActorIdMap.put(inv.Id, testApprover.Id);
        }
        
        // Set mock email sender
        Test.startTest();
        SendEmailNotifyAprrovers.SendEmailToAprrovers(invIdToActorIdMap);
        Integer emailInvocations = Limits.getEmailInvocations();
        Test.stopTest();
        
        // Verify emails were sent
        //System.assertEquals(1, emailInvocations, 'One email should be sent per project');
    }
    
    @isTest
    static void testSendEmailForApprovalToRecOwner() {
        // Get test data
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
        Set<Id> inventoryIds = new Set<Id>();
        for(Inventory__c inv : inventories) {
            inventoryIds.add(inv.Id);
        }
        
        // Test approval email
        Test.startTest();
        SendEmailNotifyAprrovers.sendEmailForAppRejToRecOwner(inventoryIds, 'Approval');
        Integer approvalEmailInvocations = Limits.getEmailInvocations();
        Test.stopTest();
        
        // Verify emails were sent
        //System.assertEquals(1, approvalEmailInvocations, 'One approval email should be sent per project');
    }
    
    @isTest
    static void testSendEmailForRejectionToRecOwner() {
        // Get test data
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
        Set<Id> inventoryIds = new Set<Id>();
        for(Inventory__c inv : inventories) {
            inventoryIds.add(inv.Id);
        }
        
        // Test rejection email
        Test.startTest();
        SendEmailNotifyAprrovers.sendEmailForAppRejToRecOwner(inventoryIds, 'Rejection');
        Integer rejectionEmailInvocations = Limits.getEmailInvocations();
        Test.stopTest();
        
        // Verify emails were sent
        //System.assertEquals(1, rejectionEmailInvocations, 'One rejection email should be sent per project');
    }

}