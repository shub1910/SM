@IsTest
public class LeadAssignmentControllerTest {

    @testSetup
    static void setupTestData() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uniqueSuffix = String.valueOf(System.currentTimeMillis());

        List<User> users = new List<User>();
        for (Integer i = 0; i < 5; i++) {
            users.add(new User(
                Alias = 'usr' + i,
                Email = 'test' + i + '@example.com',
                EmailEncodingKey = 'UTF-8',
                LastName = 'Testing' + i,
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                ProfileId = p.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                UserName = 'user' + i + '+' + uniqueSuffix + '@example.com'
            ));
        }
        insert users;

        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 20; i++) {
            leads.add(new Lead(
                FirstName = 'Test',
                LastName = 'Lead' + i,
                Company = 'Test Company',
                Status = 'New',
                Email = 'lead' + i + '@example.com',
                MobilePhone = '55512345' + i,
                Mobile_Country_Code__c = 'Afghanistan: 93',
                LeadSource = 'Advertisement',
                Reassignment_Counter__c = 0
            ));
        }
        insert leads;
    }

    @IsTest
    static void testExecuteLoadBalancing() {
        List<User> users = [SELECT Id FROM User WHERE LastName LIKE 'Testing%'];
        List<Lead> leads = [
            SELECT Id, OwnerId, Reassignment_Counter__c
            FROM Lead
            LIMIT 10
        ];

        Map<Id, Integer> ownerCount = new Map<Id, Integer>();
        for (User u : users) {
            ownerCount.put(u.Id, 0);
        }

        Map<Id, Lead> leadMap = new Map<Id, Lead>(leads);
        List<Id> leadIds = new List<Id>();
        for (Lead l : leads) leadIds.add(l.Id);

        Test.startTest();
        LeadAssignmentController.executeLoadBalancing(
            leadIds,
            ownerCount,
            leadMap
        );
        Test.stopTest();
    }

    @IsTest
    static void testExecuteRoundRobinLeadAssignment() {
        List<User> users = [SELECT Id FROM User WHERE LastName LIKE 'Testing%'];
        List<Lead> leads = [SELECT Id FROM Lead LIMIT 15];

        List<Id> userIds = new List<Id>();
        for (User u : users) userIds.add(u.Id);

        List<Id> leadIds = new List<Id>();
        for (Lead l : leads) leadIds.add(l.Id);

        Test.startTest();
        LeadAssignmentController.executeRoundRobinLeadAssignment(
            leadIds,
            userIds,
            0
        );
        Test.stopTest();
    }

    @IsTest
    static void testAssignLeads_BypassTrue() {
        List<User> users = [SELECT Id FROM User WHERE LastName LIKE 'Testing%'];
        List<Lead> leads = [
            SELECT Id, OwnerId, Reassignment_Counter__c
            FROM Lead
            LIMIT 10
        ];

        List<Id> userIds = new List<Id>();
        Map<Id, Integer> ownerCount = new Map<Id, Integer>();
        for (User u : users) {
            userIds.add(u.Id);
            ownerCount.put(u.Id, 0);
        }

        Map<Id, Lead> leadMap = new Map<Id, Lead>(leads);
        List<Id> leadIds = new List<Id>();
        for (Lead l : leads) leadIds.add(l.Id);

        LeadAssignmentController.byPassLoadBalanceByCode = true;

        Test.startTest();
        LeadAssignmentController.assignLeads(
            leadIds,
            userIds,
            ownerCount,
            leadMap
        );
        Test.stopTest();
    }

    @IsTest
    static void testAssignLeads_WithLoadBalancing() {
        List<User> users = [SELECT Id FROM User WHERE LastName LIKE 'Testing%'];
        List<Lead> leads = [
            SELECT Id, OwnerId, Reassignment_Counter__c
            FROM Lead
            LIMIT 10
        ];

        List<Id> userIds = new List<Id>();
        Map<Id, Integer> ownerCount = new Map<Id, Integer>();
        for (User u : users) {
            userIds.add(u.Id);
            ownerCount.put(u.Id, Math.mod(Math.abs(Crypto.getRandomInteger()), 3));
        }

        Map<Id, Lead> leadMap = new Map<Id, Lead>(leads);
        List<Id> leadIds = new List<Id>();
        for (Lead l : leads) leadIds.add(l.Id);

        LeadAssignmentController.byPassLoadBalanceByCode = false;

        Test.startTest();
        LeadAssignmentController.assignLeads(
            leadIds,
            userIds,
            ownerCount,
            leadMap
        );
        Test.stopTest();
    }

    @IsTest
    static void testComparators() {
        List<User> users = [SELECT Id FROM User WHERE LastName LIKE 'Testing%' LIMIT 3];

        Map<Id, Integer> testMap = new Map<Id, Integer>();
        Integer i = 1;
        for (User u : users) {
            testMap.put(u.Id, i++);
        }

        List<Id> ids = new List<Id>(testMap.keySet());

        Test.startTest();
        ids.sort(new LeadAssignmentController.DescendingValueComparator(testMap));
        ids.sort(new LeadAssignmentController.AscendingLoadComparator(testMap));
        Test.stopTest();
    }
}