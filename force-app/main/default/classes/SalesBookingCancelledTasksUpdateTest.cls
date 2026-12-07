@isTest
public class SalesBookingCancelledTasksUpdateTest {

    @testSetup
    static void setupTestData() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        
        User user1 = new User(
            Alias = 'exec1',
            Email = 'salesexec1@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Exec1',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'salesexec1@testorg.com'
        );
        
        
        insert new List<User>{user1};
        
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
       
        
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, true);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        
        
        // Create test Tasks
        Task taskNOC = new Task(
            WhatId = sbList[0].Id,
            Status = 'Open',
            Subject = 'Token Payment Verification by finance team'
        );
       // insert taskNOC;
        
        
    }

    @isTest
    static void testUpdateTasksUponCancelling() {
        user usr=[select id from user where Username='salesexec1@testorg.com'];
        System.runAs(usr){

            Sales_Booking__c  sb = [SELECT Id,Deal_Status__c FROM Sales_Booking__c  LIMIT 1];
    
            sb.Deal_Status__c ='Cancelled';
            update sb;
            
            Task taskNOC = new Task(
                WhatId = sb.Id,
                Status = 'Open',
                Subject = 'Token Payment Verification by finance team'
            );
            insert taskNOC;
         SalesBookingCancelledTasksUpdate.Inputs input = new SalesBookingCancelledTasksUpdate.Inputs();
         input.salesBookingId = sb.Id;
         Test.startTest();
         SalesBookingCancelledTasksUpdate.updateTasksUponCancelling(new List<SalesBookingCancelledTasksUpdate.Inputs>{input});
         Test.stopTest();
 }
    }
}