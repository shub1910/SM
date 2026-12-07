@isTest
public class SalesBookingTasksSLATest {
  @TestSetup
    static void setupTestData() {
        // Create test users
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Sales Executive' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser' + DateTime.now().getTime() + '@test.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tuser'
        );
        insert testUser;

        User managerUser = new User(
            FirstName = 'Manager',
            LastName = 'User',
            Email = 'manager@test.com',
            Username = 'manager' + DateTime.now().getTime() + '@test.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'muser'
        );
        insert managerUser;

        // Update test user's manager
        testUser.ManagerId = managerUser.Id;
        update testUser;

        // Create a test queue
        // Group testQueue = [SELECT Id FROM Group Where Type = 'Queue' LIMIT 1];
        // Create a test Queue (Group)
        Group testQueue = new Group(
            Name = 'SB Audit Queue1',
            DeveloperName = 'Audit_Queue1',
            Type = 'Queue'
        );
        insert testQueue;

        QueueSObject queueSObj = new QueueSObject(
            QueueId = testQueue.Id,
            SObjectType = 'Sales_Booking__c' // API name of your custom object
        );
        insert queueSObj;
        QueueSObject queueSObj1 = new QueueSObject(
            QueueId = testQueue.Id,
            SObjectType = 'Task' // API name of your custom object
        );
        insert queueSObj1;

        // Create queue members
        GroupMember member = new GroupMember(
            GroupId = testQueue.Id,
            UserOrGroupId = testUser.Id
        );
        insert member;
        System.runAs(testUser){
                Sales_Booking__c salesBooking = new Sales_Booking__c(
                Mode_of_Payment__c = 'Cash',
                Sales_Executive_1__c = testUser.Id
            );
            insert salesBooking;

        }
        
   }

    public static Task createTask(Boolean insertRecord, Id AssignedToUserOrQueue,String Subject, Id whatid, Boolean queueSla, Boolean tier1, Boolean tier2, Boolean tier3) {
        Task testTask = new Task(
            Subject = Subject,
            OwnerId = AssignedToUserOrQueue,
            Status = 'Open',
            WhatId = whatid,
            Task_Type__c = Samana_Constants.TASK_SALES_BOOKING,
            Queue_SLA__c = queueSla,
            Tier_1__c = tier1,
            Tier_2__c = tier2,
            Tier_3__c = tier3,
            RecordTypeId = [SELECT Id, DeveloperName FRom RecordType WHERE DeveloperName ='Sales_Booking' LIMIT 1].Id
        );
        
        if (insertRecord) {
            insert testTask;
        }
        
        return testTask;
    }

   @isTest
    static void testQueueSlaTasks() {
        Group grp=[select Id, DeveloperName from Group where DeveloperName='Audit_Queue1' limit 1];
        Sales_Booking__c sb=[select id from Sales_Booking__c limit 1];
        User usr=[select id from User where email='testuser@test.com' limit 1];
        System.runAs(usr){
            List<Task> updatetaskList=new List<Task>();

            updatetaskList.add(createTask(false, usr.Id, Samana_Constants.TOKEN_POP,sb.Id,true, false, false, false));
            updatetaskList.add(createTask(false, usr.Id, Samana_Constants.TOKEN_POP,sb.Id,false, true, false, false));
            updatetaskList.add(createTask(false, grp.Id, 'Audit Verification For Generated SPA',sb.Id,true, false, false, false));
            insert updatetaskList;
        }

        List<Task> lst=[SELECT Id, Subject,OwnerId,Task_Type__c, WhatId,Queue_SLA__c, Tier_1__c, Tier_2__c, Tier_3__c, SLA_Deadline__c, Escalation1_Due_Date__c, Escalation2_Due_Date__c, Escalation3_Due_Date__c,Queue_Escalation_Due_Date__c, RecordTypeId, RecordType.DeveloperName
                FROM Task
                WHERE Status = 'Open'  AND Task_Type__c=:Samana_Constants.TASK_SALES_BOOKING 
                AND (
                    (Queue_SLA__c = true AND Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = false ) 
                    OR 
                    (Tier_1__c = true AND Tier_2__c = false AND Tier_3__c = false ) 
                    OR 
                    (Tier_1__c = false AND Tier_2__c = true AND Tier_3__c = false ) 
                    OR 
                    (Tier_1__c = false AND Tier_2__c = false AND Tier_3__c = true )
                )];
                for(Task tsk: lst){
                    system.debug('tsk: '+tsk);
                }
                system.debug('lst: '+lst.size());
        Test.startTest();
        SalesBookingTasksSLA batch = new SalesBookingTasksSLA();
        Database.executeBatch(batch);
        Test.stopTest();
    }
    @isTest
    static void testTier2Tasks() {
        Group grp=[select Id, DeveloperName from Group where DeveloperName='Audit_Queue1' limit 1];
        Sales_Booking__c sb=[select id from Sales_Booking__c limit 1];
        User usr=[select id from User where email='testuser@test.com' limit 1];
        System.runAs(usr){
            List<Task> updatetaskList=new List<Task>();

            updatetaskList.add(createTask(false, usr.Id, Samana_Constants.TOKEN_POP,sb.Id,false, false, true, false));
            insert updatetaskList;
            updatetaskList[0].Queue_SLA__c=false;
            updatetaskList[0].Tier_1__c=false;
            updatetaskList[0].Tier_2__c=true;
            updatetaskList[0].Tier_3__c=false;
            update updatetaskList[0];

            system.debug('updatetaskList: '+updatetaskList);
        }
        Test.startTest();
        SalesBookingTasksSLA batch = new SalesBookingTasksSLA();
        Database.executeBatch(batch);
        Test.stopTest();
    }
    @isTest
    static void testTier3Tasks() {
        Group grp=[select Id, DeveloperName from Group where DeveloperName='Audit_Queue1' limit 1];
        Sales_Booking__c sb=[select id from Sales_Booking__c limit 1];
        User usr=[select id from User where email='testuser@test.com' limit 1];
        System.runAs(usr){
            List<Task> updatetaskList=new List<Task>();

            updatetaskList.add(createTask(false, usr.Id, Samana_Constants.TOKEN_POP,sb.Id,false, false, true, false));
            insert updatetaskList;
            updatetaskList[0].Queue_SLA__c=false;
            updatetaskList[0].Tier_1__c=false;
            updatetaskList[0].Tier_2__c=false;
            updatetaskList[0].Tier_3__c=true;
            update updatetaskList[0];

            system.debug('updatetaskList: '+updatetaskList);
        }
        Test.startTest();
        SalesBookingTasksSLA batch = new SalesBookingTasksSLA();
        Database.executeBatch(batch);
        Test.stopTest();
    }
   

}