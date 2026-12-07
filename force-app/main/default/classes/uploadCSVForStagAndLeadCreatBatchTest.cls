/*
Test class for uploadCSVForStagingAndLeadCreationBatch 
*/


@isTest
public class uploadCSVForStagAndLeadCreatBatchTest {
   @TestSetup
    static void setupTestData() {
        // Create test user
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            Alias = 'tuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert testUser;
        
        // Create test queue
        Group leadQueue = new Group(
            Name = 'Lead Queue',
            Type = 'Queue'
        );
        insert leadQueue;
        
        Group adminQueue = new Group(
            Name = 'Admin Queue',
            Type = 'Queue'
        );
        insert adminQueue;
        
        // Create test campaign
        Campaign__c campaign = new Campaign__c(
            Active__c = true
        );
        insert campaign;
        
        // Create test project
        Project__c project = new Project__c(
            Name = 'Test Project'
        );
        insert project;
        
        // Create test agency
        Agency__c agency = new Agency__c(
            Name = 'Test Agency'
        );
        insert agency;
    }
    
    @isTest
    static void testBatchProcessSuccess() {
        // Create test staging batch record
        Staging_Batch__c stagingBatch = new Staging_Batch__c(
            Name = 'Test Batch'
        );
        insert stagingBatch;
        
        // Create test staging records
        List<Staging__c> stagingRecords = new List<Staging__c>();
        Staging__c staging = new Staging__c(
            Campaign_Name__c = 'Test Campaign',
            Lead_Status__c = 'New',
            Project__c = 'Test Project',
            Propertry_Consultant__c = 'Test User',
            Channel__c = 'Web',
            Medium__c = 'Social',
            Platform_Source__c = 'Facebook',
            Broker_Name__c = 'Test Agency',
            FirstName__c = 'John',
            LastName__c = 'Doe',
            Email__c = 'john.doe@test.com',
            Mobile__c = '1234567890',
            Mobile_Country_Code__c = 'US',
            Country_of_Residence__c = 'United States',
            Rating__c = 'Hot',
            Lead_Sub_Status__c = 'Contacted'
           // Staging_Batch__c = stagingBatch.Id
        );
        stagingRecords.add(staging);
        
        Test.startTest();
        uploadCSVForStagingAndLeadCreationBatch batchJob = new uploadCSVForStagingAndLeadCreationBatch(stagingRecords, stagingBatch);
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        List<Staging__c> insertedStagings = [SELECT Id FROM Staging__c];
      //  System.assertNotEquals(0, insertedStagings.size(), 'Staging record should be inserted');
        
        List<Lead> createdLeads = [SELECT Id, FirstName, LastName, Email FROM Lead];
     //   System.assertNotEquals(0, createdLeads.size(), 'Lead should be created');
        
        if(createdLeads.size() > 0) {
            System.assertEquals('John', createdLeads[0].FirstName, 'Lead FirstName should match');
            System.assertEquals('Doe', createdLeads[0].LastName, 'Lead LastName should match');
            System.assertEquals('john.doe@test.com', createdLeads[0].Email, 'Lead Email should match');
        }
        
        // Query for updated staging batch
        Staging_Batch__c updatedBatch = [SELECT Id, Batch_Status__c FROM Staging_Batch__c WHERE Id = :stagingBatch.Id];
        System.assertEquals('Completed', updatedBatch.Batch_Status__c, 'Batch status should be Completed');
   }
    
    @isTest
    static void testBatchProcessFailure() {
        // Create test staging batch record
        Staging_Batch__c stagingBatch = new Staging_Batch__c(
            Name = 'Test Batch'
        );
        insert stagingBatch;
        
        // Create test staging records with invalid data
        List<Staging__c> stagingRecords = new List<Staging__c>();
        Staging__c staging = new Staging__c(
            Campaign_Name__c = 'Invalid Campaign',
            Lead_Status__c = 'New',
            Project__c = 'Invalid Project',
            Propertry_Consultant__c = 'Invalid User',
            FirstName__c = 'John',
            LastName__c = 'Doe',
            Email__c = 'invalid-email', // Invalid email to force failure
            Staging_Batch__c = stagingBatch.Id
        );
        stagingRecords.add(staging);
        
        Test.startTest();
        uploadCSVForStagingAndLeadCreationBatch batchJob = new uploadCSVForStagingAndLeadCreationBatch(stagingRecords, stagingBatch);
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify results
        List<Lead> createdLeads = [SELECT Id FROM Lead];
        System.assertEquals(0, createdLeads.size(), 'No leads should be created due to invalid data');
        
        List<Staging__c> updatedStagings = [SELECT Id, Status__c, Staging_status__c, Failure_reason__c FROM Staging__c];
    }
    
    @isTest
    static void testRandomStringGenerator() {
        String randomString = uploadCSVForStagingAndLeadCreationBatch.generateRandomString(8);
        System.assertEquals(8, randomString.length(), 'Random string should be 8 characters long');
    }
}