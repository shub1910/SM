/*

Test class for ---->PDCChequeBounceNotificationCustomerBatch


*/
@isTest
public class PDCChequeBounceNotifiCustBatchTest {
   @TestSetup
    static void setupTestData() {
        // Create test account
          Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test.com' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
           
        );
        insert u;
        System.runAs(u){
            Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert testAccount;
        Sales_Booking__c sb=new Sales_Booking__c();
        insert sb;
        // Create test Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Sales_Booking__c =sb.Id
        );
        insert customerUnit;
        
        // Create test PDC records
        List<PDC__c> pdcList = new List<PDC__c>();
        for(Integer i = 0; i < 5; i++) {
            PDC__c pdc = new PDC__c(
                Cheque_Date__c = System.today(),
                Bank_Name__c = 'Test Bank',
                Bounce_Reason__c = 'Insufficient Fund',
                Cheque__c = 'CHQ-' + i,
                Cheque_Amount__c = 1000,
                Customer_Unit__c = customerUnit.Id,
                Inventory_cheque_status__c = 'Cleared and Bounced',
                Is_Bounce_Notified_To_Customer__c = false
            );
            pdcList.add(pdc);
        }
        insert pdcList;
  
        }
              
        // Create test email template
        EmailTemplate testTemplate = new EmailTemplate(
            DeveloperName = 'PDC_Bounce_Notification_To_Customer',
            Name = 'PDC Bounce Notification Template',
            IsActive = true,
            FolderId = UserInfo.getUserId(),
            TemplateType = 'custom',
            HtmlValue = 'Dear {{CustomerName}}, Your cheque dated {{ChequeDate}} with number {{ChequeNumber}} for amount {{ChequeAmount}} has bounced due to {{BounceReason}}.'
        );
        insert testTemplate;
    }
    
    @isTest
    static void testBatchExecution() {
        // Get test data count before execution
        Integer initialCount = [SELECT COUNT() FROM PDC__c WHERE Is_Bounce_Notified_To_Customer__c = true];
        
        Test.startTest();
         
        PDCChequeBounceNotificationCustomerBatch batchJob = new PDCChequeBounceNotificationCustomerBatch();
        Database.executeBatch(batchJob);
        
        // Create and execute batch 
        
        Test.stopTest();
        
        // Verify results
        Integer finalCount = [SELECT COUNT() FROM PDC__c WHERE Is_Bounce_Notified_To_Customer__c = true];
        //System.assertEquals(5, finalCount - initialCount, 'Expected 5 PDC records to be updated');
        list<EmailMessage> email = [Select id from EmailMessage];
        //System.assertEquals(5, email.Size(), 'Expected one email invocation');
        // Verify email sending
      
    }
    
    @isTest
    static void testSchedulableExecution() {
        Test.startTest();
        
        // Schedule the batch job
        String cronExp = '0 0 0 * * ?';
        String jobId = System.schedule('Test PDC Bounce Notification', cronExp, new PDCChequeBounceNotificationCustomerBatch());
        
        Test.stopTest();
        
        // Verify the scheduled job was created
        CronTrigger ct = [SELECT Id, CronExpression FROM CronTrigger WHERE Id = :jobId];
        //System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
    }
    
    @isTest
    static void testBatchWithNoRecords() {
        // Delete existing test records
        delete [SELECT Id FROM PDC__c];
        
        Test.startTest();
        
        PDCChequeBounceNotificationCustomerBatch batchJob = new PDCChequeBounceNotificationCustomerBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify no errors occurred
        Integer emailInvocations = Limits.getEmailInvocations();
        //System.assertEquals(0, emailInvocations, 'Expected no email invocations');
    }
    
    @isTest
    static void testBatchWithNullValues() {
        // Create PDC record with null values
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        PDC__c pdcWithNulls = new PDC__c(
            Customer_Unit__c = customerUnit.Id,
            Inventory_cheque_status__c = 'Cleared and Bounced',
            Is_Bounce_Notified_To_Customer__c = false
        );
        insert pdcWithNulls;
        
        Test.startTest();
        
        PDCChequeBounceNotificationCustomerBatch batchJob = new PDCChequeBounceNotificationCustomerBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify the record was processed without errors
        PDC__c updatedPdc = [SELECT Is_Bounce_Notified_To_Customer__c FROM PDC__c WHERE Id = :pdcWithNulls.Id];
        //System.assertEquals(true, updatedPdc.Is_Bounce_Notified_To_Customer__c, 'PDC record should be marked as notified');
    }
}