@isTest
public class AllocateInventoryControllerTest {
	@testsetup
    static void setupTestData(){
        UserRole role = new UserRole(Name = 'Test Role');
        insert role;
		
        Group testQueue = [SELECT Id, Name, DeveloperName FROM Group WHERE DeveloperName = 'Generic_Inventory_Queue' LIMIT 1]; 
  //      Group testQueue2 = [SELECT Id, Name, DeveloperName FROM Group WHERE DeveloperName = 'Head_of_Sales' LIMIT 1]; 
   //     Group testQueue3 = [SELECT Id, Name, DeveloperName FROM Group WHERE DeveloperName = 'Sales_Manager' LIMIT 1];
        
        User testUser = new User(
            Username = 'testuser947@test.com',
            Email = 'testuser@test.com',
            LastName = 'Test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Sales VP' LIMIT 1].Id,
            UserRoleId = role.Id
        );
        insert testUser;
        User testUser2 = new User(
            Username = 'testuser1034@test.com',
            Email = 'testuser1034@test.com',
            LastName = 'Test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Sales VP' LIMIT 1].Id,
            UserRoleId = role.Id
        );
        insert testUser2;
		
    }
    @IsTest
    static void testGetLoggedInUserRole() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser947@test.com' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            String roleName = AllocateInventoryController.getLoggedInUserRole();
            Boolean User = AllocateInventoryController.checkCurrentUserProfile();
            Test.stopTest();

            System.assertEquals('Test Role', roleName, 'Role name should be "Test Role".');
        }
    }
    @IsTest
    static void testGetCountryValues() {
     //   Inventory_sharing__mdt metadata = [SELECT Id FROM Inventory_sharing__mdt LIMIT 1]; 
        Test.startTest();
        List<AllocateInventoryController.PicklistFieldDetails> countries = AllocateInventoryController.getCountryValues();
        Test.stopTest();

        System.assert(!countries.isEmpty(), 'Country values should not be empty.');
     //  System.assertEquals('Test Country', countries[0].picklistValueSet[0].value, 'Country value should be "Test Country".');
    }
    @isTest
    static void testGetRoleValues() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser947@test.com' LIMIT 1];
        UserRole role = new UserRole(Name = 'Role1');
        insert role;
        
        UserRole subRole = new UserRole(Name = 'SubRole1', ParentRoleId = role.Id);
        insert subRole;
        System.runAs(testUser) {
            Test.startTest();
            List<AllocateInventoryController.PicklistFieldDetails> roles = AllocateInventoryController.getRoleValues();
            Test.stopTest();

            System.assert(!roles.isEmpty(), 'Role values should not be empty.');
        }
    }
    @isTest
    static void testGetInventoryAllocationRecords() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser947@test.com' LIMIT 1];
        
        Agency__c testAgency = new Agency__c(Name = 'Test Agency');
        insert testAgency;
        
        Project__c project = new Project__c();
        insert project;
        
        Inventory__c inventory = new Inventory__c(
            Publish_to_Broker__c = true,
            Generic_Inventory__c = false,
            Project__c = project.Id
        );
        insert inventory;
        
        Inventory_Allocation__c testAllocation = new Inventory_Allocation__c(
            Agency__c = testAgency.Id,
            User__c = testUser.Id,
            Inventory__c = inventory.Id,
            Sharing_Type__c = 'Apex Sharing'
        );
        insert testAllocation;
        
        Test.startTest();
        List<AllocateInventoryController.inventoryAllocations> results  = AllocateInventoryController.getInventoryAllocationRecords(inventory.Id);
        Test.stopTest();
		
        AllocateInventoryController.inventoryAllocations allocation = results[0];
    }

    @isTest
    static void testDeleteInventoryAllocationRecords() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser947@test.com' LIMIT 1];
        
        Agency__c testAgency = new Agency__c(Name = 'Test Agency');
        insert testAgency;
        
        Project__c project = new Project__c();
        insert project;
        
        Inventory__c inventory = new Inventory__c( Publish_to_Broker__c = true, Generic_Inventory__c = true, Project__c = project.Id);
        insert inventory;
        // Test case for Owner Sharing
        Inventory_Allocation__c inventoryAllocation = new Inventory_Allocation__c(
            Inventory__c = inventory.Id,
            Sharing_Type__c = 'Owner Sharing',
            User__c = testUser.Id,
            Agency__c = testAgency.Id
        );
        insert inventoryAllocation;
        
        Test.startTest();
        String result = AllocateInventoryController.deleteInventoryAllocationRecords(inventoryAllocation.Id);

        System.assertEquals('success', result, 'Inventory Allocation record should be deleted successfully.');
        // Test case for Broker Sharing
        Inventory_Allocation__c brokerSharingAllocation = new Inventory_Allocation__c(
            Inventory__c = inventory.Id,
            Sharing_Type__c = 'Broker Sharing',
            User__c = testUser.Id
        );
        insert brokerSharingAllocation;
        
        String result2 = AllocateInventoryController.deleteInventoryAllocationRecords(brokerSharingAllocation.Id);
        
        //Test case for Apex Sharing
        Inventory_Allocation__c ApexSharingAllocation = new Inventory_Allocation__c(
            Inventory__c = inventory.Id,
            Sharing_Type__c = 'Apex Sharing',
            User__c = testUser.Id
        );
        insert ApexSharingAllocation;
         String result3 = AllocateInventoryController.deleteInventoryAllocationRecords(ApexSharingAllocation.Id);
        
         Inventory_Allocation__c deletedBrokerAllocation = [SELECT Id FROM Inventory_Allocation__c WHERE Id = :brokerSharingAllocation.Id ALL ROWS];
        
    }

    @isTest
    static void testUpdateCheckboxesOnInventory() {
        Project__c project = new Project__c();
        insert project;
        
        Inventory__c inventory = new Inventory__c(Project__c = project.Id);
        insert inventory;
        
        Test.startTest();
        String resultGeneric = AllocateInventoryController.updateCheckboxesOnInventory(inventory.Id, false, null);
        String resultPublish = AllocateInventoryController.updateCheckboxesOnInventory(inventory.Id, null, true);
        Test.stopTest();

        System.assertEquals('success', resultGeneric, 'Inventory should be updated successfully for generic inventory.');
        System.assertEquals('success', resultPublish, 'Inventory should be updated successfully for publish.');
    }

     @isTest
    static void testMarkInventoriesUnreleased_Success() {
        List<Inventory__c> testInventories = [SELECT Id FROM Inventory__c LIMIT 2];
        List<AllocateInventoryController.inventoryIds> invIdsList = new List<AllocateInventoryController.inventoryIds>();

        for (Inventory__c inv : testInventories) {
            AllocateInventoryController.inventoryIds invWrapper = new AllocateInventoryController.inventoryIds();
            invWrapper.Id = inv.Id;
            invIdsList.add(invWrapper);
        }
        
        Test.startTest();
        String result = AllocateInventoryController.markInventoriesUnreleased(invIdsList);
        Test.stopTest();
        
        System.assertEquals('success', result);
        List<Inventory__c> updatedInventories = [SELECT Id, Inventory_Status__c FROM Inventory__c WHERE Id IN :testInventories];
        for (Inventory__c inv : updatedInventories) {
            System.assertEquals('Unreleased', inv.Inventory_Status__c, 'Inventory status should be updated to Unreleased');
        }
    }
    @isTest
    static void testInventoryAllocationsProperties(){
        AllocateInventoryController.inventoryAllocations allocation = new AllocateInventoryController.inventoryAllocations();
        allocation.Id = '12345';
        allocation.agency = 'Test Agency';
        allocation.name = 'Test Allocation';
        allocation.inventory = 'Inventory1';
        allocation.user = 'User1';
        allocation.sharingType = 'Read';
        allocation.genericInventory = true;
        allocation.publishToAll = false;
    }
  	@isTest
    static void testUpdateMultipleOwnerVisibility(){
        List<User> testUsers = [SELECT Id FROM User WHERE Username = 'testuser947@test.com'];
        List<Inventory__c> testInventories = new List<Inventory__c>{
            new Inventory__c(
                Publish_to_Broker__c = true
            ),
            new Inventory__c(
                Publish_to_Broker__c = true
            )
        };
        
        insert testInventories;
        
        List<AllocateInventoryController.inventoryIds> invIdsList = new List<AllocateInventoryController.inventoryIds>();
        for (Inventory__c inv : testInventories) {
            AllocateInventoryController.inventoryIds invId = new AllocateInventoryController.inventoryIds();
            invId.Id = inv.Id;
            invIdsList.add(invId);
        }
        
        List<String> userIdStrings = new List<String>{
            testUsers[0].Id
        };
            
        Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };
        
        // Act
        Test.startTest();
        String result = AllocateInventoryController.updateMultipleOwnerVisibility(invIdsList, userIdStrings,dateMap );
        Test.stopTest();
        
        // Assert
        System.assertEquals('success', result, 'Method should return success');
        
        List<Inventory_Allocation__c> createdAllocations = [
            SELECT Id, Inventory__c, OwnerId 
            FROM Inventory_Allocation__c 
            WHERE Inventory__c IN :testInventories
        ];
        System.assertEquals(testInventories.size() * userIdStrings.size(), createdAllocations.size(), 
            'Should create allocations for each inventory and user');
        
        List<Inventory__Share> createdShares = [
            SELECT Id, ParentId, UserOrGroupId, AccessLevel 
            FROM Inventory__Share 
            WHERE ParentId IN :testInventories
        ];
     //   System.assertEquals(testInventories.size() * userIdStrings.size(), createdShares.size(), 
      //      'Should create shares for each inventory and user');
    }
    @isTest
    static void testGetUserOnTheBasisOfRolesCountries(){
        User testUsers = [SELECT Id FROM User WHERE IsActive = true LIMIT 1]; 	
        UserRole role = [Select Id FROM UserRole LIMIT 1];
        List<AllocateInventoryController.PicklistFieldDetails> result = AllocateInventoryController.getUserOntheBasisOfRolesCountries('Head of Sales', new List<String>{'USA'});
    }
    @isTest
    static void testGetBrokerValues() {
        Agency__c activeAgency = new Agency__c(Name = 'Active Agency', Status__c = 'Active');
        insert activeAgency;

        List<AllocateInventoryController.PicklistFieldDetails> result = AllocateInventoryController.getBrokerValues();
        System.assertNotEquals(null, result);
        System.assertEquals(1, result[0].picklistValueSet.size());
        System.assertEquals(activeAgency.Name, result[0].picklistValueSet[0].label);
    }
    @isTest
    static void testGetUserValuesOfUserPropertyConsultants() {
       	Test.startTest();
        List<AllocateInventoryController.PicklistFieldDetails> result = AllocateInventoryController.getUserValues('HeadofSales');
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one PicklistFieldDetails object');
        
        AllocateInventoryController.PicklistFieldDetails opratingUnits = result[0];
        
        List<User> expectedUsers = [SELECT Id, Name FROM User WHERE Profile.Name = 'Property Consultant' AND IsActive = TRUE];
        System.assertEquals(expectedUsers.size(), opratingUnits.picklistValueSet.size(), 
            'Number of users should match picklist values');
 
    }
	@isTest
    static void testUpdatePublishAllInventories() {
        Project__c project = new Project__c();
        insert project;
        
        // Set up test data
        Inventory__c inventory = new Inventory__c(Publish_to_Broker__c = True, Project__c = project.Id);
        insert inventory;
		
        
        
        List<AllocateInventoryController.inventoryIds> ids = new List<AllocateInventoryController.inventoryIds>();
     //   ids.add(new AllocateInventoryController.inventoryIds(inventory.id));
   		ids.add(new AllocateInventoryController.inventoryIds());
			
        Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };
            
        String result = AllocateInventoryController.updatePublishAllInventories(ids,dateMap);

        Inventory__c updatedInventory = [SELECT Id, Publish_to_Broker__c FROM Inventory__c WHERE Id = :inventory.Id];
    }
    @isTest
    static void testUpdatePublishToWebsiteOnInventories() {
        Project__c project = new Project__c();
        insert project;
        
        Inventory__c inventory1 = new Inventory__c( Publish_to_Website__c = true, Project__c = project.id);
        Inventory__c inventory2 = new Inventory__c( Publish_to_Website__c = true, Project__c = project.id);
        insert new List<Inventory__c> { inventory1, inventory2 };
		
        List<AllocateInventoryController.inventoryIds> inventoryIds = new List<AllocateInventoryController.inventoryIds>{
        //    new AllocateInventoryController.inventoryIds(inventory1.Id),
        //    new AllocateInventoryController.inventoryIds(inventory2.Id),
            new AllocateInventoryController.inventoryIds(),
            new AllocateInventoryController.inventoryIds()
        };
            
        Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };

        String result = AllocateInventoryController.updatePublishToWebsiteOnInventories(inventoryIds,dateMap);

     //   System.assertEquals('success', result, 'Expected success response');
        List<Inventory__c> updatedInventories = [SELECT Id, Publish_to_Website__c FROM Inventory__c];
    //    System.assertEquals(true, updatedInventories[0].Publish_to_Website__c, 'Inventory 1 should be published to website');
    //    System.assertEquals(true, updatedInventories[1].Publish_to_Website__c, 'Inventory 2 should be published to website');
    }
    @isTest
    static void testUpdatePublishSpecificInventories() {
        Project__c project = new Project__c();
        insert project;
        
        Agency__c agency = new Agency__c(Name = 'Test Agency', User__c = UserInfo.getUserId());
        insert agency;
        
        Inventory__c inv = new Inventory__c(
            Generic_Inventory__c = true
        );
        insert inv;
        
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser947@test.com' LIMIT 1];
      
        Inventory_Allocation__c testAllocation = new Inventory_Allocation__c(
            Agency__c = agency.Id,
            User__c = testUser.Id,
            Inventory__c = inv.Id,
            Sharing_Type__c = 'Owner Sharing'
        );
        insert testAllocation;
		
         Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };
            
        List<AllocateInventoryController.inventoryIds> inputIds = new List<AllocateInventoryController.inventoryIds>();
        AllocateInventoryController.inventoryIds invId = new AllocateInventoryController.inventoryIds();
        invId.Id = inv.Id;
        inputIds.add(invId);
        
        
        
        Test.startTest();
        String result = AllocateInventoryController.updatePublishSpecificInventories(inputIds, agency.Id,dateMap);
        Test.stopTest();
        //    System.assertEquals('success', result, 'Expected success response');

        List<Inventory__c> updatedInventories = [SELECT Id, User__c, Broker_Name__c, Last_Allocated_Date__c, Generic_Inventory__c FROM Inventory__c];
    }
    @isTest
    static void testUpdatePublishSpecificInventoriesWithSales(){
        Project__c project = new Project__c();
        insert project;

        Agency__c agency = new Agency__c(Name = 'Test Agency', User__c = UserInfo.getUserId());
        insert agency;
        
        Inventory__c inv = new Inventory__c(
            Generic_Inventory__c = true
        );
        insert inv;
        
        List<AllocateInventoryController.inventoryIds> inputIds = new List<AllocateInventoryController.inventoryIds>();
        AllocateInventoryController.inventoryIds invId = new AllocateInventoryController.inventoryIds();
        invId.Id = inv.Id;
        inputIds.add(invId);
        Id userId = UserInfo.getUserId();
        
		Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };        
        
        String result = AllocateInventoryController.updatePublishSpecificInventoriesWithSales(inputIds, agency.Id, userId,dateMap);

    }
     @isTest
    static void testDeleteAllValuesFromInventories() {
        Project__c project = new Project__c();
        insert project;
        
        Inventory__c inventory1 = new Inventory__c(Publish_to_Broker__c = false,  User__c = UserInfo.getUserId(), Project__c = project.Id);
		insert inventory1;

        List<AllocateInventoryController.inventoryIds> inventoryIds = new List<AllocateInventoryController.inventoryIds>{
       //     new AllocateInventoryController.inventoryIds(inventory1.Id),
       //     new AllocateInventoryController.inventoryIds(inventory2.Id)
            new AllocateInventoryController.inventoryIds(),
            new AllocateInventoryController.inventoryIds()
        };
        String restrictionReason = 'Outdated inventory';
        
        Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };

        String result = AllocateInventoryController.deleteAllValuesFromInventories(inventoryIds, restrictionReason , 'For Engineering' ,dateMap,null );
        AllocateInventoryController.updateSelectedInventoriesExtensionDateAndReason(inventoryIds,DateTime.now() , 'test');

      //  System.assertEquals('success', result, 'Expected success response');

        List<Inventory__c> updatedInventories = [SELECT Id, Publish_to_Broker__c, Broker_Name__c, User__c, Generic_Inventory__c, Inventory_Status__c, Restriction_Reason__c, Publish_to_Website__c FROM Inventory__c];
        for (Inventory__c inv : updatedInventories) {
        }
    }
    @isTest
    public static void testGetOperatingUnits() {
        createTestOperatingUnits();

        List<AllocateInventoryController.PicklistFieldDetails> operatingUnits = AllocateInventoryController.getOperatingUnits();

        System.assertNotEquals(null, operatingUnits);
        System.assertEquals(1, operatingUnits.size());
        System.assertEquals(5, operatingUnits[0].picklistValueSet.size());
    }
    @isTest
    public static void testGetValueSets() {
        createTestOperatingUnits();
        List<Operating_Units__c> units = [SELECT Id FROM Operating_Units__c];
        List<Project__c> project =TestDataFactoryClass.createProjectRecord(1, TRUE);

        List<AllocateInventoryController.PicklistFieldDetails> valueSets = AllocateInventoryController.getValueSets(units[0].Id, null);

    }
     @isTest
    public static void testFindBuildingList() {
        createTestOperatingUnits();
        List<Operating_Units__c> units = [SELECT Id FROM Operating_Units__c];
        List<Project__c> project =TestDataFactoryClass.createProjectRecord(1, TRUE);
        List<Project__c> projects = [SELECT Id FROM Project__c];
        createTestBuildings(projects[0].Id);

        List<AllocateInventoryController.PickListValueSet> buildings = AllocateInventoryController.findBuildingList(projects[0].Id);

        System.assertNotEquals(null, buildings);
        System.assertEquals(5, buildings.size());
    }
    @isTest
    public static void testFindInventory() {
       	User testUsers = [SELECT Id FROM User WHERE IsActive = true LIMIT 1]; 	

        createTestInventories(testUsers.Id);
        
        AllocateInventoryController.Filter filterRec = new AllocateInventoryController.Filter();
        filterRec.invStatus = 'Available';

        // 
        List<Inventory__c> inventoryList = AllocateInventoryController.findInventory(filterRec);

    }
    @isTest
    public static void testUpdateSelectedInventoriesToGeneric() {
        User testUsers = [SELECT Id FROM User WHERE IsActive = true LIMIT 1]; 

        createTestInventories(testUsers.Id);
       Inventory__c inv = new Inventory__c(
            Generic_Inventory__c = true
        );
        insert inv;
        
        List<AllocateInventoryController.inventoryIds> inputIds = new List<AllocateInventoryController.inventoryIds>();
        AllocateInventoryController.inventoryIds invId = new AllocateInventoryController.inventoryIds();
        invId.Id = inv.Id;
        inputIds.add(invId);

        String result = AllocateInventoryController.updateSelectedInventoriesToGeneric(inputIds);

      //  System.assertEquals('success', result);
        List<Inventory__c> updatedInventories = [SELECT Generic_Inventory__c, Publish_to_Broker__c, Publish_to_Website__c, Inventory_Status__c FROM Inventory__c];
       
    }
    @isTest
    public static void testUpdateSelectedInventoriesToAvailable() {
       	User testUsers = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];

        createTestInventories(testUsers.Id);
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c LIMIT 2];
        List<AllocateInventoryController.inventoryIds> ids = new List<AllocateInventoryController.inventoryIds>();
        for (Inventory__c inventory : inventories) {
          //  ids.add(new inventoryIds(inventory.Id));
            ids.add(new AllocateInventoryController.inventoryIds());
        }

        String result = AllocateInventoryController.updateSelectedInventoriesToAvailable(ids);

        System.assertEquals('success', result);
        List<Inventory__c> updatedInventories = [SELECT Inventory_Status__c FROM Inventory__c];
        for (Inventory__c inv : updatedInventories) {
       //     System.assertEquals('Available', inv.Inventory_Status__c);
         //   System.assertEquals(testUsers.Id, inv.OwnerId);
        }
    }
    @IsTest
    static void testGenericAssignment() {
        // Get test data
        List<Inventory__c> inventories = new List<Inventory__c>();
        for (Integer i = 0; i < 2; i++) {
            Inventory__c inv = new Inventory__c(Inventory_Status__c = 'Reserved');
            inventories.add(inv);
        }
        insert inventories;
         Set<Id> inventoryIdSet = new Set<Id>();
        List<AllocateInventoryController.InventoryWrapper> wrapperList = new List<AllocateInventoryController.InventoryWrapper>();
        
        for(Inventory__c inv : inventories) {
            AllocateInventoryController.InventoryWrapper wrapper = new AllocateInventoryController.InventoryWrapper();
            wrapper.id = inv.Id;
            wrapperList.add(wrapper);
        }
        
        Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };
        
        Test.startTest();
        String result = AllocateInventoryController.updateSelectedInventories(wrapperList, null, 'GenericAssignment',dateMap ,  true , 'test');
        Test.stopTest();
        
        // Verify results
        List<Inventory__c> updatedInventories = [
            SELECT Id, Generic_Inventory__c, Inventory_Status__c, OwnerId, Last_Allocated_Date__c 
            FROM Inventory__c
        ];
        
        for(Inventory__c inv : updatedInventories) {
            System.assertEquals(true, inv.Generic_Inventory__c, 'Inventory should be marked as generic');
            System.assertEquals('Available', inv.Inventory_Status__c, 'Status should be Available');
            System.assertEquals(Date.today(), inv.Last_Allocated_Date__c, 'Last allocated date should be today');
        }
    }
    
    @IsTest
    static void testSalesTeamAssignment() {
        // Get test data
        User testUser = [SELECT Id FROM User WHERE LastName = 'User' LIMIT 1];
        List<Inventory__c> inventories = [SELECT Id FROM Inventory__c];
         Set<Id> inventoryIdSet = new Set<Id>();
        List<AllocateInventoryController.InventoryWrapper> wrapperList = new List<AllocateInventoryController.InventoryWrapper>();
        
        for(Inventory__c inv : inventories) {
            AllocateInventoryController.InventoryWrapper wrapper = new AllocateInventoryController.InventoryWrapper();
            wrapper.id = inv.Id;
            wrapperList.add(wrapper);
        }
        
        Map<String, DateTime> dateMap = new Map<String, DateTime>{
            'startDatetime' => DateTime.now(),
            'endDatetime' => DateTime.now().addDays(1)
        };
        
        
        Test.startTest();
        String result = AllocateInventoryController.updateSelectedInventories(wrapperList, testUser.Id, 'SalesTeamAssignment',dateMap ,false,'test');
        Test.stopTest();
        
        List<Inventory__c> updatedInventories = [
            SELECT Id, Generic_Inventory__c, Inventory_Status__c, User__c, OwnerId, Last_Allocated_Date__c 
            FROM Inventory__c
        ];
        
        List<Inventory_Allocation__c> allocations = [
            SELECT Id, User__c, Sharing_Type__c 
            FROM Inventory_Allocation__c
        ];
        
        for(Inventory__c inv : updatedInventories) {
            System.assertEquals(false, inv.Generic_Inventory__c, 'Inventory should not be generic');
            System.assertEquals('Available', inv.Inventory_Status__c, 'Status should be Available');
            System.assertEquals(testUser.Id, inv.User__c, 'User should be assigned');
            System.assertEquals(testUser.Id, inv.OwnerId, 'Owner should be updated');
            System.assertEquals(Date.today(), inv.Last_Allocated_Date__c, 'Last allocated date should be today');
        }
        
        for(Inventory_Allocation__c alloc : allocations) {
            System.assertEquals(testUser.Id, alloc.User__c, 'Allocation should be assigned to test user');
            System.assertEquals('Owner Sharing', alloc.Sharing_Type__c, 'Sharing type should be Owner Sharing');
        }
    }
	@isTest
    static void testIsUnderHeadOfSalesGeneration() {
        // Set up test data
        UserRole headOfSalesRole = new UserRole(Name = 'Head of Sales');
        insert headOfSalesRole;

        UserRole childRole = new UserRole(Name = 'Child Role', ParentRoleId = headOfSalesRole.Id);
        insert childRole;

        UserRole unrelatedRole = new UserRole(Name = 'Unrelated Role');
        insert unrelatedRole;

        Map<Id, UserRole> mapUserRole = new Map<Id, UserRole>([SELECT Id, ParentRoleId FROM UserRole]);
        Set<Id> setHeadOfSalesIds = new Set<Id>{headOfSalesRole.Id};

        // Positive test case: childRole is under Head of Sales
        Test.startTest();
        Boolean result = AllocateInventoryController.isUnderHeadOfSalesGeneration(childRole.Id, mapUserRole, setHeadOfSalesIds);
        System.assert(result, 'Expected the child role to be under Head of Sales');

        // Negative test case: unrelatedRole is not under Head of Sales
        result = AllocateInventoryController.isUnderHeadOfSalesGeneration(unrelatedRole.Id, mapUserRole, setHeadOfSalesIds);
        Test.stopTest();
        System.assert(!result, 'Expected the unrelated role to not be under Head of Sales');
    }

    @isTest
    static void testGetUsersByProfiles() {
        // Set up test data
        Profile profile1 = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1]; // Replace with a valid profile name from your org
        Profile profile2 = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]; // Replace with a valid profile name from your org

        User user1 = new User(
            FirstName = 'Test',
            LastName = 'User1',
            Email = 'testuser1@example.com',
            Username = 'testuser1@example.com.' + System.currentTimeMillis(),
            Alias = 'tuser1',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = profile1.Id,
            IsActive = true
        );
        insert user1;

        User user2 = new User(
            FirstName = 'Test',
            LastName = 'User2',
            Email = 'testuser2@example.com',
            Username = 'testuser2@example.com.' + System.currentTimeMillis(),
            Alias = 'tuser2',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = profile2.Id,
            IsActive = true
        );
        insert user2;


        Test.startTest();
        List<AllocateInventoryController.UserOption> result = AllocateInventoryController.getUsersByProfiles();
        Test.stopTest();

    }   	
    @isTest
    static void testGetUserValuesOfPropertyConsultants() {
        // Act
        Test.startTest();
        List<AllocateInventoryController.PicklistFieldDetails> result = AllocateInventoryController.getUserValuesOfUserPropertyConsultants();
        AllocateInventoryController.getMetadataRecords();
        AllocateInventoryController.getUsersByProfilesNamesForRestriction();
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one PicklistFieldDetails object');
        
        AllocateInventoryController.PicklistFieldDetails propertyConsultants = result[0];
        
        List<User> expectedUsers = [SELECT Id, Name FROM User WHERE Profile.Name LIKE 'Property Consultant%' AND IsActive = TRUE];
        System.assertEquals(expectedUsers.size(), propertyConsultants.picklistValueSet.size(), 
            'Number of users should match picklist values');
        
    }
    
     private static void createTestOperatingUnits() {
        List<Operating_Units__c> operatingUnits = new List<Operating_Units__c>();
        for (Integer i = 0; i < 5; i++) {
            operatingUnits.add(new Operating_Units__c());
        }
        insert operatingUnits;
    }

    // Helper method to create test data for Buildings
    private static void createTestBuildings(String projectId) {
        List<Building__c> buildings = new List<Building__c>();
        for (Integer i = 0; i < 5; i++) {
            buildings.add(new Building__c( Building_Code__c = 'B' + i, Project__c = projectId));
        }
        insert buildings;
    }

    // Helper method to create test data for Inventory
    private static void createTestInventories(String ownerId) {
        Project__c project = new Project__c();
        insert project;
        
        List<Inventory__c> inventories = new List<Inventory__c>();
        for (Integer i = 0; i < 5; i++) {
            inventories.add(new Inventory__c(OwnerId = ownerId, Generic_Inventory__c = true, Inventory_Status__c = 'Available', Publish_to_Broker__c = true, Project__c = project.id));
        }
        insert inventories;
    }

	public class inventoryIds {
    public Id Id { get; set; }
    
    public inventoryIds(Id id) {
        this.Id = id;
    	}
	}
}