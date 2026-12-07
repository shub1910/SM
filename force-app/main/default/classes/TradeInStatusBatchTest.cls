@isTest
public class TradeInStatusBatchTest {
	@TestSetup
    static void setupTestData() {
        // Create test Trade_in__c records
        List<Trade_in__c> tradeIns = new List<Trade_in__c>();
        
        // Create records that should be cancelled (older than 7 days)
        for(Integer i = 0; i < 5; i++) {
            Trade_in__c oldTradeIn = new Trade_in__c(
                Status__c = 'New'
            );
            tradeIns.add(oldTradeIn);
        }
        
        // Create records that should not be cancelled (newer than 7 days)
        for(Integer i = 0; i < 5; i++) {
            Trade_in__c newTradeIn = new Trade_in__c(
                Status__c = 'New'
            );
            tradeIns.add(newTradeIn);
        }
        
        insert tradeIns;
        
        // Update the CreatedDate for old records to be 8 days ago
        List<Trade_in__c> oldRecords = [SELECT Id FROM Trade_in__c LIMIT 5];
        Test.setCreatedDate(oldRecords[0].Id, DateTime.now().addDays(-8));
        Test.setCreatedDate(oldRecords[1].Id, DateTime.now().addDays(-8));
        Test.setCreatedDate(oldRecords[2].Id, DateTime.now().addDays(-8));
        Test.setCreatedDate(oldRecords[3].Id, DateTime.now().addDays(-8));
        Test.setCreatedDate(oldRecords[4].Id, DateTime.now().addDays(-8));
    }
    
    @isTest
    static void testBatchExecution() {
        // Get initial count of non-cancelled records older than 7 days
        Integer initialCount = [
            SELECT COUNT() 
            FROM Trade_in__c 
            WHERE CreatedDate <= :Date.today().addDays(-7) 
            AND Status__c != 'Cancelled'
        ];
        
        Test.startTest();
        TradeInStatusBatch batch = new TradeInStatusBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();
        
        // Verify that old records were cancelled
        Integer finalCount = [
            SELECT COUNT() 
            FROM Trade_in__c 
            WHERE CreatedDate <= :Date.today().addDays(-7) 
            AND Status__c != 'Cancelled'
        ];
        
        System.assertEquals(0, finalCount, 'All old trade-in records should be cancelled');
        
        // Verify that newer records were not cancelled
        Integer activeNewRecords = [
            SELECT COUNT() 
            FROM Trade_in__c 
            WHERE CreatedDate > :Date.today().addDays(-7) 
            AND Status__c != 'Cancelled'
        ];
        
        System.assertEquals(5, activeNewRecords, 'New trade-in records should not be cancelled');
    }
    
    @isTest
    static void testSchedulableExecution() {
        // Schedule the job
        Test.startTest();
        String jobName = 'Test Trade-In Status Update Job';
        String cronExp = '0 0 0 * * ?';  // Midnight every day
        
        TradeInStatusBatch scheduledBatch = new TradeInStatusBatch();
        String jobId = System.schedule(jobName, cronExp, scheduledBatch);
        
        // Get the scheduled job
        CronTrigger ct = [
            SELECT Id, CronExpression, TimesTriggered, NextFireTime
            FROM CronTrigger 
            WHERE Id = :jobId
        ];
        
        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
        System.assertEquals(0, ct.TimesTriggered, 'Job should not have run yet');
        
        Test.stopTest();
    }
    
    @isTest
    static void testBatchWithNoRecords() {
        // Delete all test data
        delete [SELECT Id FROM Trade_in__c];
        
        Test.startTest();
        TradeInStatusBatch batch = new TradeInStatusBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();
        
        // Verify no errors occurred
        List<AsyncApexJob> jobsAfterBatch = [
            SELECT Id, Status, NumberOfErrors 
            FROM AsyncApexJob 
            WHERE ApexClass.Name = 'TradeInStatusBatch'
            ORDER BY CreatedDate DESC 
            LIMIT 1
        ];
        
        System.assertEquals(0, jobsAfterBatch[0].NumberOfErrors, 'Batch should complete without errors');
    }
    
    @isTest
    static void testBatchWithSingleRecord() {
        // Delete all test data and create single record
        delete [SELECT Id FROM Trade_in__c];
        
        Trade_in__c singleTradeIn = new Trade_in__c(
            Status__c = 'New'
        );
        insert singleTradeIn;
        
        // Set created date to 8 days ago
        Test.setCreatedDate(singleTradeIn.Id, DateTime.now().addDays(-8));
        
        Test.startTest();
        TradeInStatusBatch batch = new TradeInStatusBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();
        
        // Verify the record was updated
        Trade_in__c updatedTradeIn = [
            SELECT Status__c 
            FROM Trade_in__c 
            WHERE Id = :singleTradeIn.Id
        ];
        
        System.assertEquals('Cancelled', updatedTradeIn.Status__c, 'Single record should be cancelled');
    }
}