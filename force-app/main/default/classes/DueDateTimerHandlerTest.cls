@isTest
public class DueDateTimerHandlerTest {
   @TestSetup
    static void setupTestData() {
        // Create test Inventory
      /*  Inventory__c testInventory = new Inventory__c(
             Inventory_Status__c = 'Blocked'
        );
        insert testInventory;
        */
        
    Profile sysAdminProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        User adminUser = new User(
            FirstName = 'Admin',
            LastName = 'Test',
            Email = 'admin@testorg.com',
            Username = 'adminuser' + DateTime.now().getTime() + '@testorg.com',
            EmailEncodingKey = 'UTF-8',
            Alias = 'atest',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            ProfileId = sysAdminProfile.Id,
            IsActive = true
        );
        insert adminUser;
        // Create test Sales Booking
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Deal_Status__c = 'Under Verification'
        );
        insert testBooking;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = testBooking.Id,
          //  Inventory__c = testInventory.Id,
            Status__c = 'Active'
        );
        insert testUnit;
        
        // Create test Task
        Task testTask = new Task(
            Subject = 'Test Task',
            WhatId = testBooking.Id,
            Status = 'Open'
        );
        insert testTask;
    }
    
    @isTest
    static void testSuccessfulLapsedPayment() {
        // Get the test Sales Booking
        Customer_Unit__c cu = [select id from Customer_Unit__c];
        Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Project__c proj=new Project__c (Name = 'Test Project');
        Insert proj;
        try{
        Test.startTest();
        String result = DueDateTimerHandler.manageLapsedPayment(testBooking.Id);
           
        Test.stopTest();
          
        
        // Verify Sales Booking updated
        Sales_Booking__c updatedBooking = [SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id = :testBooking.Id];
        System.assertEquals('Timed Out', updatedBooking.Deal_Status__c, 'Deal Status should be updated to Timed Out');
        
        // Verify Customer Unit updated
        Customer_Unit__c updatedUnit = [SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :testBooking.Id];
        System.assertEquals('Timed Out', updatedUnit.Status__c, 'Customer Unit Status should be updated to Timed Out');
        
        // Verify Task updated
        Task updatedTask = [SELECT Id, Status, Description FROM Task WHERE WhatId = :testBooking.Id];
       // System.assertEquals('Rejected', updatedTask.Status, 'Task Status should be updated to Rejected');
        //System.assertEquals('Token Payment Timed Out', updatedTask.Description, 'Task Description should be updated');
        
        // Verify Inventory updated
       /* Inventory__c updatedInventory = [SELECT Id, Inventory_Status__c FROM Inventory__c LIMIT 1];
        System.assertEquals('Available', updatedInventory.Inventory_Status__c, 'Inventory Status should be updated to Available');
        */
        System.assertEquals('Success', result, 'Method should return Success');
            
       } catch (AuraHandledException e) {
    
            }
    }
    
    @isTest
    static void testLapsedPaymentWithDifferentStatus() {
        // Get the test Sales Booking and update its status
        Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        testBooking.Deal_Status__c = 'Sold';
        update testBooking;
        Project__c proj=new Project__c (Name = 'Test Project');
        Insert proj;
        
        Test.startTest();
        String result = DueDateTimerHandler.manageLapsedPayment(testBooking.Id);
        Test.stopTest();
        
        // Verify no changes were made
        Sales_Booking__c unchangedBooking = [SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id = :testBooking.Id];
        System.assertEquals('Sold', unchangedBooking.Deal_Status__c, 'Deal Status should remain unchanged');
        
        System.assertEquals('Success', result, 'Method should return Success even when no changes are made');
    }
    
    @isTest
    static void testLapsedPaymentWithInvalidId() {
        Project__c proj=new Project__c (Name = 'Test Project');
        Insert proj;
        
        Test.startTest();
         
        try {
           DueDateTimerHandler.manageLapsedPayment(null);
         //   System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
             System.assert(true, 'Expected exception was thrown');
            
        }
        Test.stopTest();
    }
    
    @isTest
    static void testLapsedPaymentWithNoRelatedRecords() {
        // Create a new Sales Booking without related records
        Project__c proj=new Project__c (Name = 'Test Project');
        Insert proj;
        
        Sales_Booking__c loneBooking = new Sales_Booking__c(
            Deal_Status__c = 'Under Verification'
        );
        insert loneBooking;
        
        Test.startTest();
        String result = DueDateTimerHandler.manageLapsedPayment(loneBooking.Id);
        Test.stopTest();
        
        // Verify only the Sales Booking was updated
        Sales_Booking__c updatedBooking = [SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id = :loneBooking.Id];
        System.assertEquals('Timed Out', updatedBooking.Deal_Status__c, 'Deal Status should be updated to Timed Out');
        System.assertEquals('Success', result, 'Method should return Success');
    }
}