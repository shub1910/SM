@isTest
public with sharing class LeadReassignmentControllerTest {
    @TestSetup
    static void setupData(){
       	User testUser = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];
        //creating leads
        Lead lead1 = new Lead(
            FirstName = 'Lead',
            LastName = 'one',
            Company = 'Test Company 1',
            LeadSource = 'Digital',
            Rating = 'Hot',
            MobilePhone = '12345778', 
            Email = 'test@gmail.com', 
            Status = 'Open - Not Contacted',
            Priority__c = 'P1'
        );

        insert lead1;

        Lead lead2 = new Lead(
            FirstName = 'Lead',
            LastName = 'Two',
            Company = 'Test Company 2',
            LeadSource = 'Referral',
            Rating = 'Cold',
            MobilePhone = '12345778',
            Email = 'test@gmail.com', 
            Status = 'Working - Contacted',
            Priority__c = 'P3'
        );
        insert lead2;
        
    }
    @isTest
    static void testGetPicklistFieldsValueset() {
        UserRole role1 = new UserRole(Name='Test Role 1');
        insert role1;
        Test.startTest();
        List<LeadReassignmentController.PicklistFieldDetails> picklistFields = LeadReassignmentController.getPicklistFieldsValueset();
        Test.stopTest();

        System.assertNotEquals(0, picklistFields.size(), 'Picklist fields should not be empty');
    }
    @isTest
    static void testIsGenerationOf() {
    	UserRole role1 = new UserRole(Name='Test Role 1');
        insert role1;
        
        UserRole role2 = new UserRole(Name='Test Role 2');
        insert role2;

        Map<Id, UserRole> userRoleMap = new Map<Id, UserRole>([SELECT Id, Name, ParentRoleId FROM UserRole]);
        Set<Id> includeRootUserIds = new Set<Id>{role1.Id};
        Set<Id> excludeRootUserIds = new Set<Id>{role2.Id};

        Boolean isGen = LeadReassignmentController.isGenerationOf(role1.Id, userRoleMap, includeRootUserIds, true);
        System.assert(isGen, 'Role1 should be in the generation of includeRootUserIds');
        
        Boolean isNotGen = LeadReassignmentController.isGenerationOf(role2.Id, userRoleMap, excludeRootUserIds, false);
        System.assert(isNotGen == false, 'Role2 should not be in the generation of excludeRootUserIds');
    }
    @isTest
    static void testGetFilteredList(){
        User testUser = [SELECT Id FROM User LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Project__c pro = new Project__c();
        insert pro;
        
        LeadReassignmentController.Filter  filter = new LeadReassignmentController.Filter();
        filter.Leadsource = 'Digital';
        filter.Rating = 'Hot';
        filter.Status = 'Open - Not Contacted';
        filter.Nationality = 'American';
        filter.CountryOfResidence = 'USA';
        filter.Priority = 'P1';
        filter.Project = pro.id;
       // filter.FromDate = Date.today().addDays(+2).format(); // Include leads from two days ago
      //  filter.ToDate = Date.today().format(); // Until today
      	filter.Priority = 'Low';
        filter.AssignedDate = '2025-01-21';
        filter.PlatformSource = 'Web';
        filter.DuplicateLead = true;
        filter.SubStatus = 'Line busy';
        filter.LeadId = testLead.Id;
        filter.Owners = new List<String>{testUser.Id};
       
        Test.startTest();
        List<Lead> filteredLeads = LeadReassignmentController.getFilteredList(filter);
        Test.stopTest();

  //      System.assertEquals(1,[SELECT count() FROM Lead WHERE Email = 'test@example.com']);
   //     System.assertEquals('Lead One', filteredLeads[0].FirstName + ' ' + filteredLeads[0].LastName, 'Lead One should match the filter');
    }
    @isTest
    static void testUpdateLeadsOwner(){
        LeadSourceAndReAssignmentMapping__mdt webMapping = new LeadSourceAndReAssignmentMapping__mdt(
            MasterLabel = 'Web', 
            Reassign__c = true
        );
        
        LeadSourceAndReAssignmentMapping__mdt emailMapping = new LeadSourceAndReAssignmentMapping__mdt(
            MasterLabel = 'Email', 
            Reassign__c = false
        );

        // Create a list to hold the metadata records
        List<LeadSourceAndReAssignmentMapping__mdt> mappings = new List<LeadSourceAndReAssignmentMapping__mdt>{ webMapping, emailMapping };
        
   /*    	User testUser = new User(
            Username = 'testuser24569@example.com', 
            Email = 'newtest11@gmail.com', 
            ProfileId = [SELECT Id FROM Profile WHERE Name='Standard User'].Id, 
            LastName = 'Test', 
            FirstName = 'User', 
            IsActive = true,
            Alias = 'testu2',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser;*/
        
       Assignment_Resource__c assignmentResource = new Assignment_Resource__c(
            User__c = UserInfo.getUserId(),
            Current_Workload__c = 0,
            Capacity__c = 10,
            is_Active__c = true
        );
        insert assignmentResource;
        
        // Create a lead to be updated
        Lead testLead1  = new Lead(
            LastName = 'Test Lead 1',
            Company = 'Test Company',
            MobilePhone = '12345778',
            Email = 'test@gmail.com', 
            LeadSource = 'Web',
            Status = 'Open - Not Contacted',
            OwnerId = UserInfo.getUserId() 
        );
        Lead testLead2 = new Lead(
            LastName = 'Test Lead 2',
            Company = 'Test Company',
            MobilePhone = '12345778',
            Email = 'test2@gmail.com',
            OwnerId = UserInfo.getUserId(),
            Rating = 'Cold'
        );
        insert new List<Lead>{ testLead1, testLead2 };

     /*   List<LeadReassignmentController.LeadWrapper> leadWrappers = new List<LeadReassignmentController.LeadWrapper>();
        LeadReassignmentController.LeadWrapper testLeadWrapper = new LeadReassignmentController.LeadWrapper();
        leadWrappers.add(new LeadWrapper(testLead1.Id, UserInfo.getUserId(), 'Duplicate Queue', ''));
        leadWrappers.add(new LeadWrapper(testLead2.Id, UserInfo.getUserId(), '', ''));*/
        
        LeadReassignmentController.LeadWrapper testLeadWrapper = new LeadReassignmentController.LeadWrapper();
        testLeadWrapper.Id = testLead1.Id;
        testLeadWrapper.Reason = 'Duplicate Queue';
        
        List<LeadReassignmentController.LeadWrapper> leadWrappers = new List<LeadReassignmentController.LeadWrapper> { testLeadWrapper };
            
        Test.startTest();
        Id newOwnerId = UserInfo.getUserId();
        LeadReassignmentController.updateLeadsOwner(leadWrappers, newOwnerId);
        Test.stopTest();
        
       	Lead updatedLead1 = [SELECT OwnerId, Assigned_to__c, Assigned_Date__c, New_Reassigned_Lead__c FROM Lead WHERE Id = :testLead1.Id];
       	Lead updatedLead2 = [SELECT OwnerId, Assigned_to__c, Assigned_Date__c, New_Reassigned_Lead__c FROM Lead WHERE Id = :testLead2.Id];
    }
}