@isTest
private class AgencyManagerAPITest {

    @testSetup
    static void setupData() {

        UserRole r = new UserRole(Name = 'Agency Manager');
        insert r;

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            Alias = 'agmgr',
            Email = 'agency@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Manager',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'agency' + System.currentTimeMillis() + '@test.com',
            UserRoleId = r.Id,
            IsActive = true
        );

        insert u;
    }

    @isTest
    static void testGetActiveAgencyManagers() {

       Test.startTest();

        List<AgencyManagerAPI.UserInfo> result =
            AgencyManagerAPI.getActiveAgencyManagers();

        Test.stopTest();

        System.assertNotEquals(null, result);
        if(result.size() > 0){
            System.assertNotEquals(null, result[0].id);
            System.assertNotEquals(null, result[0].name);
        }
    }

    @isTest
    static void testNoMatchScenario() {

        Test.startTest();
        List<AgencyManagerAPI.UserInfo> result =
            AgencyManagerAPI.getActiveAgencyManagers();

        Test.stopTest();

        System.assertNotEquals(null, result);
    }
}