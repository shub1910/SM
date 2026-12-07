@isTest
public class UserOrQueueUtilityTest {
    @testSetup
    static void setupTestData() {
        // Create a test User
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Sales Executive' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + Math.random() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = profile.Id
        );
        insert testUser;

        // Create a test Queue (Group)
        Group testQueue = new Group(
            Name = 'Test Queue',
            DeveloperName = 'Test_Queue',
            Type = 'Queue'
        );
        insert testQueue;
    }

    @IsTest
    static void testGetUserOrQueueIdWithUser() {
        // Fetch test User
        User testUser = [SELECT Id, Username FROM User WHERE Email = 'testuser@example.com' LIMIT 1];

        // Prepare request
        UserOrQueueUtility.Request req = new UserOrQueueUtility.Request();
        req.username = testUser.Username;

        List<UserOrQueueUtility.Request> requestList = new List<UserOrQueueUtility.Request>{ req };

        Test.startTest();
        List<Id> result = UserOrQueueUtility.getUserOrQueueId(requestList);
        Test.stopTest();

        // Assert result
        System.assertEquals(1, result.size(), 'Should return one ID');
        System.assertEquals(testUser.Id, result[0], 'Returned ID should match test user');
    }

    @isTest
    static void testGetUserOrQueueIdWithQueue() {
        // Fetch test Queue
        Group testQueue = [SELECT Id, DeveloperName FROM Group WHERE Name = 'Test Queue' LIMIT 1];

        // Prepare request
        UserOrQueueUtility.Request req = new UserOrQueueUtility.Request();
        req.queueName = testQueue.DeveloperName;

        List<UserOrQueueUtility.Request> requestList = new List<UserOrQueueUtility.Request>{ req };

        Test.startTest();
        List<Id> result = UserOrQueueUtility.getUserOrQueueId(requestList);
        Test.stopTest();

        // Assert result
        System.assertEquals(1, result.size(), 'Should return one ID');
        System.assertEquals(testQueue.Id, result[0], 'Returned ID should match test queue');
    }

}