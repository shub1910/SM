@IsTest
public class AddEventAttendeesLwcControllerTest {
	@TestSetup
    static void setupTestData(){
        Campaign__c testCampaign = TestDataFactoryClass.createCampaign ('Test Campaign', 'Test',  Date.today(), Date.today().addDays(30));

       // Query Roles_Prefix__mdt records (assuming they exist in the org)
        List<Roles_Prefix__mdt> rolesPrefixes = [SELECT Id, MasterLabel, Prefix__c FROM Roles_Prefix__mdt LIMIT 2];
        System.assert(rolesPrefixes.size() > 0, 'Roles_Prefix__mdt records should exist in the org for testing');

        Events_Teams__c eventTeam1 = new Events_Teams__c(Campaign__c = testCampaign.Id, User__c = UserInfo.getUserId());
        insert eventTeam1;

        if (rolesPrefixes.size() > 0) {
            Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            User user1 = new User(
                FirstName = 'Test', LastName = 'User1', Email = 'testuser1@example.com', 
                Username = 'test@example'+ System.currentTimeMillis()+'.com', Alias = 'test1',  
                ProfileId = profile.Id, TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', 
                isActive = true
            );
            User user2 = new User(
                FirstName = 'Test', LastName = 'User2', Email = 'testuser2@example.com', 
                Username = 'test2@example'+ System.currentTimeMillis()+'.com', Alias = 'test2', 
                ProfileId = profile.Id, TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', 
                isActive = true
            );
            insert new List<User>{ user1, user2 };
        }
    }
    @IsTest
    static void testGetShareInventoryDetails(){
        Campaign__c testCampaign = [SELECT Id FROM Campaign__c LIMIT 1];

        List<Roles_Prefix__mdt> rolesPrefixes = [SELECT Id, MasterLabel, Prefix__c FROM Roles_Prefix__mdt LIMIT 2];
        
        Test.startTest();
        AddEventAttendeesLwcController.ShareInventoryDetails shareDetails = 
            AddEventAttendeesLwcController.getShareInventoryDetails(testCampaign.Id);
        Test.stopTest();

        System.assertNotEquals(null, shareDetails, 'ShareInventoryDetails should not be null');

        for (Roles_Prefix__mdt role : rolesPrefixes) {
         //   System.assert(shareDetails.mapRolesAndUsers.containsKey(role.Prefix__c), 'Map should contain key for ' + role.Prefix__c);
        }
    }
}