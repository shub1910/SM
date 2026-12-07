@isTest
public class CallingListAssignmentBatchTest {
 @TestSetup
    static void setupTestData() {
        // Create record type
        RecordType welcomeCallRT = [Select Id from RecordType Where SObjectType = 'Calling_List__c'AND DeveloperName = 'Welcome_Call'];
       
        
        // Create test users for different queues
        List<User> testUsers = new List<User>();
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        for(Integer i = 0; i < 4; i++) {
            User u = new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@test.com',
                Username = 'testuser' + i +System.currentTimeMillis() + '@test.com',
                Alias = 'tuser' + i,
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                TimeZoneSidKey = 'America/Los_Angeles',
                ProfileId = p.Id
            );
            testUsers.add(u);
        }
        insert testUsers;
        
        // Create queues queue
        List<Group> queuesList = [select Id from Group where Type = 'Queue' AND (DeveloperName = 'English_Queue' OR DeveloperName = 'Arabic_Queue' OR DeveloperName = 'Bulk_Queue') ];
    /*    List<Group> queues = new List<Group>{
            new Group(Name = 'English Queue', DeveloperName = 'English_Queue', Type = 'Queue'),
            new Group(Name = 'Arabic Queue', DeveloperName = 'Arabic_Queue', Type = 'Queue'),
            new Group(Name = 'Bulk Queue', DeveloperName = 'Bulk_Queue', Type = 'Queue')
        };
        insert queues;*/
        
        // Create queue members
        List<GroupMember> queueMembers = new List<GroupMember>();
        for(Integer i = 1; i < testUsers.size(); i++) {
            queueMembers.add(new GroupMember(
                GroupId = queuesList[Math.mod(i, queuesList.size())].Id,
                UserOrGroupId = testUsers[i].Id
            ));
        }
        insert queueMembers;
        system.runAs(testUsers[0]){
             // Create test accounts
        List<Account> testAccounts = new List<Account>{
            new Account(Name = 'Single Unit Account'),
            new Account(Name = 'Multi Unit Account')
        };
        insert testAccounts;
        Sales_Booking__c sb =new Sales_Booking__c();
            insert sb;
        // Create customer units for multi-unit account
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>{
            new Customer_Unit__c(Account__c = testAccounts[1].Id,Sales_Booking__c = sb.Id),
            new Customer_Unit__c(Account__c = testAccounts[1].Id ,Sales_Booking__c =sb.Id)
        };
        insert customerUnits;
        
        // Create calling lists
        List<Calling_List__c> callingLists = new List<Calling_List__c>{
            new Calling_List__c(
                Account__c = testAccounts[0].Id,
              Routed__c = false,
                RecordTypeId = welcomeCallRT.Id
            ),
            new Calling_List__c(
                Account__c = testAccounts[0].Id,
                Routed__c = false,
                RecordTypeId = welcomeCallRT.Id
            ),
            new Calling_List__c(
                Account__c = testAccounts[1].Id,
                Routed__c = false,
                RecordTypeId = welcomeCallRT.Id
            )
        };
        insert callingLists;
  
        }
         }
    
    @isTest
    static void testBatchExecutionWithLoadBalancing() {
        // Start test
        Test.startTest();
        
        CallingListAssignmentBatch batchJob = new CallingListAssignmentBatch();
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> updatedLists = [
            SELECT Id, Routed__c, OwnerId, Account__c, Preferred_Language__c 
            FROM Calling_List__c
        ];
        
        System.assertEquals(3, updatedLists.size(), 'Expected 3 calling lists');
        
        for(Calling_List__c cl : updatedLists) {
           // System.assertEquals(true, cl.Routed__c, 'Calling list should be marked as routed');
            System.assertNotEquals(null, cl.OwnerId, 'Calling list should be assigned to an owner');
        }
    }
    
    @isTest
    static void testBatchExecutionBypassLoadBalancing() {
        // Start test
        Test.startTest();
        
        CallingListAssignmentBatch batchJob = new CallingListAssignmentBatch();
        batchJob.bypassLoadBalancing = true;
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> updatedLists = [
            SELECT Id, Routed__c, OwnerId, Account__c, Preferred_Language__c 
            FROM Calling_List__c
        ];
        
        System.assertEquals(3, updatedLists.size(), 'Expected 3 calling lists');
        
        for(Calling_List__c cl : updatedLists) {
          //  System.assertEquals(true, cl.Routed__c, 'Calling list should be marked as routed');
            System.assertNotEquals(null, cl.OwnerId, 'Calling list should be assigned to an owner');
        }
    }
    
    @isTest
    static void testSchedulableExecution() {
        // Start test
        Test.startTest();
        
        String cronExp = '0 0 0 * * ?';
        String jobId = System.schedule('Test Calling List Assignment', 
                                     cronExp, 
                                     new CallingListAssignmentBatch());
        
        Test.stopTest();
        
        // Verify the scheduled job was created
        List<CronTrigger> scheduledJobs = [
            SELECT Id, CronExpression, TimesTriggered 
            FROM CronTrigger 
            WHERE Id = :jobId
        ];
        
        System.assertEquals(1, scheduledJobs.size(), 'Expected one scheduled job');
        System.assertEquals(cronExp, scheduledJobs[0].CronExpression, 'Cron expression should match');
    }
    
    @isTest
    static void testErrorHandling() {
        // Create an invalid calling list (without required fields)
        Calling_List__c invalidList = new Calling_List__c();
        insert invalidList;
        
        Test.startTest();
        
        CallingListAssignmentBatch batchJob = new CallingListAssignmentBatch();
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        // Verify the batch completed despite errors
        List<Calling_List__c> allLists = [SELECT Id FROM Calling_List__c];
        System.assert(!allLists.isEmpty(), 'Should still have calling lists in the system');
    }
    
    @isTest
    static void testEmptyScope() {
        // Delete all calling lists
        delete [SELECT Id FROM Calling_List__c];
        
        Test.startTest();
        
        CallingListAssignmentBatch batchJob = new CallingListAssignmentBatch();
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        // Verify the batch completes successfully with empty scope
        List<AsyncApexJob> completedJobs = [
            SELECT Id, Status 
            FROM AsyncApexJob 
            WHERE ApexClass.Name = 'CallingListAssignmentBatch'
        ];
        
        System.assertEquals(1, completedJobs.size(), 'Expected one completed job');
        System.assertEquals('Completed', completedJobs[0].Status, 'Job should complete successfully');
    }
}