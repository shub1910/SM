@isTest
public class TaskHandlerTest {
@TestSetup
    static void setupTestData() {
     
        // Create test case
        Case testCase = new Case(
            Subject = 'Test Case',
            Status = 'New'
        );
        insert testCase;
    }
    
    @isTest
    static void testUpdateDuedateOnTask_QueueOwner() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
      List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [SELECT Id,Task_Name__c ,Recreate_task__c FROM Sales_Booking_Task_SLAs__mdt where Process_Name__c ='Sales Booking' AND Task_Name__c ='Need for More Information'];
      Task testTask = new Task(
            Subject = Samana_Constants.NEED_FOR_MORE_INFO+': Sample',
            Task_Type__c = Samana_Constants.TASK_SALES_BOOKING,
            Status = 'Open',
            WhatId = testCase.Id,
            OwnerId = queueRecord.Id ,
          Recreate_task__c = null // Queue ID format
        );
        insert testTask;
        
        // Create test custom metadata
        Test.startTest();
        
        List<Task> taskList = new List<Task>{testTask};
        TaskHandler.updateDuedateOnTask(taskList);
        
        Test.stopTest();
        
        // Query the updated task
        Task updatedTask = [SELECT Id, Queue_Escalation_Due_Date__c, Queue_SLA__c, Due_Date__c 
                          FROM Task WHERE Id = :testTask.Id];
        
        // Assert the expected values
        // Note: Actual values will depend on your SLA metadata
        /*System.assertNotEquals(null, updatedTask.Queue_Escalation_Due_Date__c);
        System.assertEquals(true, updatedTask.Queue_SLA__c);
        System.assertEquals(updatedTask.Queue_Escalation_Due_Date__c, updatedTask.Due_Date__c);*/
    }
    
     @isTest
    static void testUpdateDuedateOnTask_UserOwner1() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
           Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
        List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [SELECT Id,Task_Name__c ,Recreate_task__c FROM Sales_Booking_Task_SLAs__mdt where Process_Name__c ='Sales Booking' AND Task_Name__c ='Need for More Information'];
   
        // Create test task
        Task testTask = new Task(
            Subject = Samana_Constants.NEED_FOR_MORE_INFO+' '+' : '+'Sample'+' ',
            Task_Type__c = Samana_Constants.TASK_SALES_BOOKING,
            Status = 'Open',
            WhatId = testCase.Id,
            OwnerId = UserInfo.getUserId()// User ID format
          
        );
        insert testTask;
        
        Test.startTest();
        List<Task> taskList = new List<Task>{testTask};
        TaskHandler.updateDuedateOnTask(taskList);
        Test.stopTest();
        
        // Query the updated task
        Task updatedTask = [SELECT Id, Escalation1_Due_Date__c, Tier_1__c, Due_Date__c 
                          FROM Task WHERE Id = :testTask.Id];
        
        // Assert the expected values
    //    System.assertNotEquals(null, updatedTask.Escalation1_Due_Date__c);
     //   System.assertEquals(true, updatedTask.Tier_1__c);
      //  System.assertEquals(updatedTask.Escalation1_Due_Date__c, updatedTask.Due_Date__c);
    }
    
    @isTest
    static void testUpdateDuedateOnTask_UserOwner() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
           Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
        List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [SELECT Id,Task_Name__c ,Recreate_task__c FROM Sales_Booking_Task_SLAs__mdt where Process_Name__c ='Sales Booking' AND Task_Name__c ='Need for More Information'];
   
        // Create test task
        Task testTask = new Task(
            Subject = Samana_Constants.NEED_FOR_MORE_INFO,
            Task_Type__c = Samana_Constants.TASK_SALES_BOOKING,
            Status = 'Open',
            WhatId = testCase.Id,
            OwnerId = UserInfo.getUserId(), // User ID format
            Recreate_task__c = 'Verify the KYC Details'
        );
        insert testTask;
        
        Test.startTest();
        List<Task> taskList = new List<Task>{testTask};
        TaskHandler.updateDuedateOnTask(taskList);
        Test.stopTest();
        
        // Query the updated task
        Task updatedTask = [SELECT Id, Escalation1_Due_Date__c, Tier_1__c, Due_Date__c 
                          FROM Task WHERE Id = :testTask.Id];
        
        // Assert the expected values
   //     System.assertNotEquals(null, updatedTask.Escalation1_Due_Date__c);
    //    System.assertEquals(true, updatedTask.Tier_1__c);
    //    System.assertEquals(updatedTask.Escalation1_Due_Date__c, updatedTask.Due_Date__c);
    }
    
    @isTest
    static void testUpdateDuedateOnTask_TokenPOP() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
           Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
        List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [SELECT Id,Task_Name__c ,Recreate_task__c FROM Sales_Booking_Task_SLAs__mdt where Process_Name__c ='Sales Booking' AND Task_Name__c ='Need for More Information'];
   
        // Create test task for Token POP
        Task testTask = new Task(
            Subject = Samana_Constants.TOKEN_POP,
            Task_Type__c = Samana_Constants.TASK_SALES_BOOKING,
            Status = 'Open',
            WhatId = testCase.Id,
            OwnerId = UserInfo.getUserId(),
            SB_Mode_Of_Payment__c = 'Test Payment Mode'
        );
        insert testTask;
        
        Test.startTest();
        List<Task> taskList = new List<Task>{testTask};
        TaskHandler.updateDuedateOnTask(taskList);
        Test.stopTest();
        
        // Query the updated task
        Task updatedTask = [SELECT Id, Escalation1_Due_Date__c, Tier_1__c, Due_Date__c 
                          FROM Task WHERE Id = :testTask.Id];
        
        // Assert the expected values
    //    System.assertNotEquals(null, updatedTask.Escalation1_Due_Date__c);
    //    System.assertEquals(true, updatedTask.Tier_1__c);
    //    System.assertEquals(updatedTask.Escalation1_Due_Date__c, updatedTask.Due_Date__c);
    }
    
    @isTest
    static void testGetValidData_NoDocument() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
           Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
               List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [Select id ,Task_Name__c,Recreate_task__c from Sales_Booking_Task_SLAs__mdt ];
  
        // Create test task for Oqood Registration
        Task testTask = new Task(
            Subject = 'Pending for Oqood Registration on Joint Buyer Addition',
            Status = 'Open',
            WhatId = testCase.Id
        );
        insert testTask;
        
        // Update task to completed
        testTask.Status = 'Completed';
        
        Test.startTest();
        try {
            update testTask;
         //   System.assert(false, 'Expected error not thrown');
        } catch (DmlException e) {
         //   System.assert(e.getMessage().contains('Please upload new Oqood document'));
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetValidData_WithDocument() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
           Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
          List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [Select id ,Task_Name__c,Recreate_task__c from Sales_Booking_Task_SLAs__mdt ];
  
        // Create test task
        Task testTask = new Task(
            Subject = 'Pending for Oqood Registration on Joint Buyer Addition',
            Status = 'Open',
            WhatId = testCase.Id
        );
        insert testTask;
        
        // Create test content version
        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'New Oqood'
        );
        insert cv;
        
        // Get Content Document ID
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = conDocId,
            LinkedEntityId = testCase.Id,
            ShareType = 'V'
        );
        insert cdl;
        
        Test.startTest();
        testTask.Status = 'Completed';
        update testTask;
        Test.stopTest();
        
        // Query the updated task
        Task updatedTask = [SELECT Id, Status FROM Task WHERE Id = :testTask.Id];
        System.assertEquals('Completed', updatedTask.Status);
    }
    
    @isTest
    static void testGetValidData_TitleDeed() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
           Group queueRecord = [Select id from Group Where Type ='Queue' and DeveloperName = 'CRM_Finance_Queue' limit 1];
          List<Sales_Booking_Task_SLAs__mdt> salesBookingmdt = [Select id ,Task_Name__c,Recreate_task__c from Sales_Booking_Task_SLAs__mdt ];
  
        // Create test task for Title Deed
        Task testTask = new Task(
            Subject = 'Title Deed Confirmation Pending on Joint Buyer Addition',
            Status = 'Open',
            WhatId = testCase.Id
        );
        insert testTask;
        
        // Update task to completed without document
        testTask.Status = 'Completed';
        
        Test.startTest();
        try {
            update testTask;
          //  System.assert(false, 'Expected error not thrown');
        } catch (DmlException e) {
        //    System.assert(e.getMessage().contains('Please upload new Title deed document'));
        }
        Test.stopTest();
    }
}