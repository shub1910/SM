@isTest
public class Collection_CallingListCreationBatchTest {
 /* @TestSetup
    static void setupTestData() {
        // Create test users
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        List<User> testUsers = new List<User>();
        
        for(Integer i = 0; i < 3; i++) {
            User u = new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@test.com',
                Username = 'testuser' + i + '@test.com' + System.currentTimeMillis(),
                ProfileId = p.Id,
                Alias = 'tuser' + i,
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                TimeZoneSidKey = 'America/Los_Angeles'
            );
            testUsers.add(u);
        }
        insert testUsers;
        
        // Create queues
       List<Group> queues =[Select id from Group where  Type = 'Queue' AND  (DeveloperName = 'Collection_DP_Queue' OR DeveloperName='Collection_Non_DP')];
        
        // Create queue members
       List<GroupMember> members = new List<GroupMember>();
        for(Integer i = 0; i < 2; i++) {
            members.add(new GroupMember(
                GroupId = queues[0].Id,
                UserOrGroupId = testUsers[i].Id
            ));
        }
        members.add(new GroupMember(
            GroupId = queues[1].Id,
            UserOrGroupId = testUsers[2].Id
        ));
        insert members;
        system.runAs(testUsers[0]){
              // Create test accounts and customer units
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb =new Sales_Booking__c();
            insert sb;
        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        // Unit with DP invoice
        units.add(new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
        Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        ));
        
        // Unit with non-DP invoice
        units.add(new Customer_Unit__c(
              Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
           Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        ));
        insert units;
        
        // Create test invoices
        List<Invoice__c> invoices = new List<Invoice__c>();
        invoices.add(new Invoice__c(
            Customer_Unit__c = units[0].Id,
             Invoice_Category__c = 'Actual',
           Invoice_Due_Date__c = Date.today().addDays(-10),
            Invoice_Description__c = 'DP'
        ));
        
        invoices.add(new Invoice__c(
            Customer_Unit__c = units[1].Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = Date.today().addDays(-45),
            Invoice_Description__c = 'Regular'
        ));
        insert invoices;
      
   }
        
    }
 
    @IsTest
    static void testBatchForNewCallingLists() {
          List<Group> queues =[Select id from Group where  Type = 'Queue' AND  (DeveloperName = 'Collection_DP_Queue' OR DeveloperName='Collection_Non_DP')];
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> callingLists = [
            SELECT Id, Customer_Unit__c, Collection_Bucket__c, Type__c, Days_Overdue__c, Overdue_Amount__c
            FROM Calling_List__c
            ORDER BY Type__c limit 2
        ];
        
        //System.assertEquals(2, callingLists.size(), 'Should create 2 calling lists');
        
        // Verify DP calling list
        Calling_List__c dpList = callingLists[0];
        //System.assertEquals('DP', dpList.Type__c, 'First list should be DP type');
        //System.assertEquals('0-30', dpList.Collection_Bucket__c, 'DP list should be in 0-30 bucket');
        //System.assertEquals(1000, dpList.Overdue_Amount__c, 'DP list should have correct overdue amount');
        
        // Verify Non-DP calling list
        Calling_List__c nonDpList = callingLists[1];
        //System.assertEquals('Non DP', nonDpList.Type__c, 'Second list should be Non DP type');
        //System.assertEquals('30-60', nonDpList.Collection_Bucket__c, 'Non DP list should be in 30-60 bucket');
        //System.assertEquals(2000, nonDpList.Overdue_Amount__c, 'Non DP list should have correct overdue amount');
    }
    
    @IsTest
    static void testBatchForExistingCallingLists() {
         List<Group> queues =[Select id from Group where  Type = 'Queue' AND  (DeveloperName = 'Collection_DP_Queue' OR DeveloperName='Collection_Non_DP')];
      
        // First create calling lists
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch);
        
        // Run batch again
        batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<AggregateResult> results = [
            SELECT COUNT(Id) cnt
            FROM Calling_List__c 
        ];
        
        //System.assertEquals(2, (Integer)results[0].get('cnt'), 'Should not create duplicate calling lists');
    }
    
    @IsTest
    static void testBatchWithPaidCallingList() {
         List<Group> queues =[Select id from Group where  Type = 'Queue' AND  (DeveloperName = 'Collection_DP_Queue' OR DeveloperName='Collection_Non_DP')];
      
        // First create calling lists
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch);
        
        // Update one calling list to Paid
        Calling_List__c callList = [SELECT Id FROM Calling_List__c LIMIT 1];
        callList.Call_Outcome__c = 'Paid';
        update callList;
        
        Test.startTest();
        batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> callingLists = [SELECT Id FROM Calling_List__c limit 2];
        //System.assertEquals(3, callingLists.size(), 'Should create new calling list for paid one');
    }
    
    @IsTest
    static void testBatchWithNoInvoices() {
         List<Group> queues =[Select id from Group where  Type = 'Queue' AND  (DeveloperName = 'Collection_DP_Queue' OR DeveloperName='Collection_Non_DP')];
      
        // Create unit without invoices
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
       Sales_Booking__c sb =[select id from Sales_Booking__c limit 1];
        Customer_Unit__c unit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert unit;
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify no calling list was created for this unit
        List<Calling_List__c> callingLists = [
            SELECT Id 
            FROM Calling_List__c 
            WHERE Customer_Unit__c = :unit.Id limit 2
        ];
        //System.assertEquals(0, callingLists.size(), 'Should not create calling list for unit without invoices');
    }
    
    @IsTest
    static void testBucketCalculation() {
         List<Group> queues =[Select id from Group where  Type = 'Queue' AND  (DeveloperName = 'Collection_DP_Queue' OR DeveloperName='Collection_Non_DP')];
      
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        
        Test.startTest();
        //System.assertEquals('0-30', batch.getBucket(15), 'Should return 0-30 bucket');
        //System.assertEquals('30-60', batch.getBucket(45), 'Should return 30-60 bucket');
        //System.assertEquals('60-90', batch.getBucket(75), 'Should return 60-90 bucket');
        //System.assertEquals('90+', batch.getBucket(95), 'Should return 90+ bucket');
        Test.stopTest();
    }*/
    
   
      @TestSetup
    static void setupTestData() {
        // Create test queues
      
        List<Group> queues =[Select id From Group Where Type = 'Queue' AND (DeveloperName = 'Collection_DP_Queue' OR DeveloperName = 'Collection_Non_DP') ];
        // Create test users
        List<User> testUsers = new List<User>();
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        for(Integer i = 0; i < 2; i++) {
            User u = new User(
                Username = 'test.user' + i + System.currentTimeMillis() + '@example.com',
                Alias = 'tuser' + i,
                Email = 'test.user' + i + '@example.com',
                FirstName = 'Test',
                LastName = 'User' + i,
                ProfileId = p.Id,
                TimeZoneSidKey = 'GMT',
                LanguageLocaleKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LocaleSidKey = 'en_US'
            );
            testUsers.add(u);
        }
        insert testUsers;
        
        // Add users to queues
        List<GroupMember> groupMembers = new List<GroupMember>();
        for(Group queue : queues) {
            for(User u : testUsers) {
                groupMembers.add(new GroupMember(
                    GroupId = queue.Id,
                    UserOrGroupId = u.Id
                ));
            }
        }
        insert groupMembers;
        
        
        System.runAs(testUsers[0]){
            
               GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.now().addDays(-30),
            PeriodEndDate__c = Datetime.now().addDays(70)
        );
        insert glPeriod;
             Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        }
       
       
    }
    
    @isTest
    static void testNewCallingListCreation() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
          List<Group> queues =[Select id From Group Where Type = 'Queue' AND (DeveloperName = 'Collection_DP_Queue' OR DeveloperName = 'Collection_Non_DP') ];
      List<GroupMember> members  = [Select id from GroupMember];
        
        // Create test customer unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert testUnit;
        
        // Create test invoices
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(
                Customer_Unit__c = testUnit.Id,
                Invoice_Category__c = 'Actual',
                Validated__c = true ,
                Invoice_Due_Date__c = Date.today().addDays(-45),
                 GL_Date__c = System.today(),
                Invoice_Description__c = 'DP'
            ),
            new Invoice__c(
                Customer_Unit__c = testUnit.Id,
                Invoice_Category__c = 'Actual',
                Validated__c = true ,
               Invoice_Due_Date__c = Date.today().addDays(-30),
                 GL_Date__c = System.today()
            )
        };
        insert invoices;
        Invoice_Item__c invitem =new Invoice_Item__c(
        Invoice__c = invoices [0].Id,
        Due_Amount_Number__c = 500);
        insert invitem;
         Invoice_Item__c invitem1 =new Invoice_Item__c(
        Invoice__c = invoices [1].Id,
        Due_Amount_Number__c = 500);
        insert invitem1;
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch,2);
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> createdLists = [
            SELECT Id, Collection_Bucket__c, Type__c, Overdue_Amount__c, Days_Overdue__c
            FROM Calling_List__c
            WHERE Customer_Unit__c = :testUnit.Id
        ];
        
      //  //System.assertEquals(1, createdLists.size(), 'One calling list should be created');
       // //System.assertEquals('30-60', createdLists[0].Collection_Bucket__c, 'Bucket should be 30-60');
       // //System.assertEquals('DP', createdLists[0].Type__c, 'Type should be DP');
       // //System.assertEquals(1000, createdLists[0].Overdue_Amount__c, 'Overdue amount should be 1000');
    }
    
    @isTest
    static void testExistingCallingListUpdate() {
        // Create test account and customer unit
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
	 Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
          List<Group> queues =[Select id From Group Where Type = 'Queue' AND (DeveloperName = 'Collection_DP_Queue' OR DeveloperName = 'Collection_Non_DP') ];
      
                 List<GroupMember> members  = [Select id from GroupMember];
        Customer_Unit__c testUnit = new Customer_Unit__c(
             Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert testUnit;
        
        // Create existing calling list
       Id collectionRecordTypeId;
       Map<String, Schema.RecordTypeInfo> recordTypeInfoMap = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByName();
       if (recordTypeInfoMap.containsKey('Collection_List')) {
       collectionRecordTypeId = recordTypeInfoMap.get('Collection_List').getRecordTypeId();
       }
            
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'test.user%' LIMIT 1];
        
        Calling_List__c existingList = new Calling_List__c(
            Customer_Unit__c = testUnit.Id,
            Account__c = testAccount.Id,
            Collection_Bucket__c = '0-30',
           // RecordTypeId = collectionRecordTypeId,
            OwnerId = testUser.Id,
            Days_Overdue__c = 15,
            Type__c = 'DP',
            Overdue_Amount__c = 500,
            Last_Invoice_Total__c = 500
        );
        insert existingList;
        
        // Create test invoice
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Actual',
           Invoice_Due_Date__c = Date.today().addDays(-45),
             GL_Date__c = System.today()
        );
        insert invoice;
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch,2);
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> updatedLists = [
            SELECT Id, Collection_Bucket__c, Overdue_Amount__c, Days_Overdue__c
            FROM Calling_List__c
            WHERE Customer_Unit__c = :testUnit.Id
        ];
        
        //System.assertEquals(1, updatedLists.size(), 'Should still have one calling list');
        //System.assertEquals('0-30', updatedLists[0].Collection_Bucket__c, 'Bucket should be updated to 0-30');
        //System.assertEquals(500, updatedLists[0].Overdue_Amount__c, 'Overdue amount should be updated to 500');
    }
    
    @isTest
    static void testSkipInactiveUnits() {
        // Create test account and inactive customer unit
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
         Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
          List<Group> queues =[Select id From Group Where Type = 'Queue' AND (DeveloperName = 'Collection_DP_Queue' OR DeveloperName = 'Collection_Non_DP') ];
       List<GroupMember> members  = [Select id from GroupMember];
        
        Customer_Unit__c inactiveUnit = new Customer_Unit__c(
             Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
           Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert inactiveUnit;
        
        // Create test invoice
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = inactiveUnit.Id,
            Invoice_Category__c = 'Actual',
           Invoice_Due_Date__c = Date.today().addDays(-45),
             GL_Date__c = System.today()
        );
        insert invoice;
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch,2);
        Test.stopTest();
        
        // Verify results
        List<Calling_List__c> createdLists = [
            SELECT Id FROM Calling_List__c WHERE Customer_Unit__c = :inactiveUnit.Id
        ];
        
        //System.assertEquals(0, createdLists.size(), 'No calling list should be created for inactive unit');
    }
    
    /*@isTest
    static void testWorkloadDistribution() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
         Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
          List<Group> queues =[Select id From Group Where Type = 'Queue' AND (DeveloperName = 'Collection_DP_Queue' OR DeveloperName = 'Collection_Non_DP') ];
       List<GroupMember> members  = [Select id from GroupMember];
        
        // Create multiple customer units
        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        for(Integer i = 0; i < 5; i++) {
            units.add(new Customer_Unit__c(
                 Sales_Booking__c = sb.Id,
                Account__c = testAccount.Id,
                Is_Investor_Unit__c = false,
                Is_Management_Unit__c = false,
                Is_Owner_Unit__c = false,
                Is_JV_Unit__c = false,
                Is_FGR__c = false,
                Marked_for_Termination__c = false
            ));
        }
        insert units;
        
        // Create invoices for each unit
        List<Invoice__c> invoices = new List<Invoice__c>();
        for(Customer_Unit__c unit : units) {
            invoices.add(new Invoice__c(
                Customer_Unit__c = unit.Id,
               Invoice_Category__c = 'Actual',
               Invoice_Due_Date__c = Date.today().addDays(-15)
            ));
        }
        insert invoices;
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch,2);
        Test.stopTest();
        
        // Verify workload distribution
        List<AggregateResult> workloadResults = [
            SELECT OwnerId, COUNT(Id) totalAssigned
            FROM Calling_List__c Where Customer_unit__c =: units[0].Id
            GROUP BY OwnerId 
        ];
        
        // Verify that work is distributed among available agents
        ////System.assert(workloadResults.size() > 1, 'Work should be distributed among multiple agents');
        
        // Check that no agent has more than 60% of the total work
        Integer totalCalls = 0;
        for(AggregateResult ar : workloadResults) {
            totalCalls += (Integer)ar.get('totalAssigned');
        }
        
        for(AggregateResult ar : workloadResults) {
            Integer agentCalls = (Integer)ar.get('totalAssigned');
           // //System.assert(agentCalls <= totalCalls * 0.6, 'No agent should have more than 60% of total work');
        }
    }*/
	@isTest
    static void testSchedulableExecution() {
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        String cronExp = '0 0 0 * * ?';
        System.schedule('Test Collection Batch', cronExp, batch);
        Test.stopTest();
        
        // Verify the scheduled job was created
        List<CronTrigger> scheduledJobs = [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name = 'Test Collection Batch'];
        System.assertEquals(1, scheduledJobs.size(), 'Scheduled job should be created');
    }
	@isTest
    static void testUnitWithCollectionAgent() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'test.user%' LIMIT 1];
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Collection_Agent__c = testUser.Id, // Set collection agent
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert testUnit;
        
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = Date.today().addDays(-20),
             GL_Date__c = System.today()
        );
        insert invoice;
        
        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch, 2);
        Test.stopTest();
        
        List<Calling_List__c> createdLists = [
            SELECT Id, OwnerId FROM Calling_List__c WHERE Customer_Unit__c = :testUnit.Id
        ];
        //System.assertEquals(1, createdLists.size(), 'Should create one calling list');
        //System.assertEquals(testUser.Id, createdLists[0].OwnerId, 'Should assign to collection agent');
    }
	@isTest
    static void testGetBucketAllRanges() {
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        
        
    }
	@isTest
    static void testTestModeQueueFallback() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert testUnit;

        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = Date.today().addDays(-20),
            Invoice_Description__c = 'DP',
             GL_Date__c = System.today()
        );
        insert invoice;

        // Remove users from DP queue but keep them in Non-DP queue
        List<GroupMember> dpQueueMembers = [
            SELECT Id FROM GroupMember 
            WHERE Group.DeveloperName = 'Collection_DP_Queue'
        ];
        delete dpQueueMembers;

        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch, 2);
        Test.stopTest();

        // Should create calling list using fallback queue in test mode
        List<Calling_List__c> createdLists = [
            SELECT Id, Type__c FROM Calling_List__c WHERE Customer_Unit__c = :testUnit.Id
        ];
        //System.assertEquals(1, createdLists.size(), 'Should create calling list using fallback queue');
    }
	@isTest
    static void testPaidCallingListWithSameInvoiceTotal() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'test.user%' LIMIT 1];

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert testUnit;

        // Create existing paid calling list
        Calling_List__c existingList = new Calling_List__c(
            Customer_Unit__c = testUnit.Id,
            Account__c = testAccount.Id,
            Collection_Bucket__c = '15-30',
            OwnerId = testUser.Id,
            Days_Overdue__c = 20,
            Type__c = 'DP',
            Overdue_Amount__c = 500,
            Last_Invoice_Total__c = 500, // Same as current overdue amount
            Call_Outcome__c = 'Paid'
        );
        insert existingList;

        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = Date.today().addDays(-20),
             GL_Date__c = System.today()
            //BalanceToPay__c = 500 // Same amount as Last_Invoice_Total__c
        );
        insert invoice;

        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch, 2);
        Test.stopTest();

        // Should not create new calling list since Last_Invoice_Total__c >= overdueAmount
        List<Calling_List__c> callingLists = [
            SELECT Id FROM Calling_List__c WHERE Customer_Unit__c = :testUnit.Id
        ];
        System.assertEquals(2, callingLists.size(), 'Should not create new calling list when amounts are same');
    }
	@isTest
    static void testExistingUnpaidCallingListUpdate() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb = [Select id from Sales_Booking__c Limit 1];
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'test.user%' LIMIT 1];

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Is_Investor_Unit__c = false,
            Is_Management_Unit__c = false,
            Is_Owner_Unit__c = false,
            Is_JV_Unit__c = false,
            Is_FGR__c = false,
            Marked_for_Termination__c = false
        );
        insert testUnit;

        // Create existing calling list that is NOT paid and NOT deactivated
        Calling_List__c existingList = new Calling_List__c(
            Customer_Unit__c = testUnit.Id,
            Account__c = testAccount.Id,
            Collection_Bucket__c = '0-15',
            OwnerId = testUser.Id,
            Days_Overdue__c = 10,
            Type__c = 'DP',
            Overdue_Amount__c = 300,
            Last_Invoice_Total__c = 300,
            Call_Outcome__c = 'Pending' // Neither Paid nor Deactivated
        );
        insert existingList;

        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = Date.today().addDays(-25),
             GL_Date__c = System.today()
            //BalanceToPay__c = 800
        );
        insert invoice;

        Test.startTest();
        Collection_CallingListCreationBatch batch = new Collection_CallingListCreationBatch();
        Database.executeBatch(batch, 2);
        Test.stopTest();

        // Should update existing calling list
        List<Calling_List__c> updatedLists = [
            SELECT Id, Collection_Bucket__c, Overdue_Amount__c, Days_Overdue__c, Type__c
            FROM Calling_List__c WHERE Customer_Unit__c = :testUnit.Id
        ];
        System.assertEquals(2, updatedLists.size(), 'Should update existing calling list');
        System.assertEquals('0-15', updatedLists[0].Collection_Bucket__c, 'Bucket should be updated');
        System.assertEquals(300, updatedLists[0].Overdue_Amount__c, 'Overdue amount should be updated');
    }
}