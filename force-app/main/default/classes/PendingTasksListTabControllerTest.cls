@isTest
public class PendingTasksListTabControllerTest {
    @testSetup
    static void setupTestData() {
		 Profile p = [SELECT Id FROM Profile WHERE Name='System Administrator' LIMIT 1];
		 
		 User testUser = new User(
            LastName = 'testrUser',
            Username='test4656@example.com',
            Email='testusear@example.com',
            Alias='tist',
            ProfileId=p.Id,
            TimeZoneSidKey='America/Los_Angeles',
            LocaleSidKey='en_US',
            EmailEncodingKey='UTF-8',
            LanguageLocaleKey='en_US',
            UserRoleId=null // Assign a role if needed
        );
        insert testUser;
        Agency__c agency = new Agency__c (Phone_Number__c = '987654321');
        insert agency;
   Account acc = new Account(
    Name = 'Test Customer Account'
);
insert acc;          
		Project__c project = new Project__c(Project_Code__c = 'XYLnml');
        insert project;
        
        Deal_Exception_Request__c der=new Deal_Exception_Request__c(Project__c = project.Id);
        insert der;
        
		Sales_Booking__c salesBooking = new Sales_Booking__c( Project__c = project.id, Deal_Exception_Request__c =der.Id);
        insert salesBooking;
        
        Sales_Booking__c salesBooking2 = new Sales_Booking__c( Project__c = project.id);
        insert salesBooking2;
        Calling_List__c cl = new Calling_List__c(
            Account__c = acc.Id,
            Project__c = project.Id
        );
        insert cl;
        Agency_Onboarding__c ao = new Agency_Onboarding__c(
            Agency_Name__c = 'Test Agency'
        );
        insert ao;
        Commission_Detail__c cd = new Commission_Detail__c(
            Agency__c = agency.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert cd;
        Task taskCL = new Task(
            Subject = 'Task related to Calling List',
            WhatId = cl.Id,
            Status = 'Open',
            OwnerId = testUser.Id
        );
        insert taskCL;
        Task taskAO = new Task(
            Subject = 'Task related to Agency Onboarding',
            WhatId = ao.Id,
            Status = 'Open',
            OwnerId = testUser.Id
        );
        insert taskAO;
        Task taskCD = new Task(
            Subject = 'Task related to Commission',
            WhatId = cd.Id,
            Status = 'Open',
            OwnerId = testUser.Id
        );
        insert taskCD;
		
        Case caseRecord = new Case(
            Subject = 'Test Case',
            Status = 'New',
            OwnerId = testUser.Id
        );
        insert caseRecord;
        
		List<EOI__c> eoi = TestDataFactoryClass.createEOIs(1, true, project.id, agency.id);
		
		Task task1 = new Task(
            Subject='Task related to Sales Booking',
            WhatId=salesBooking.Id,
            Status='Open',
            Priority='High',
            OwnerId=testUser.Id,
            ActivityDate=Date.today()
        );

        // Create a Task record linked to the EOI__c
        Task task2 = new Task(
            Subject='Task related to EOI',
            WhatId=[SELECT Id FROM EOI__c LIMIT 1].Id,
            Status='Open',
            Priority='Medium',
            OwnerId=testUser.Id,
            ActivityDate=Date.today()
        );
		Task task3 = new Task(
            Subject='Task related to Case',
            WhatId=caseRecord.Id,
            Status='Open',
            Priority='Medium',
            OwnerId=testUser.Id,
            ActivityDate=Date.today()
        );
        Task task4 = new Task(
            Subject='Task related to DER',
            WhatId=der.Id,
            Status='Open',
            Priority='High',
            OwnerId=testUser.Id,
            ActivityDate=Date.today()
        );
        insert new List<Task>{ task1, task2, task3, task4 };
		
            System.runAs(testUser) {
                Map<String, Object> result = PendingTasksListTabController.getUserTasksBasedOnTaskStatus('Open');
                
                List<PendingTasksListTabController.TaskWrapper> tasks = (List<PendingTasksListTabController.TaskWrapper>) result.get('tasks');
                
                Set<String> taskSubjects = new Set<String>();
for (PendingTasksListTabController.TaskWrapper tw : tasks) {
    taskSubjects.add(tw.subject);
}

System.assert(
    taskSubjects.contains('Task related to Sales Booking'),
    'Sales Booking task should exist'
);
System.assert(
    taskSubjects.contains('Task related to EOI'),
    'EOI task should exist'
);
System.assert(
    taskSubjects.contains('Task related to DER'),
    'DER task should exist'
);
System.assert(
    taskSubjects.contains('Task related to Calling List'),
    'Calling List task should exist'
);
System.assert(
    taskSubjects.contains('Task related to Agency Onboarding'),
    'Agency Onboarding task should exist'
);
System.assert(
    taskSubjects.contains('Task related to Commission'),
    'Commission task should exist'
);
System.assert(
    taskSubjects.contains('Task related to Case'),
    'Case task should exist'
);

                
                Boolean isSucccess= PendingTasksListTabController.bulkUpdateTheTask('On Hold', 'Others', 'Holiday' ,new List<id> {task1.id,task2.id}); 
                
                PendingTasksListTabController.getUserTasks();
            }
    }
     @isTest
    static void testCommonProfilesMatch() {
        // Setup: Create a user with a profile that matches commonProfiles
        Profile testProfile = [SELECT Id, Name FROM Profile 
                               WHERE Name IN :Samana_Constants.commonProfiles 
                               LIMIT 1];
        
        User testUser = new User(
            Alias = 'testUser',
            Email = 'testuser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = testProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'testuser' + System.now().getTime() + '@testorg.com'
        );
        
        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PendingTasksListTabController.getProfileIdsByNames('commonProfiles');
            Test.stopTest();
            
            System.assert(result, 'Expected result to be true for common profiles');
        }
    }
}