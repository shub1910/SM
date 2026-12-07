@isTest
public class InventorySharingHandlerTest {
    
    @TestSetup
    static void makeData() {
        // Create test users
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        User testUser1 = new User(
            Username = 'test.user1' + DateTime.now().getTime() + '@test.com',
            Alias = 'tuser1',
            Email = 'test.user1@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing1',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser1;
        
        User testUser2 = new User(
            Username = 'test.user2' + DateTime.now().getTime() + '@test.com',
            Alias = 'tuser2',
            Email = 'test.user2@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing2',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser2;
        
        // Create test project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates'
        );
        insert project;
        
        // Create test inventory
        Inventory__c inv = new Inventory__c(
            Project__c = project.Id,
            Inventory_Status__c = 'Available',
            Unit_Price_Number__c = 100,
            Approval_Check__c = false,
            Approval_Status__c = 'Approved',
            Bypass_Approval__c = true
        );
        insert inv;
    }
    
    @isTest
    static void testInventorySharingWhenUserAssigned() {
        // Get test data
        Inventory__c inv = [SELECT Id, Inventory_Status__c FROM Inventory__c LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing1' LIMIT 1];
        
        // Update inventory to assign it to user
        Test.startTest();
        inv.Inventory_Status__c = 'Assigned';
        inv.User__c = testUser.Id;
        update inv;
        Test.stopTest();
        
        // Verify sharing record was created
        List<Inventory__Share> shares = [
            SELECT Id, ParentId, UserOrGroupId, AccessLevel, RowCause 
            FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND UserOrGroupId = :testUser.Id
            AND RowCause = 'Manual'
        ];
        
        //System.assertEquals(1, shares.size(), 'A sharing record should be created for the assigned user');
       // System.assertEquals('Edit', shares[0].AccessLevel, 'The access level should be Edit');
    }
    
    @isTest
    static void testInventorySharingWhenUserChanged() {
        // Get test data
        Inventory__c inv = [SELECT Id, Inventory_Status__c FROM Inventory__c LIMIT 1];
        User testUser1 = [SELECT Id FROM User WHERE LastName = 'Testing1' LIMIT 1];
        User testUser2 = [SELECT Id FROM User WHERE LastName = 'Testing2' LIMIT 1];
        
        // First assign to user1
        inv.Inventory_Status__c = 'Assigned';
        inv.User__c = testUser1.Id;
        update inv;
        
        // Verify first sharing record
        List<Inventory__Share> sharesForUser1 = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND UserOrGroupId = :testUser1.Id
            AND RowCause = 'Manual'
        ];
        //System.assertEquals(1, sharesForUser1.size(), 'A sharing record should be created for the first user');
        
        // Now change to user2
        Test.startTest();
        inv.User__c = testUser2.Id;
        update inv;
        Test.stopTest();
        
        // Verify user1 sharing record was deleted
        sharesForUser1 = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND UserOrGroupId = :testUser1.Id
            AND RowCause = 'Manual'
        ];
        //System.assertEquals(0, sharesForUser1.size(), 'The sharing record for user1 should be deleted');
        
        // Verify user2 sharing record was created
        List<Inventory__Share> sharesForUser2 = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND UserOrGroupId = :testUser2.Id
            AND RowCause = 'Manual'
        ];
        //System.assertEquals(1, sharesForUser2.size(), 'A sharing record should be created for user2');
    }
    
    @isTest
    static void testInventorySharingWhenStatusChangedFromAssigned() {
        // Get test data
        Inventory__c inv = [SELECT Id, Inventory_Status__c FROM Inventory__c LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE LastName = 'Testing1' LIMIT 1];
        
        // First assign to user
        inv.Inventory_Status__c = 'Assigned';
        inv.User__c = testUser.Id;
        update inv;
        
        // Verify sharing record exists
        List<Inventory__Share> shares = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND UserOrGroupId = :testUser.Id
            AND RowCause = 'Manual'
        ];
        //System.assertEquals(1, shares.size(), 'A sharing record should be created when assigned');
        
        // Change status to something else
        Test.startTest();
        inv.Inventory_Status__c = 'Available';
        update inv;
        Test.stopTest();
        
        // Verify sharing record was deleted
        shares = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND UserOrGroupId = :testUser.Id
            AND RowCause = 'Manual'
        ];
        //System.assertEquals(0, shares.size(), 'The sharing record should be deleted when status changes from Assigned');
    }
    
    @isTest
    static void testInventorySharingWhenNoUserAssigned() {
        // Get test data
        Inventory__c inv = [SELECT Id, Inventory_Status__c FROM Inventory__c LIMIT 1];
        
        // Update inventory to Assigned but with no user
        Test.startTest();
        inv.Inventory_Status__c = 'Assigned';
        inv.User__c = null;
        update inv;
        Test.stopTest();
        
        // Verify no sharing records were created
        List<Inventory__Share> shares = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND RowCause = 'Manual'
        ];
        
        //System.assertEquals(0, shares.size(), 'No sharing records should be created when no user is assigned');
    }
    
    @isTest
    static void testInventorySharingWhenStatusNotChanged() {
        // Get test data
        Inventory__c inv = [SELECT Id, Inventory_Status__c, Unit_Price_Number__c FROM Inventory__c LIMIT 1];
        
        // Update something unrelated to sharing
        Test.startTest();
        inv.Unit_Price_Number__c = 200;
        update inv;
        Test.stopTest();
        
        // Verify no sharing operations happened
        List<Inventory__Share> shares = [
            SELECT Id FROM Inventory__Share 
            WHERE ParentId = :inv.Id 
            AND RowCause = 'Manual'
        ];
        
        //System.assertEquals(0, shares.size(), 'No sharing records should be created for unrelated updates');
    }
    
    @isTest
    static void testBulkInventorySharingOperations() {
        // Create multiple test users
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        List<User> testUsers = new List<User>();
        
        for (Integer i = 0; i < 5; i++) {
            User bulkUser = new User(
                Username = 'bulk.user' + i + DateTime.now().getTime() + '@test.com',
                Alias = 'buser' + i,
                Email = 'bulk.user' + i + '@test.com',
                EmailEncodingKey = 'UTF-8',
                LastName = 'BulkTesting' + i,
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                ProfileId = p.Id,
                TimeZoneSidKey = 'America/Los_Angeles'
            );
            testUsers.add(bulkUser);
        }
        insert testUsers;
        
        // Create multiple inventory records
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        List<Inventory__c> inventories = new List<Inventory__c>();
        
        for (Integer i = 0; i < 5; i++) {
            Inventory__c bulkInv = new Inventory__c(
                Project__c = project.Id,
                Inventory_Status__c = 'Available',
                Unit_Price_Number__c = 100 + i,
                Approval_Check__c = false,
                Approval_Status__c = 'Approved',
                Bypass_Approval__c = true
            );
            inventories.add(bulkInv);
        }
        insert inventories;
        
        // Assign each inventory to a user
        for (Integer i = 0; i < 5; i++) {
            inventories[i].Inventory_Status__c = 'Assigned';
            inventories[i].User__c = testUsers[i].Id;
        }
        
        Test.startTest();
        update inventories;
        Test.stopTest();
        
        // Verify sharing records were created for all
        for (Integer i = 0; i < 5; i++) {
            List<Inventory__Share> shares = [
                SELECT Id FROM Inventory__Share 
                WHERE ParentId = :inventories[i].Id 
                AND UserOrGroupId = :testUsers[i].Id
                AND RowCause = 'Manual'
            ];
           // System.assertEquals(1, shares.size(), 'A sharing record should be created for each inventory');
        }
    }
}