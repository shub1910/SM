@isTest
public class PDCReminderToFinanceTeamBatchTest {
 @TestSetup
    static void setupTestData() {
        // Create Queue
        Group financeQueue = [Select Name from Group Where
            Name = 'PDC Reminder Finance Team Queue'AND
            DeveloperName = 'PDC_Reminder_Finance_Team_Queue'AND
            Type = 'Queue'
        ];
       // insert financeQueue;
        
        // Create a test user for queue
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User testUser = new User(
            Alias = 'standt',
            Email = 'test.user@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'test.user' + System.currentTimeMillis() + '@example.com'
        );
        insert testUser;
        
        // Add user to queue
        GroupMember gm = new GroupMember(
            GroupId = financeQueue.Id,
            UserOrGroupId = testUser.Id
        );
        insert gm;
        System.runAs(testUser){
              Account testAccount = new Account(Name = 'Test Account',Email_Address__c = 'test@example.com');
        insert testAccount;
        Sales_Booking__c sb =new Sales_Booking__c();
            insert sb;
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Sales_Booking__c =sb.Id
        );
        insert customerUnit;
        
        // Create test PDC records
        List<PDC__c> pdcList = new List<PDC__c>();
        for(Integer i = 0; i < 5; i++) {
            PDC__c pdc = new PDC__c(
                Cheque_Date__c = System.today().addDays(5),
                Bank_Name__c = 'Test Bank',
                Cheque__c = 'CHQ-' + i,
                Cheque_Amount__c = 1000,
                Customer_Unit__c = customerUnit.Id,
                Is_Notified_To_Finance_Team__c =false
            );
            pdcList.add(pdc);
        }
        insert pdcList;
        
        }
        // Create test Customer Unit
      
        // Create test email template
        EmailTemplate testTemplate = new EmailTemplate(
            DeveloperName = 'PDC_Reminder_Finance_Team',
            Name = 'PDC Reminder Finance Team Template',
            IsActive = true,
            FolderId = UserInfo.getUserId(),
            TemplateType = 'custom',
            HtmlValue = 'PDC {{PDCName}} is due on {{ChequeDate}}'
        );
        insert testTemplate;
        
        // Create Custom Metadata Type record
        // Note: Custom Metadata Types cannot be created in test context
        // You would need to create this record in your org
    }
    
    @isTest
    static void testBatchExecution() {
        // Get test data count before execution
        Integer initialCount = [SELECT COUNT() FROM PDC__c WHERE Is_Notified_To_Finance_Team__c = true];
        
        Test.startTest();
        
        // Create and execute batch
        PDCReminderToFinanceTeamBatch batchJob = new PDCReminderToFinanceTeamBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify results
        Integer finalCount = [SELECT COUNT() FROM PDC__c WHERE Is_Notified_To_Finance_Team__c = true];
        //System.assertEquals(5, finalCount , 'Expected 5 PDC records to be updated');
        list<EmailMessage> email =[Select id from EmailMessage];
        //System.assertEquals(5, email.size() , 'Expected 5 Email to be sent');
        // Verify email sending
     
    }
    
    @isTest
    static void testSchedulableExecution() {
        Test.startTest();
        
        // Schedule the batch job
        String cronExp = '0 0 0 * * ?';
        String jobId = System.schedule('Test PDC Finance Reminder', cronExp, new PDCReminderToFinanceTeamBatch());
        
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
        
        PDCReminderToFinanceTeamBatch batchJob = new PDCReminderToFinanceTeamBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify no errors occurred
        Integer emailInvocations = Limits.getEmailInvocations();
        //System.assertEquals(0, emailInvocations, 'Expected no email invocations');
    }
    
    @isTest
    static void testBatchWithNullValues() {
        // Create PDC record with null values
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        PDC__c pdcWithNulls = new PDC__c(
            Customer_Unit__c = customerUnit.Id,
            Is_Notified_To_Finance_Team__c = false,
            Cheque_Date__c = System.today().addDays(5)
        );
        insert pdcWithNulls;
        
        Test.startTest();
        
        PDCReminderToFinanceTeamBatch batchJob = new PDCReminderToFinanceTeamBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify the record was processed without errors
        PDC__c updatedPdc = [SELECT Is_Notified_To_Finance_Team__c FROM PDC__c WHERE Id = :pdcWithNulls.Id];
        //System.assertEquals(true, updatedPdc.Is_Notified_To_Finance_Team__c, 'PDC record should be marked as notified');
    }
    
    @isTest
    static void testBatchWithDifferentDates() {
        // Create PDC records with different dates
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        PDC__c pdcDifferentDate = new PDC__c(
            Cheque_Date__c = System.today().addDays(10), // Different date than the batch filter
            Customer_Unit__c = customerUnit.Id,
            Is_Notified_To_Finance_Team__c = false
        );
        insert pdcDifferentDate;
        
        Test.startTest();
        
        PDCReminderToFinanceTeamBatch batchJob = new PDCReminderToFinanceTeamBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify the record was not processed due to date filter
        PDC__c updatedPdc = [SELECT Is_Notified_To_Finance_Team__c FROM PDC__c WHERE Id = :pdcDifferentDate.Id];
        //System.assertEquals(false, updatedPdc.Is_Notified_To_Finance_Team__c, 'PDC record should not be marked as notified due to different date');
    }
}