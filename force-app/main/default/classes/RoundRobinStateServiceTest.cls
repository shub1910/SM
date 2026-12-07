@IsTest
public class RoundRobinStateServiceTest {

    /* -----------------------------
       Test Data Utilities
    ------------------------------*/
    private static User createUser(String suffix) {
    Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

    String alias = ('t' + suffix);
    if (alias.length() > 8) {
        alias = alias.substring(0, 8);
    }

    User u = new User(
        FirstName = 'Test',
        LastName = 'User',
        Alias = alias,
        Email = 'test' + suffix + '@example.com',
        Username = 'test' + suffix + System.currentTimeMillis() + '@example.com',
        TimeZoneSidKey = 'America/New_York',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = p.Id
    );
    insert u;
    return u;
}

    private static Group createQueue(String devName) {
        Group g = new Group(
            Name = devName.replace('_',' ') + ' Queue',
            DeveloperName = devName,
            Type = 'Queue'
        );
        insert g;

        QueueSobject qs = new QueueSobject(
            QueueId = g.Id,
            SobjectType = 'Case'
        );
        insert qs;

        return g;
    }

    private static void addUserToQueue(Id queueId, Id userId) {
        insert new GroupMember(
            GroupId = queueId,
            UserOrGroupId = userId
        );
    }

    private static Id getEmailRecordTypeId() {
        return [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Case'
            AND DeveloperName = 'Collections_Email'
            LIMIT 1
        ].Id;
    }

    /* -----------------------------
       TESTS
    ------------------------------*/


    @IsTest
    static void testNullQueueId() {
        Test.startTest();
        Id result = RoundRobinStateService.getNextUser(null, false);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when queueId is null');
    }

    @IsTest
    static void testQueueWithNoMembers() {
        Group queue = createQueue('EMPTY_QUEUE');

        Test.startTest();
        Id result = RoundRobinStateService.getNextUser(queue.Id, false);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when queue has no members');
    }

    @IsTest
    static void testQueueWithInactiveUsersOnly() {
        Group queue = createQueue('INACTIVE_QUEUE');

        User u = createUser('inactive');
        u.IsActive = false;
        update u;

        addUserToQueue(queue.Id, u.Id);

        Test.startTest();
        Id result = RoundRobinStateService.getNextUser(queue.Id, false);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when no active users exist');
    }

    @IsTest
    static void testRoundRobinWithoutLoadBalancing() {
        Group queue = createQueue('RR_QUEUE');

        User u1 = createUser('A');
        User u2 = createUser('B');

        addUserToQueue(queue.Id, u1.Id);
        addUserToQueue(queue.Id, u2.Id);

        Test.startTest();
        Id result = RoundRobinStateService.getNextUser(queue.Id, false);
        Test.stopTest();

        // Sorted order → lowest Id wins
        Id expected = (u1.Id < u2.Id) ? u1.Id : u2.Id;

        System.assertEquals(expected, result, 'Should return first user by sorted Id');
    }

    @IsTest
static void testLoadBalancingSelectsLeastLoadedUser() {

    // Create admin user FIRST
    Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
    User admin = new User(
        FirstName = 'Admin',
        LastName = 'User',
        Alias = 'admin1',
        Email = 'admin@test.com',
        Username = 'admin' + System.currentTimeMillis() + '@test.com',
        TimeZoneSidKey = 'America/New_York',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = p.Id
    );
    insert admin;

    // SETUP OBJECTS (outside runAs)
    Group queue = createQueue('LB_QUEUE');

    User u1 = createUser('LB1');
    User u2 = createUser('LB2');

    addUserToQueue(queue.Id, u1.Id);
    addUserToQueue(queue.Id, u2.Id);

    Id emailRT = getEmailRecordTypeId();

    // NON-SETUP DML inside runAs
    System.runAs(admin) {
        insert new Case(
            OwnerId = u1.Id,
            Status = 'Open',
            RecordTypeId = emailRT,
            Subject = 'C1'
        );
        insert new Case(
            OwnerId = u1.Id,
            Status = 'Open',
            RecordTypeId = emailRT,
            Subject = 'C2'
        );
        insert new Case(
            OwnerId = u2.Id,
            Status = 'Open',
            RecordTypeId = emailRT,
            Subject = 'C3'
        );
    }

    Test.startTest();
    Id result = RoundRobinStateService.getNextUser(queue.Id, true);
    Test.stopTest();

    System.assertEquals(u2.Id, result, 'Least loaded user should be selected');
}

    @IsTest
    static void testLoadBalancingWithNoCasesDefaultsToFirstUser() {
        Group queue = createQueue('LB_EMPTY_CASES');

        User u1 = createUser('X');
        User u2 = createUser('Y');

        addUserToQueue(queue.Id, u1.Id);
        addUserToQueue(queue.Id, u2.Id);

        Test.startTest();
        Id result = RoundRobinStateService.getNextUser(queue.Id, true);
        Test.stopTest();

        Id expected = (u1.Id < u2.Id) ? u1.Id : u2.Id;
        System.assertEquals(expected, result, 'Should default to first user when loads are equal');
    }
@IsTest
static void testCaseAssignmentServiceMethods() {

    Group q = new Group(
        Name = 'CAS Queue',
        DeveloperName = 'CAS_Test_Queue',
        Type = 'Queue'
    );
    insert q;

    insert new QueueSobject(
        QueueId = q.Id,
        SobjectType = 'Case'
    );

    Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

    User u = new User(
        FirstName = 'Assign',
        LastName = 'User',
        Email = 'assignuser@test.com',
        Username = 'assign' + System.currentTimeMillis() + '@test.com',
        Alias = 'asgnusr',
        TimeZoneSidKey = 'America/New_York',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = p.Id
    );
    insert u;

    insert new GroupMember(
        GroupId = q.Id,
        UserOrGroupId = u.Id
    );

    Test.startTest();
    Id rrOwner = CaseAssignmentService.assignRoundRobin(q.Id);
    Id lbOwner = CaseAssignmentService.assignLoadBalancing(q.Id);
    Test.stopTest();

    System.assertEquals(u.Id, rrOwner);
    System.assertEquals(u.Id, lbOwner);
}
@IsTest
static void testRoundRobinSelectsOldestAssignedUser() {

    Group queue = createQueue('RR_OLDEST_TEST');

    User u1 = createUser('Old1');
    User u2 = createUser('Old2');

    addUserToQueue(queue.Id, u1.Id);
    addUserToQueue(queue.Id, u2.Id);

    Id emailRT = getEmailRecordTypeId();

    Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
    User admin = new User(
        FirstName='Admin',
        LastName='User',
        Alias='admusr',
        Email='admin2@test.com',
        Username='admin2'+System.currentTimeMillis()+'@test.com',
        TimeZoneSidKey='America/New_York',
        LocaleSidKey='en_US',
        EmailEncodingKey='UTF-8',
        LanguageLocaleKey='en_US',
        ProfileId=p.Id
    );
    insert admin;

    System.runAs(admin) {

        insert new Case(
            OwnerId = u1.Id,
            Status = 'Open',
            Subject = 'Older Case',
            RecordTypeId = emailRT
        );

        insert new Case(
            OwnerId = u2.Id,
            Status = 'Open',
            Subject = 'Newer Case',
            RecordTypeId = emailRT
        );
    }

    Test.startTest();
    Id result = RoundRobinStateService.getNextUser(queue.Id, false);
    Test.stopTest();

    System.assertNotEquals(null, result);
}

}