@isTest
public class CheckUserInGroupTest {
   @TestSetup
    static void setupTestData() {
        // Create test users
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        User testUser1 = new User(
            FirstName = 'Test',
            LastName = 'User1',
            Email = 'testuser1@test.com',
            Username = 'testuser1@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            Alias = 'tuser1',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser1;
        
        User testUser2 = new User(
            FirstName = 'Test',
            LastName = 'User2',
            Email = 'testuser2@test.com',
            Username = 'testuser2@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            Alias = 'tuser2',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser2;
        
        // Create test groups
        Group testGroup1 = new Group(
            Name = 'Test Group 1',
            Type = 'Regular'
        );
        insert testGroup1;
        
        Group testGroup2 = new Group(
            Name = 'Test Group 2',
            Type = 'Regular'
        );
        insert testGroup2;
        
        // Add user1 to group1
        GroupMember gm = new GroupMember(
            GroupId = testGroup1.Id,
            UserOrGroupId = testUser1.Id
        );
        insert gm;
    }
    
    @IsTest
    static void testUserInGroup() {
        User testUser1 = [SELECT Id FROM User WHERE Email = 'testuser1@test.com' LIMIT 1];
        Group testGroup1 = [SELECT Id FROM Group WHERE Name = 'Test Group 1' LIMIT 1];
        
        Test.startTest();
        
        CheckUserInGroup.Inputs input = new CheckUserInGroup.Inputs();
        input.userId = testUser1.Id;
        input.groupId = testGroup1.Id;
        
        List<Boolean> results = CheckUserInGroup.checkUserInGroup(new List<CheckUserInGroup.Inputs>{input});
        
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(true, results[0], 'User should be found in the group');
    }
    
    @IsTest
    static void testUserNotInGroup() {
        User testUser2 = [SELECT Id FROM User WHERE Email = 'testuser2@test.com' LIMIT 1];
        Group testGroup1 = [SELECT Id FROM Group WHERE Name = 'Test Group 1' LIMIT 1];
        
        Test.startTest();
        
        CheckUserInGroup.Inputs input = new CheckUserInGroup.Inputs();
        input.userId = testUser2.Id;
        input.groupId = testGroup1.Id;
        
        List<Boolean> results = CheckUserInGroup.checkUserInGroup(new List<CheckUserInGroup.Inputs>{input});
        
        Test.stopTest();
        
        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(false, results[0], 'User should not be found in the group');
    }
    
    @IsTest
    static void testMultipleInputs() {
        User testUser1 = [SELECT Id FROM User WHERE Email = 'testuser1@test.com' LIMIT 1];
        User testUser2 = [SELECT Id FROM User WHERE Email = 'testuser2@test.com' LIMIT 1];
        Group testGroup1 = [SELECT Id FROM Group WHERE Name = 'Test Group 1' LIMIT 1];
        Group testGroup2 = [SELECT Id FROM Group WHERE Name = 'Test Group 2' LIMIT 1];
        
        Test.startTest();
        
        CheckUserInGroup.Inputs input1 = new CheckUserInGroup.Inputs();
        input1.userId = testUser1.Id;
        input1.groupId = testGroup1.Id;
        
        CheckUserInGroup.Inputs input2 = new CheckUserInGroup.Inputs();
        input2.userId = testUser2.Id;
        input2.groupId = testGroup2.Id;
        
        List<Boolean> results = CheckUserInGroup.checkUserInGroup(new List<CheckUserInGroup.Inputs>{input1, input2});
        
        Test.stopTest();
        
        System.assertEquals(2, results.size(), 'Should return two results');
        System.assertEquals(true, results[0], 'First user should be found in their group');
        System.assertEquals(false, results[1], 'Second user should not be found in their group');
    }
    
    @IsTest
    static void testEmptyInputList() {
        Test.startTest();
        
        List<Boolean> results = CheckUserInGroup.checkUserInGroup(new List<CheckUserInGroup.Inputs>());
        
        Test.stopTest();
        
        System.assertEquals(0, results.size(), 'Should return empty list for empty input');
    }
}