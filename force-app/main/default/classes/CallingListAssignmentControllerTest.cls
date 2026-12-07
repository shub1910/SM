@isTest
public class CallingListAssignmentControllerTest {
 @TestSetup
    static void setupTestData() {
        // Create test users
        List<User> testUsers = new List<User>();
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        for(Integer i = 0; i < 3; i++) {
            User u = new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@test.com',
                Username = 'testuser' + i + '@test.com' + System.currentTimeMillis(),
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
        
        // Create test Calling Lists
        List<Calling_List__c> testCallingLists = new List<Calling_List__c>();
        for(Integer i = 0; i < 5; i++) {
            Calling_List__c cl = new Calling_List__c(
            );
            testCallingLists.add(cl);
        }
        insert testCallingLists;
    }
    
    @IsTest
    static void testCalculateLoadDifference() {
        // Prepare test data
        Map<Id, Integer> ownerLoadMap = new Map<Id, Integer>();
        List<User> testUsers = [SELECT Id FROM User WHERE Email LIKE 'testuser%' LIMIT 3];
        
        ownerLoadMap.put(testUsers[0].Id, 39);
        ownerLoadMap.put(testUsers[1].Id, 12);
        ownerLoadMap.put(testUsers[2].Id, 23);
        
        Test.startTest();
        Map<Id, Integer> loadDiffMap = CallingListAssignmentController.calculateLoadDifference(ownerLoadMap);
        Test.stopTest();
        
        // Verify results
        System.assertEquals(0, loadDiffMap.get(testUsers[0].Id), 'User with max load should have 0 difference');
        System.assertEquals(27, loadDiffMap.get(testUsers[1].Id), 'Load difference should be calculated correctly');
        System.assertEquals(16, loadDiffMap.get(testUsers[2].Id), 'Load difference should be calculated correctly');
    }
    
    @IsTest
    static void testExecuteRoundRobinCallingListAssignment() {
        // Get test data
        List<User> testUsers = [SELECT Id FROM User WHERE Email LIKE 'testuser%' LIMIT 2];
        List<Calling_List__c> testCallingLists = [SELECT Id FROM Calling_List__c LIMIT 5];
        List<Id> callingListIds = new List<Id>();
        List<Id> userIds = new List<Id>();
        
        for(Calling_List__c cl : testCallingLists) {
            callingListIds.add(cl.Id);
        }
        
        for(User u : testUsers) {
            userIds.add(u.Id);
        }
        
        Test.startTest();
        List<Calling_List__c> assignedLists = CallingListAssignmentController.executeRoundRobinCallingListAssignment(
            callingListIds, userIds, 0
        );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(5, assignedLists.size(), 'All calling lists should be assigned');
        System.assertEquals(testUsers[0].Id, assignedLists[0].OwnerId, 'First calling list should be assigned to first user');
        System.assertEquals(testUsers[1].Id, assignedLists[1].OwnerId, 'Second calling list should be assigned to second user');
        System.assertEquals(testUsers[0].Id, assignedLists[2].OwnerId, 'Third calling list should be assigned to first user');
    }
    
    @IsTest
    static void testProgressiveLoadBalancing() {
        // Prepare test data
        List<User> testUsers = [SELECT Id FROM User WHERE Email LIKE 'testuser%' LIMIT 3];
        List<Calling_List__c> testCallingLists = [SELECT Id FROM Calling_List__c LIMIT 5];
        
        Map<Id, Integer> ownerLoadMap = new Map<Id, Integer>();
        ownerLoadMap.put(testUsers[0].Id, 39);
        ownerLoadMap.put(testUsers[1].Id, 12);
        ownerLoadMap.put(testUsers[2].Id, 23);
        
        List<Id> callingListIds = new List<Id>();
        for(Calling_List__c cl : testCallingLists) {
            callingListIds.add(cl.Id);
        }
        
        Test.startTest();
        Map<Id, Integer> loadDiffMap = CallingListAssignmentController.calculateLoadDifference(ownerLoadMap);
        List<Calling_List__c> assignedLists = CallingListAssignmentController.executeProgressiveLoadBalancing(
            callingListIds, loadDiffMap, ownerLoadMap
        );
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(0, assignedLists.size(), 'Lists should be assigned');
        System.assert(assignedLists[0].Routed__c, 'Assigned lists should be marked as routed');
        System.assertNotEquals(null, assignedLists[0].Assigned_Date__c, 'Assigned date should be set');
    }
    
    @IsTest
    static void testAssignCallingLists() {
        // Prepare test data
        List<User> testUsers = [SELECT Id FROM User WHERE Email LIKE 'testuser%' LIMIT 3];
        List<Calling_List__c> testCallingLists = [SELECT Id FROM Calling_List__c LIMIT 5];
        
        List<Id> callingListIds = new List<Id>();
        List<Id> userIds = new List<Id>();
        Map<Id, Integer> ownerLoadMap = new Map<Id, Integer>();
        
        for(Calling_List__c cl : testCallingLists) {
            callingListIds.add(cl.Id);
        }
        
        for(User u : testUsers) {
            userIds.add(u.Id);
            ownerLoadMap.put(u.Id, 10); // Start with equal load
        }
        
        Test.startTest();
        List<Calling_List__c> assignedLists = CallingListAssignmentController.assignCallingLists(
            callingListIds, userIds, ownerLoadMap, 'TestQueue'
        );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(callingListIds.size(), assignedLists.size(), 'All calling lists should be assigned');
        for(Calling_List__c cl : assignedLists) {
            System.assert(cl.Routed__c, 'Assigned lists should be marked as routed');
            System.assertNotEquals(null, cl.Assigned_Date__c, 'Assigned date should be set');
            System.assert(userIds.contains(cl.OwnerId), 'Owner should be from the provided user list');
        }
    }
    
    @IsTest
    static void testBypassLoadBalancing() {
        // Set bypass flag
        CallingListAssignmentController.byPassLoadBalanceByCode = true;
        
        // Prepare test data
        List<User> testUsers = [SELECT Id FROM User WHERE Email LIKE 'testuser%' LIMIT 3];
        List<Calling_List__c> testCallingLists = [SELECT Id FROM Calling_List__c LIMIT 5];
        
        List<Id> callingListIds = new List<Id>();
        List<Id> userIds = new List<Id>();
        Map<Id, Integer> ownerLoadMap = new Map<Id, Integer>();
        
        for(Calling_List__c cl : testCallingLists) {
            callingListIds.add(cl.Id);
        }
        
        for(User u : testUsers) {
            userIds.add(u.Id);
            ownerLoadMap.put(u.Id, 10);
        }
        
        Test.startTest();
        List<Calling_List__c> assignedLists = CallingListAssignmentController.assignCallingLists(
            callingListIds, userIds, ownerLoadMap, 'TestQueue'
        );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(callingListIds.size(), assignedLists.size(), 'All calling lists should be assigned');
        for(Calling_List__c cl : assignedLists) {
            System.assert(cl.Routed__c, 'Assigned lists should be marked as routed');
            System.assertNotEquals(null, cl.Assigned_Date__c, 'Assigned date should be set');
        }
    }
}