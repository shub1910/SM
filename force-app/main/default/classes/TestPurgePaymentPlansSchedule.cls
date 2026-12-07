@isTest
private class TestPurgePaymentPlansSchedule {
    
    @isTest
    static void testPurgePaymentPlans() {
        // Create test Sales Offer record
        Sales_Offer__c salesOffer = new Sales_Offer__c();
        insert salesOffer;
        
        // Create Selected Payment Plan record linked to Sales Offer
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(Sales_Offer__c = salesOffer.Id);
        insert paymentPlan;
        
        // Create Payment Line Item record linked to Payment Plan
        Payment_Line_Item__c lineItem = new Payment_Line_Item__c(Selected_Payment_Plan__c = paymentPlan.Id);
        insert lineItem;
        
        Test.startTest();
        
        // Run the scheduled job manually
        PurgePaymentPlansSchedule job = new PurgePaymentPlansSchedule();
        job.execute(null);
        
        Test.stopTest();
        
        // Verify that records are deleted
        System.assertEquals(0, [SELECT Count() FROM Payment_Line_Item__c WHERE Id = :lineItem.Id], 'Line Item should be deleted');
        System.assertEquals(0, [SELECT Count() FROM Selected_Payment_Plan__c WHERE Id = :paymentPlan.Id], 'Payment Plan should be deleted');
    }
    
    @isTest
    static void testScheduleJob() {
        Test.startTest();
        // Schedule the job
        PurgePaymentPlansSchedule.scheduleJob();
        Test.stopTest();
        
        // Assert the job got scheduled - use the EXACT same name as in your scheduleJob method
        List<CronTrigger> jobs = [SELECT Id, CronExpression, TimesTriggered, NextFireTime 
                                  FROM CronTrigger 
                                  WHERE CronJobDetail.Name = 'Purge Payment Plans Batch Daily'];
        System.assertEquals(1, jobs.size(), 'Scheduled job should exist');
    }
}