@isTest
public class TaskUtilityTest {
	@TestSetup
    static void setupTestData() {
        // Create test users
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User testUser = new User(
            Alias = 'tuser',
            Email = 'testuser@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'testu856@test.com' + System.currentTimeMillis()
        );
        insert testUser;
        
        // Create manager for test user
        User managerUser = new User(
            Alias = 'muser',
            Email = 'manager@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Manager',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'manager@test.com' + System.currentTimeMillis()
        );
        insert managerUser;
        
        testUser.ManagerId = managerUser.Id;
        update testUser;
        
        // Create test group
        Group testGroup = new Group(
            Name = 'Test Group',
            Email = 'testgroup@test.com',
            Type = 'Queue'
        );
        insert testGroup;
        
        // Add user to group
        GroupMember member = new GroupMember(
            GroupId = testGroup.Id,
            UserOrGroupId = testUser.Id
        );
        insert member;
        
    }
    
    @isTest
    static void testGetAllSLAMetadataRecords() {
        Test.startTest();
        Map<String, Sales_Booking_Task_SLAs__mdt> result = TaskUtility.getAllSLAMetadataRecords();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'SLA metadata map should not be null');
    }
    
    @isTest
    static void testGetModeOfPaymentsMetadata() {
        Test.startTest();
        Map<String, SB_Mode_of_Payment_SLAs__mdt> result = TaskUtility.getModeOfPaymentsMetadata();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Mode of payments metadata map should not be null');
    }
    
    @isTest
    static void testGetGroupMemberEmails() {
        Group testGroup = [SELECT Id FROM Group WHERE Name = 'Test Group' LIMIT 1];
        
        Test.startTest();
        Map<Id, List<String>> result = TaskUtility.getGroupMemberEmails(new List<Id>{testGroup.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Group member emails map should not be null');
        System.assertEquals(1, result.size(), 'Should return emails for one group');
        System.assertEquals(1, result.get(testGroup.Id).size(), 'Should return one email for the group');
        System.assertEquals('testuser@test.com', result.get(testGroup.Id)[0], 'Should return correct email');
    }
    
    @isTest
    static void testGetUserEmails() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@test.com' LIMIT 1];
        
        Test.startTest();
        Map<Id, String> result = TaskUtility.getUserEmails(new List<Id>{testUser.Id});
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one email');
        System.assertEquals('testuser@test.com', result.get(testUser.Id), 'Should return correct email');
    }
    
    @isTest
    static void testGetGroupEmails() {
        Group testGroup = [SELECT Id FROM Group WHERE Name = 'Test Group' LIMIT 1];
        
        Test.startTest();
        Map<Id, String> result = TaskUtility.getGroupEmails(new List<Id>{testGroup.Id});
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one email');
        System.assertEquals('testgroup@test.com', result.get(testGroup.Id), 'Should return correct email');
    }
    
    @isTest
    static void testGetUserManagerEmails() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testuser@test.com' LIMIT 1];
        
        Test.startTest();
        Map<Id, String> result = TaskUtility.getUserManagerEmails(new List<Id>{testUser.Id});
        Test.stopTest();
        
        System.assertEquals(1, result.size(), 'Should return one email');
        System.assertEquals('manager@test.com', result.get(testUser.Id), 'Should return correct manager email');
    }
    
    @isTest
    static void testSplitStringByComma() {
        Test.startTest();
        List<String> result1 = TaskUtility.splitStringByComma('a,b, c');
        List<String> result2 = TaskUtility.splitStringByComma('');
        List<String> result3 = TaskUtility.splitStringByComma(null);
        Test.stopTest();
        
        System.assertEquals(3, result1.size(), 'Should return three items');
        System.assertEquals(new List<String>{'a', 'b', 'c'}, result1, 'Should return trimmed list');
        System.assertEquals(0, result2.size(), 'Should return empty list for empty string');
        System.assertEquals(0, result3.size(), 'Should return empty list for null');
    }
    
    @isTest
    static void testGetBuyerInfo() {
       List<Buyer__c> testBuyers = new List<Buyer__c>();
        
        // Individual UAE Buyer
        testBuyers.add(new Buyer__c(
            Buyer_Type__c = 'Individual',
            Country_of_Residence__c = 'United Arab Emirates'
        ));
        
        // Individual International Buyer
        testBuyers.add(new Buyer__c(
            Buyer_Type__c = 'Individual',
            Country_of_Residence__c = 'United States'
        ));
        
        // Corporate DMCC Buyer
        testBuyers.add(new Buyer__c(
            Buyer_Type__c = 'Corporate',
            Company_Trade_License_Registration_Type__c = 'DMCC'
        ));
        
        // Corporate Freezone Buyer
        testBuyers.add(new Buyer__c(
            Buyer_Type__c = 'Corporate',
            Company_Trade_License_Registration_Type__c = 'Free zone'
        ));
        
        // Corporate RAK Buyer
        testBuyers.add(new Buyer__c(
            Buyer_Type__c = 'Corporate',
            Company_Trade_License_Registration_Type__c = 'RAK'
        ));
        
        // Corporate DED Buyer
        testBuyers.add(new Buyer__c(
            Buyer_Type__c = 'Corporate',
            Company_Trade_License_Registration_Type__c = 'Registered in DED'
        ));
        
        insert testBuyers;
        
        Buyer__c uaeBuyer = [SELECT Id FROM Buyer__c 
                            WHERE Buyer_Type__c = 'Individual' 
                            AND Country_of_Residence__c = 'United Arab Emirates' 
                            LIMIT 1];
        
        Test.startTest();
        Map<String, String> buyerInfo = TaskUtility.getBuyerInfo(uaeBuyer.Id);
        Test.stopTest();
        
        System.assertEquals('Individual', buyerInfo.get('buyerType'), 'Buyer type should be Individual');
        System.assertEquals('United Arab Emirates', buyerInfo.get('subSection'), 'Subsection should be United Arab Emirates');
    }
}