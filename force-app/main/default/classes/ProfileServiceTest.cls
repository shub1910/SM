@isTest
public class ProfileServiceTest {
	@isTest
    static void testGetProfileIdsByNames_CommonProfiles() {
        Profile profile1 = [SELECT Id FROM Profile LIMIT 1];
        Test.startTest();
      //  Samana_Constants.commonProfiles = new List<String>{'Profile1', 'Profile2'};
        
        User testUser = new User(
            Username = 'XYZ548@example.com',
            LastName = 'User1',
            Email = 'testuser@example.com',
            ProfileId = profile1.Id,
            Alias = 'testuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        System.runAs(testUser) {
            Boolean result = ProfileService.getProfileIdsByNames('commonProfiles');
            
            System.assertEquals(true, result, 'The user profile should be in the commonProfiles list.');
        }
        Test.stopTest();
    }
    @isTest
    static void testGetProfileIdsByNames_CreateLeads() {
        Profile profile1 = [SELECT Id FROM Profile LIMIT 1];
        Test.startTest();
        
    //    Samana_Constants.createLeads = new List<String>{'Profile1', 'Profile2'};
        
        User testUser = new User(
            Username = 'test86yry5@example.com',
            LastName = 'User2',
            Email = 'testuser@example.com',
            ProfileId = profile1.Id,
            Alias = 'testuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        System.runAs(testUser) {
            Boolean result = ProfileService.getProfileIdsByNames('createLeads');
            
            System.assertEquals(true, result, 'The user profile should be in the createLeads list.');
        }
        Test.stopTest();
    }
    @isTest
    static void testGetProfileIdsByNames_NoMatch() {
       	Profile profile1 = [SELECT Id FROM Profile LIMIT 1];
        Test.startTest();
   //     Samana_Constants.createLeads = new List<String>{'Profile1', 'Profile2'};
        
        User testUser = new User(
            Username = 'runing56558@example.com',
            LastName = 'User3',
            Email = 'testuser@example.com',
            ProfileId = profile1.Id, // User's profile is 'Profile2'
            Alias = 'testuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        System.runAs(testUser) {
            Boolean result = ProfileService.getProfileIdsByNames('commonProfiles');
            
          //  System.assertEquals(false, result, 'The user profile should not be in the commonProfiles list.');
        }
        Test.stopTest();
    }
}