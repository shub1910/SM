@istest
public class CustomLookupLwcControllerTest {
    @testSetup
    public static void setupData(){
        List<User> userRecordToInsert = new List<User>();
        List<UserRole> userRoleListToInsert = new List<UserRole>();
        Profile p = [SELECT Id FROM Profile WHERE Name='System Administrator']; 
        UserRole userRoleRec1 =new UserRole(Name= 'Head of Sales');
        userRoleListToInsert.add(userRoleRec1);
        UserRole userRoleRec2 =new UserRole(Name= 'Sales Director'); 
		userRoleListToInsert.add(userRoleRec2); 
        UserRole userRoleRec3 =new UserRole(Name= 'Sales Executive 1'); 
		userRoleListToInsert.add(userRoleRec3); 
		insert userRoleListToInsert; 
        //User u0 = new User(Id=UserInfo.getUserId());
        User u1 = new User(Alias = 'standt', Email='standarduser1@testorg.com', FirstName = 'testName', UserRoleId= userRoleRec1.Id, 
            ManagerId= UserInfo.getUserId(),
            EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='standarduserDARGlobalTESTCLASS1111@testorg.com');
        userRecordToInsert.add(u1);
        User u2 = new User(Alias = 'standt', Email='standarduser2@testorg.com', FirstName = 'testName', UserRoleId= userRoleRec2.Id,
            ManagerId= UserInfo.getUserId(),
            EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='standarduserDARGlobalTESTCLASS2222@testorg.com');
        userRecordToInsert.add(u2);
        User u3 = new User(Alias = 'standt', Email='standarduser3@testorg.com', FirstName = 'testName', UserRoleId= userRoleRec3.Id,
            ManagerId= UserInfo.getUserId(),
            EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='standarduserDARGlobalTESTCLASS3333@testorg.com');
        userRecordToInsert.add(u3);
        insert userRecordToInsert;
    }

    @isTest
    public static void testHandler01(){
		List<User> userList = [SELECT Id, Name FROM User LIMIT 3];
        Lead ld = TestDataFactoryClass.getLead();
        CustomLookupLwcController.fetchDefaultRecord('recordId', 'Account');
        list<sObject> sobj1 = CustomLookupLwcController.fetchLookupData(userList[0].Name, 'User', True, True, False, 'Head of Sales', 'projectId', False, 'leadId', '', false);
        System.assertNotEquals(null, sobj1);
        list<sObject> sobj2 = CustomLookupLwcController.fetchLookupData(userList[0].Name, 'User', False, True, False, 'Sales Director', 'projectId', False, 'leadId', '', false);
        System.assertNotEquals(null, sobj2);
        list<sObject> sobj3 = CustomLookupLwcController.fetchLookupData(userList[0].Name, 'User', False, True, False, 'Sales Director', 'projectId', true, 'leadId', '', false);
        System.assertNotEquals(null, sobj3);
        list<sObject> sobj4 = CustomLookupLwcController.fetchLookupData(userList[0].Name, 'User', False, True, true, 'Sales Director', 'projectId', true, 'leadId', '', false);
        System.assertNotEquals(null, sobj4);
        list<sObject> sobj5 = CustomLookupLwcController.fetchLookupData(userList[0].Name, 'User', False, True, true, 'Sales Executive 1', 'projectId', true, 'leadId', '', false);
        System.assertNotEquals(null, sobj5);
        CustomLookupLwcController.fetchLookupData('recordId', 'EOI__c', False, False, False, 'Sales Director', 'projectId', False, '','', false);
        CustomLookupLwcController.fetchDefaultRecord('recordId', 'Staging_Batch__c');
    	CustomLookupLwcController.customlookupWrapper customWrap = new CustomLookupLwcController.customlookupWrapper();
    	customWrap.id = null;
        customWrap.name = 'Test';
        new CustomLookupLwcController();

        list<sObject> sobj6 = CustomLookupLwcController.fetchLookupData(userList[0].Name, 'User', False, True, true, 'Sales Executive 1', 'projectId', true, 'leadId', '', true);
    }
}