@isTest
public class ShowRosterControllerTest {
	@isTest
    public static void testShowRosterController(){
        ShowRosterController.getPicklistFieldsValueset();
        ShowRosterController.Filter filterObj = new ShowRosterController.Filter();
        filterObj.User = '';
        filterObj.Manager = '';
        filterObj.Start_Date =  Date.valueOf('2024-01-26');
        filterObj.End_Date = null;
        ShowRosterController.getRosters(filterObj);
        filterObj.Start_Date = null;
        filterObj.End_Date = Date.valueOf('2024-01-26');
        ShowRosterController.getRosters(filterObj);
        filterObj.Start_Date =  Date.valueOf('2024-01-26');
        filterObj.End_Date =  Date.valueOf('2024-01-26');
        ShowRosterController.getRosters(filterObj);
        ShowRosterController.updateRostersStatus(new List<Roster__c>());
        
        Profile p = [Select Id from Profile][0];
        User testUser = new User(
            ProfileId = p.Id,
            Username = 'testuser+leadTrigger@example.com',
            Email = 'testuser+leadTrigger@example.com',
            Alias = 'tuser',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Test',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            FirstName = 'Test'
        );
        insert testUser;
        ShowRosterController.createRostersForSpecificUser(testUser.Id);
    }
}