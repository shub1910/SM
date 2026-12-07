@isTest
public class GroupMemberServiceTest {
	@isTest
    static void testGetGroupMemberEmails() {
        User testUser1 = new User(
            Username = 'UserTest0004@test.com',
            LastName = 'TestUser1',
            Email = 'testuser1@test.com',
            Alias = 'test1',
            ProfileId = UserInfo.getProfileId(),
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            UserRoleId = null
        );
        insert testUser1;

        User testUser2 = new User(
            Username = 'UserTest879@test.com',
            LastName = 'TestUser2',
            Email = 'testuser2@test.com',
            Alias = 'test2',
            ProfileId = UserInfo.getProfileId(),
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            UserRoleId = null
        );
        insert testUser2;

        Group testGroup = new Group(Name = 'Test Group');
        insert testGroup;

        GroupMember groupMember1 = new GroupMember(GroupId = testGroup.Id, UserOrGroupId = testUser1.Id);
        GroupMember groupMember2 = new GroupMember(GroupId = testGroup.Id, UserOrGroupId = testUser2.Id);
        insert new List<GroupMember>{groupMember1, groupMember2};

        Test.startTest();
        
        List<Id> groupIds = new List<Id>{testGroup.Id};
        
        List<List<String>> result = GroupMemberService.getGroupMemberEmails(groupIds);
        
        Test.stopTest();

        List<String> emails = result[0];
        
        System.assertEquals(2, emails.size(), 'There should be two email addresses returned.');
        System.assert(emails.contains('testuser1@test.com'), 'The first email should be testuser1@test.com');
        System.assert(emails.contains('testuser2@test.com'), 'The second email should be testuser2@test.com');
    }
}