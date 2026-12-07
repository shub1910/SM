@isTest
public with sharing class TaskHistoryControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Completion__c = 25.0
        );
        insert testProject;
        
        // Create test Sales Booking
        sales_Booking__c sb = new sales_Booking__c();
        insert sb;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            sales_Booking__c = sb.Id,
            Name = 'Test Unit',
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            status__c = 'Active'
        );
        insert testUnit;
    
        // Create test Calling List with all required fields
        Calling_List__c cl = new Calling_List__c(
            Account__c = testAccount.Id,
            Customer_Unit__c = testUnit.Id,
            RecordTypeId = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByDeveloperName()
                .get('Collection_List').getRecordTypeId()
        );
        insert cl;
    }
    
    @isTest
    static void testGetTaskHistory() {
        // Get test record
        Calling_List__c cl = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        // Create multiple Task records with different statuses
        List<Task> tasks = new List<Task>{
            new Task(
                Subject = 'Task 1', 
                WhatId = cl.Id, 
                Status = 'Not Started', 
                OwnerId = UserInfo.getUserId()
            ),
            new Task(
                Subject = 'Task 2', 
                WhatId = cl.Id, 
                Status = 'In Progress', 
                OwnerId = UserInfo.getUserId(), 
                Description = 'With description'
            )
        };
        insert tasks;
        
        Test.startTest();
        // Test getTaskHistory method
        List<TaskHistoryController.TaskWrapper> wrappers = TaskHistoryController.getTaskHistory(cl.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateTaskStatusComplete() {
        // Get test record
        Calling_List__c cl = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        // Create Task record for Complete action
        Task completeTask = new Task(
            Subject = 'Complete Task', 
            WhatId = cl.Id, 
            Status = 'Not Started', 
            OwnerId = UserInfo.getUserId(),
            Description = 'Initial description'
        );
        insert completeTask;
        
        Test.startTest();
        // Test Complete action
        TaskHistoryController.TaskUpdateResult result = 
            TaskHistoryController.updateTaskStatus(completeTask.Id, 'Complete', 'Completing task with description');
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateTaskStatusReject() {
        // Get test record
        Calling_List__c cl = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        // Create Task record for Reject action
        Task rejectTask = new Task(
            Subject = 'Reject Task', 
            WhatId = cl.Id, 
            Status = 'In Progress', 
            OwnerId = UserInfo.getUserId()
        );
        insert rejectTask;
        
        Test.startTest();
        // Test Reject action
        TaskHistoryController.TaskUpdateResult result = 
            TaskHistoryController.updateTaskStatus(rejectTask.Id, 'Reject', 'Rejecting task');
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateTaskWithNullDescription() {
        // Get test record
        Calling_List__c cl = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        // Create Task record with null description
        Task noDescriptionTask = new Task(
            Subject = 'Task with No Description', 
            WhatId = cl.Id, 
            Status = 'Waiting on someone else', 
            OwnerId = UserInfo.getUserId(),
            Description = null
        );
        insert noDescriptionTask;
        
        Test.startTest();
        // Test updating a task with no description
        TaskHistoryController.TaskUpdateResult result = 
            TaskHistoryController.updateTaskStatus(noDescriptionTask.Id, 'Complete', 'Adding first comment to task');
        Test.stopTest();
    }
    
    @isTest
    static void testQueueOwnedTasks() {
        // First, try to find any existing queues
        List<Group> existingQueues = [SELECT Id FROM Group WHERE Type = 'Queue' LIMIT 1];
        
        // If no queues exist, we'll try the Handover Queue mentioned in the original test
        if (existingQueues.isEmpty()) {
            existingQueues = [SELECT Id FROM Group WHERE Type = 'Queue' AND Name = 'Handover Queue' LIMIT 1];
        }
        
        // Skip test if no queue is available
        if (existingQueues.isEmpty()) {
            return;
        }
        
        Group taskQueue = existingQueues[0];
            
        // Get test record
        Calling_List__c cl = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        // Create a task owned by the queue
        Task queueTask = new Task(
            Subject = 'Queue Owned Task',
            WhatId = cl.Id,
            Status = 'Not Started',
            OwnerId = taskQueue.Id
        );
        insert queueTask;
        
        Test.startTest();
        // Test permission checks for queue
        Boolean hasPermission = TaskHistoryController.hasPermissionToUpdateTask(taskQueue.Id);
        Boolean canUpdate = TaskHistoryController.checkTaskPermission(taskQueue.Id);
        
        // Test updating a queue-owned task
        try {
            TaskHistoryController.TaskUpdateResult result = 
                TaskHistoryController.updateTaskStatus(queueTask.Id, 'Complete', 'Completing queue task');
        } catch(Exception e) {
            // Exception might occur if current user doesn't have permission to update the queue task
        }
        Test.stopTest();
    }
    
    @isTest
    static void testPermissionMethods() {
        Test.startTest();
        // Test permission for current user
        Boolean selfPermission1 = TaskHistoryController.hasPermissionToUpdateTask(UserInfo.getUserId());
        Boolean selfPermission2 = TaskHistoryController.checkTaskPermission(UserInfo.getUserId());
        
        // Test permission for another user (if available)
        List<User> otherUsers = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];
        if (!otherUsers.isEmpty()) {
            Boolean otherPermission1 = TaskHistoryController.hasPermissionToUpdateTask(otherUsers[0].Id);
            Boolean otherPermission2 = TaskHistoryController.checkTaskPermission(otherUsers[0].Id);
        }
        
        // Test for a non-existent ID (but valid format)
        try {
            Id fakeId = Id.valueOf('005000000000000AAA');  // Fake User ID format
            Boolean fakePermission1 = TaskHistoryController.hasPermissionToUpdateTask(fakeId);
            Boolean fakePermission2 = TaskHistoryController.checkTaskPermission(fakeId);
        } catch(Exception e) {
            // Exception expected for non-existent ID
        }
        Test.stopTest();
    }
    
    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        try {
            // Try to get task history with an invalid ID
            TaskHistoryController.getTaskHistory('invalidId');
        } catch (Exception e) {
            // Exception expected
        }
        
        try {
            // Try to update a task with an invalid ID
            TaskHistoryController.updateTaskStatus('invalidId', 'Complete', 'Test Comment');
        } catch (Exception e) {
            // Exception expected
        }
        
        try {
            // Try to check permission with an invalid ID
            TaskHistoryController.hasPermissionToUpdateTask('invalidId');
        } catch (Exception e) {
            // Exception expected
        }
        
        try {
            // Try to check permission with an invalid ID
            TaskHistoryController.checkTaskPermission('invalidId');
        } catch (Exception e) {
            // Exception expected
        }
        Test.stopTest();
    }
    
    @isTest
    static void testNoPermissionScenario() {
        // Get test record
        Calling_List__c cl = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        // Find another user to create a task for
        List<User> otherUsers = [SELECT Id FROM User WHERE Id != :UserInfo.getUserId() AND IsActive = true LIMIT 1];
        if (!otherUsers.isEmpty()) {
            // Create a task owned by the other user
            Task otherUserTask = new Task(
                Subject = 'Other User Task',
                WhatId = cl.Id,
                Status = 'Not Started',
                OwnerId = otherUsers[0].Id
            );
            insert otherUserTask;
            
            Test.startTest();
            // Try to update the task owned by another user
            try {
                TaskHistoryController.updateTaskStatus(otherUserTask.Id, 'Complete', 'Attempting to complete other user task');
            } catch (Exception e) {
                // Expected exception if the current user can't update another user's task
            }
            Test.stopTest();
        }
    }
    
    @isTest
    static void testRegularGroupPermissions() {
        Test.startTest();
        
        try {
            // Attempt to create a regular group for testing
            Group regularGroup = new Group(
                Name = 'Test Regular Group',
                DeveloperName = 'Test_Regular_Group',
                Type = 'Regular'
            );
            insert regularGroup;
            
            // Test permission methods with regular group
            Boolean groupPermission1 = TaskHistoryController.hasPermissionToUpdateTask(regularGroup.Id);
            Boolean groupPermission2 = TaskHistoryController.checkTaskPermission(regularGroup.Id);
        } catch (Exception e) {
            // Some orgs may not allow creating groups in tests
            System.debug('Error creating regular group: ' + e.getMessage());
        }
        
        Test.stopTest();
    }
}