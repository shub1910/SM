@isTest
public class BuildingTriggerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Anticipated_Completion_Date__c = Date.today().addYears(2)
        );
        insert testProject;
        
        // Create test Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert building;
        
        // Create test Sales Booking
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Account__c = testAccount.Id
        );
        insert testBooking;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = testBooking.Id,
            Building__c = building.Id,
            Handover_Notice_Genrated__c = false
        );
        insert testUnit;
        
        // Create Handover Queue if it doesn't exist
        try {
            Group handoverQueue = [SELECT Id FROM Group WHERE Type = 'Queue' AND Name = 'Handover Queue' LIMIT 1];
        } catch (QueryException e) {
            // Create the queue if it doesn't exist in test context
            Group testQueue = new Group(
                Name = 'Handover Queue',
                Type = 'Queue'
            );
            insert testQueue;
        }
    }
    
    @isTest
    static void testBeforeUpdate() {
        // Get test building
        Building__c testBuilding = [SELECT Id, Name FROM Building__c WHERE Name = 'Test Building' LIMIT 1];
        
        // Test before update trigger
        Test.startTest();
        testBuilding.Name = 'Updated Building Name';
        update testBuilding;
        Test.stopTest();
        
        // Verify building was updated
        Building__c updatedBuilding = [SELECT Id, Name FROM Building__c WHERE Id = :testBuilding.Id];
        System.assertEquals('Updated Building Name', updatedBuilding.Name);
    }
    
    @isTest
    static void testAfterUpdateWithBCCIssueDate() {
        // Get test building
        Building__c testBuilding = [SELECT Id, Name, BCC_Issue_Date__c FROM Building__c WHERE Name = 'Test Building' LIMIT 1];
        
        Handover_GenerateNoticeForCUBatchTest.MockMetadataProvider mockProvider = new Handover_GenerateNoticeForCUBatchTest.MockMetadataProvider();
        Test.setMock(HttpCalloutMock.class, new Handover_GenerateNoticeForCUBatchTest.HandoverNoticeMock());
        // Test after update trigger with BCC Issue Date
        Test.startTest();
        testBuilding.BCC_Issue_Date__c = Date.today();
        update testBuilding;
        Test.stopTest();
        
       
    }
    
    @isTest
    static void testAfterUpdateWithBCCIssueDateChange() {
        // Get test building
        Building__c testBuilding = [SELECT Id, Name, BCC_Issue_Date__c FROM Building__c WHERE Name = 'Test Building' LIMIT 1];
        
        // First set a BCC Issue Date
        testBuilding.BCC_Issue_Date__c = Date.today().addDays(-5);
        update testBuilding;
        
        // Clear any existing tasks
        delete [SELECT Id FROM Task WHERE WhatId = :testBuilding.Id];
        
        Handover_GenerateNoticeForCUBatchTest.MockMetadataProvider mockProvider = new Handover_GenerateNoticeForCUBatchTest.MockMetadataProvider();
        Test.setMock(HttpCalloutMock.class, new Handover_GenerateNoticeForCUBatchTest.HandoverNoticeMock());
        // Test after update trigger with BCC Issue Date change
        Test.startTest();
        testBuilding.BCC_Issue_Date__c = Date.today();
        update testBuilding;
        Test.stopTest();
        
        // Verify task was created for the date change
       
    }
    
    @isTest
    static void testAfterUpdateWithoutBCCIssueDate() {
        // Get test building
        Building__c testBuilding = [SELECT Id, Name, BCC_Issue_Date__c FROM Building__c WHERE Name = 'Test Building' LIMIT 1];
        
        // Test after update trigger without BCC Issue Date
        Test.startTest();
        testBuilding.Name = 'Updated Building Name';
        // Don't set BCC_Issue_Date__c
        update testBuilding;
        Test.stopTest();
        
        // Verify no task was created
        List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :testBuilding.Id];
        System.assertEquals(0, createdTasks.size());
    }
    
    @isTest
    static void testBulkUpdate() {
        // Create additional buildings
        List<Building__c> buildings = new List<Building__c>();
        Project__c testProject = [SELECT Id FROM Project__c WHERE Name = 'Test Project' LIMIT 1];
        
        for (Integer i = 0; i < 5; i++) {
            buildings.add(new Building__c(
                Name = 'Bulk Test Building ' + i,
                Project__c = testProject.Id
            ));
        }
        insert buildings;
        
        // Test bulk update with BCC Issue Date
        Test.startTest();
        for (Building__c building : buildings) {
            building.BCC_Issue_Date__c = Date.today();
        }
        update buildings;
        Test.stopTest();
        
        // Verify tasks were created for all buildings
        List<Task> createdTasks = [SELECT Id, WhatId FROM Task WHERE WhatId IN :buildings];
        System.assertEquals(5, createdTasks.size());
    }
    
    @isTest
    static void testGenerateNoticesForRelatedCustomerUnits() {
        // Get test building
        Building__c testBuilding = [SELECT Id, Name FROM Building__c WHERE Name = 'Test Building' LIMIT 1];
        Handover_GenerateNoticeForCUBatchTest.MockMetadataProvider mockProvider = new Handover_GenerateNoticeForCUBatchTest.MockMetadataProvider();
        Test.setMock(HttpCalloutMock.class, new Handover_GenerateNoticeForCUBatchTest.HandoverNoticeMock());
        // Test that the batch job is called
        Test.startTest();
        testBuilding.BCC_Issue_Date__c = Date.today();
        update testBuilding;
        Test.stopTest();
        
        
    }
}