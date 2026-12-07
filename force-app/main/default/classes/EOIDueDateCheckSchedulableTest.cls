@isTest
public class EOIDueDateCheckSchedulableTest {
  @isTest
    static void testScheduler() {
        // Create test data if needed for the batch job
        // This would depend on what EOIDueDateCheckBatch is processing
        
        Test.startTest();
        
        // Schedule the job
        String jobId = System.schedule('Test EOI Due Date Check Job',
                                     '0 0 23 * * ?',  // Schedule for 11 PM daily
                                     new EOIDueDateCheckSchedulable());
        
        // Verify the scheduled job exists
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered 
                         FROM CronTrigger 
                         WHERE Id = :jobId];
        
        System.assertEquals('0 0 23 * * ?', ct.CronExpression);
        System.assertEquals(0, ct.TimesTriggered);
        
        // This causes the job to execute immediately
        Test.stopTest();
        
        // Verify that the batch job was executed
        // You can verify this by checking AsyncApexJob
        List<AsyncApexJob> jobsAfterTest = [SELECT Id, Status, NumberOfErrors
                                          FROM AsyncApexJob 
                                          WHERE JobType = 'BatchApex'
                                          AND ApexClass.Name = 'EOIDueDateCheckBatch'
                                          LIMIT 1];
        
        System.assertEquals(1, jobsAfterTest.size(), 'Batch job should have been created');
      //  System.assertEquals('Completed', jobsAfterTest[0].Status, 'Batch job should have completed');
        System.assertEquals(0, jobsAfterTest[0].NumberOfErrors, 'Batch job should have completed without errors');
    }
    
    @isTest
    static void testSchedulerWithDifferentBatchSize() {
        Test.startTest();
        
        // Schedule the job with a different schedule
        String jobId = System.schedule('Test EOI Due Date Check Job Different Time',
                                     '0 30 12 * * ?',  // Schedule for 12:30 PM daily
                                     new EOIDueDateCheckSchedulable());
        
        // Verify the scheduled job exists
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered 
                         FROM CronTrigger 
                         WHERE Id = :jobId];
        
        System.assertEquals('0 30 12 * * ?', ct.CronExpression);
        
        Test.stopTest();
        
        // Verify batch execution
        List<AsyncApexJob> jobsAfterTest = [SELECT Id, Status, NumberOfErrors
                                          FROM AsyncApexJob 
                                          WHERE JobType = 'BatchApex'
                                          AND ApexClass.Name = 'EOIDueDateCheckBatch'
                                          ORDER BY CreatedDate DESC
                                          LIMIT 1];
        
        System.assertEquals(1, jobsAfterTest.size(), 'Batch job should have been created');
      //  System.assertEquals('Completed', jobsAfterTest[0].Status, 'Batch job should have completed');
    }
}