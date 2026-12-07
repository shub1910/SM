@isTest
public class callingListTriggerHandlerTest {
    @TestSetup
    static void setupTestData() {
        // Create record type
        RecordType welcomeCallRT = [Select Id from RecordType Where SObjectType = 'Calling_List__c'AND DeveloperName = 'Welcome_Call'];
        
        
        // Create test users for different queues
        List<User> testUsers = new List<User>();
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        for(Integer i = 0; i < 4; i++) {
            User u = new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@test.com',
                Username = 'testuser' + i +System.currentTimeMillis() + '@test.com',
                Alias = 'tuser' + i,
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                TimeZoneSidKey = 'America/Los_Angeles',
                ProfileId = p.Id
            );
            testUsers.add(u);
        }
        insert testUsers;
        
        // Create queues queue
        List<Group> queuesList = [select Id from Group where Type = 'Queue' AND (DeveloperName = 'English_Queue_WC' OR DeveloperName = 'Arabic_Queue_WC' OR DeveloperName = 'Bulk_Queue_WC') ];
        
        // Create queue members
        List<GroupMember> queueMembers = new List<GroupMember>();
        for(Integer i = 1; i < testUsers.size(); i++) {
            queueMembers.add(new GroupMember(
                GroupId = queuesList[Math.mod(i, queuesList.size())].Id,
                UserOrGroupId = testUsers[i].Id
            ));
        }
        insert queueMembers;
        system.runAs(testUsers[0]){
            
            // Create test accounts
            List<Account> testAccounts = new List<Account>{
                new Account(Name = 'Single Unit Account'),
                    new Account(Name = 'Multi Unit Account')
                    };
                        insert testAccounts;
            Lead ld = new Lead(LastName = 'English', Preferred_Language__c = 'English', 
                               MobilePhone = '9829554544', Mobile_Country_Code__c = 'Angola: 244',
                              Email = 'ravichandra@yopmail.com');
            Insert ld;
            Sales_Booking__c sb =new Sales_Booking__c(Lead__c = ld.Id);
            insert sb;
            
            Booking_Batch__c bb = new Booking_Batch__c();
            Insert bb;
            List<Sales_Booking__c> sbList = new List<Sales_Booking__c>{
                new Sales_Booking__c(Lead__c = ld.Id, Booking_Batch__c = bb.Id),
                new Sales_Booking__c(Lead__c = ld.Id, Booking_Batch__c = bb.Id)
                    };
            insert sbList;
            // Create customer units for multi-unit account
            List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>{
                new Customer_Unit__c(Account__c = testAccounts[1].Id,Sales_Booking__c = sb.Id),
                    new Customer_Unit__c(Account__c = testAccounts[1].Id ,Sales_Booking__c =sb.Id),
                        new Customer_Unit__c(Account__c = testAccounts[1].Id ,Sales_Booking__c =sbList[0].Id),
                        	new Customer_Unit__c(Account__c = testAccounts[1].Id ,Sales_Booking__c =sbList[1].Id)
                    };
                        insert customerUnits;
            
            // Create calling lists
            List<Calling_List__c> callingLists = new List<Calling_List__c>{
                new Calling_List__c(
                    Account__c = testAccounts[0].Id,
                    Customer_Unit__c = customerUnits[0].Id,
                    Routed__c = false,
                    RecordTypeId = welcomeCallRT.Id
                ),
                    new Calling_List__c(
                        Account__c = testAccounts[0].Id,
                        Customer_Unit__c = customerUnits[0].Id,
                        Routed__c = false,
                        RecordTypeId = welcomeCallRT.Id
                    ),
                    new Calling_List__c(
                        Account__c = testAccounts[1].Id,
                        Customer_Unit__c = customerUnits[1].Id,
                        Routed__c = false,
                        RecordTypeId = welcomeCallRT.Id
                    ),
                    new Calling_List__c(
                        Account__c = testAccounts[1].Id,
                        Customer_Unit__c = customerUnits[2].Id,
                        Sales_Booking__c =sbList[0].Id,
                        Routed__c = false,
                        RecordTypeId = welcomeCallRT.Id
                    ),
                    new Calling_List__c(
                        Account__c = testAccounts[1].Id,
                        Customer_Unit__c = customerUnits[3].Id,
                        Sales_Booking__c =sbList[1].Id,
                        Routed__c = false,
                        RecordTypeId = welcomeCallRT.Id
                    )
                    };
                        insert callingLists;
        }
    }
	@isTest
    static void testRRandLB() {
        List<Calling_List__c> clList = [SELECT Id, Account__c, Preferred_Language__c, Routed__c, Customer_Unit__c,
                                        RecordTypeId, RecordType.DeveloperName, Sales_Booking__c FROM Calling_List__c 
                                        WHERE RecordType.DeveloperName = 'Welcome_Call'];
        Test.startTest();
        CallingListTriggerHandler.performLoadBalancedAndRRAssignment(clList);
        Test.stopTest();
    }
}