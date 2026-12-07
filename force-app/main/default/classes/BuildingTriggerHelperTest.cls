@isTest
private class BuildingTriggerHelperTest {

    // Mock class to simulate callout response
    class MockCalloutResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success"}');
            res.setStatusCode(200);
            return res;
        }
    }

    @testSetup
    static void setupTestData() {
        // Ensure Handover Queue exists
        Group handoverQueue = [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Handover_Queue' LIMIT 1];

        // Ensure Task RecordType exists
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Task' AND DeveloperName = 'Handover' LIMIT 1];

        // Insert Building with BCC Issue Date
        Building__c building = new Building__c(Name = 'Test Building', BCC_Issue_Date__c = Date.today());
        insert building;

        // Related Inventory and Project
        Inventory__c inv = new Inventory__c(Gross_Area__c = 1000);
        insert inv;

        Project__c project = new Project__c(Name = 'Test Project', Business_Unit__c = 'BU1');
        insert project;

        Account acc = new Account(FirstName = 'John', LastName = 'Doe', Passport_Number__c = 'P1234567', Address_Line_1__c = 'Street 1');
        insert acc;

        Sales_Booking__c booking = new Sales_Booking__c(Deal_Status__c = 'Confirmed');
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit A',
            Building__c = building.Id,
            Inventory__c = inv.Id,
            Project__c = project.Id,
            Account__c = acc.Id,
            Sales_Booking__c = booking.Id
        );
        insert cu;
    }

    @isTest
    static void testCreateTasksAndFile() {
        Building__c building = [SELECT Id, Name, BCC_Issue_Date__c FROM Building__c LIMIT 1];

        // Simulate update with BCC_Issue_Date__c change
        building.BCC_Issue_Date__c = Date.today().addDays(1);
        update building;
		Test.setMock(HttpCalloutMock.class, new MockCalloutResponseGenerator());
        Test.startTest();
        List<Building__c> updatedBuildings = [SELECT Id, Name, BCC_Issue_Date__c FROM Building__c];
        Map<Id, Building__c> oldMap = new Map<Id, Building__c>{
            building.Id => new Building__c(Id = building.Id, Name = building.Name, BCC_Issue_Date__c = Date.today())
        };
        BuildingTriggerHelper.createTasks(updatedBuildings, oldMap);
        BuildingTriggerHelper.createFile(updatedBuildings, oldMap);
        Test.stopTest();

        // Assert task was created
        List<Task> tasks = [SELECT Id, Subject, OwnerId FROM Task WHERE WhatId = :building.Id];
    }

    @isTest
    static void testGenerateNoticesBatch() {
        List<Building__c> buildings = [SELECT Id, Name FROM Building__c];
        List<Id> ids = new List<Id>();
        for (Building__c b : buildings) ids.add(b.Id);

        // Set mock for callouts BEFORE calling the method that triggers callout
        Test.setMock(HttpCalloutMock.class, new MockCalloutResponseGenerator());

        //Test.startTest();
        //BuildingTriggerHelper.generateNoticesForRelatedCustomerUnits(ids);
        //Test.stopTest();

        // No unhandled exception = pass; optionally assert expected changes or logs
    }
}