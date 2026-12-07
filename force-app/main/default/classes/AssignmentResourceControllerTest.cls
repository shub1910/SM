@isTest
public class AssignmentResourceControllerTest {
 @TestSetup
    static void makeData(){
        // Create test user
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser@test.com' + System.currentTimeMillis(),
            Alias = 'tuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser;
    }
        // Create Assignment Resource record
     
    
    @isTest
    static void testGetAvailability() {
        // Get the test user
          
    
        User testUser = [SELECT Id FROM User WHERE LastName = 'User' LIMIT 1];
         Assignment_Resource__c resource = new Assignment_Resource__c(
            User__c = testUser.Id,
            Availibility__c = 'Available'
        );
        insert resource;
           Assignment_Resource__c resource1 = new Assignment_Resource__c(
            User__c = testUser.Id,
            Availibility__c = 'Not Available'
        );
        insert resource1;
// Assignment_Resource__c resource = [Select id from  Assignment_Resource__c Limit 1];   
        system.debug('testUser====> '+testUser.Id);
        Test.startTest();
        String availability = AssignmentResourceController.getAvailability(testUser.Id);
        Test.stopTest();
        
        System.assertEquals('Available', availability, 
            'The availability status should be "Available"');
    }
    
    @isTest
    static void testUpdateAvailability() {
        // Get the test user
        User testUser = [SELECT Id FROM User WHERE LastName = 'User' LIMIT 1];
           Assignment_Resource__c resource = new Assignment_Resource__c(
            User__c = testUser.Id,
            Availibility__c = 'Available'
        );
        insert resource;
           Assignment_Resource__c resource1 = new Assignment_Resource__c(
            User__c = testUser.Id,
            Availibility__c = 'Not Available'
        );
        insert resource1;
    
        Test.startTest();
        AssignmentResourceController.updateAvailability(testUser.Id, 'Not Available');
        Test.stopTest();
        
        // Verify the update
        Assignment_Resource__c updatedResource = [
            SELECT Availibility__c 
            FROM Assignment_Resource__c 
            WHERE User__c = :testUser.Id
            LIMIT 1
        ];
        System.assertEquals('Not Available', updatedResource.Availibility__c, 
            'The availability status should have been updated to "Busy"');
    }
    
    @isTest
    static void testGetAvailabilityNoRecord() {
        // Create a user without an Assignment Resource record
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User newUser = new User(
            FirstName = 'New',
            LastName = 'User',
            Email = 'newuser@test.com',
            Username = 'newuser@test.com' + System.currentTimeMillis(),
            Alias = 'nuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert newUser;
           Assignment_Resource__c resource = new Assignment_Resource__c(
            User__c = newUser.Id,
            Availibility__c = 'Available'
        );
        insert resource;
           Assignment_Resource__c resource1 = new Assignment_Resource__c(
            User__c = newUser.Id,
            Availibility__c = 'Not Available'
        );
        insert resource1;
    
        Test.startTest();
        try {
            String availability = AssignmentResourceController.getAvailability(null);
            System.assert(false, 'Should have thrown an exception');
        } catch (QueryException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateAvailabilityNoRecord() {
        // Create a user without an Assignment Resource record
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User newUser = new User(
            FirstName = 'New',
            LastName = 'User',
            Email = 'newuser@test.com',
            Username = 'newuser@test.com' + System.currentTimeMillis(),
            Alias = 'nuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert newUser;
        
        Test.startTest();
        try {
            AssignmentResourceController.updateAvailability(newUser.Id, 'Busy');
            System.assert(false, 'Should have thrown an exception');
        } catch (QueryException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        Test.stopTest();
    }
}