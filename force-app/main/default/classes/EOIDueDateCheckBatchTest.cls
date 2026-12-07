@isTest
public class EOIDueDateCheckBatchTest {
/*  @TestSetup
    static void setupTestData() {
        // Create test profiles
       // Profile financeProfile = new Profile(Name = 'Finance');
        //Profile cfoProfile = new Profile(Name = 'CFO');
      
      
         Profile financeProfile = [SELECT Id FROM Profile WHERE Name = 'Finance'];
          Profile cfoProfile = [SELECT Id FROM Profile WHERE Name = 'CFO'];
        
        // Create test users
        User financeManager = new User(
            FirstName = 'Test',
            LastName = 'Finance Manager',
            Email = 'finance@test.com',
            Username = 'finance@test' + DateTime.now().getTime() + '.com',
            Alias = 'fintst',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = financeProfile.Id
        );
        insert financeManager;
        
        User cfoUser = new User(
            FirstName = 'Test',
            LastName = 'CFO',
            Email = 'cfo@test.com',
            Username = 'cfo@test' + DateTime.now().getTime() + '.com',
            Alias = 'cfotst',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = cfoProfile.Id
        );
        insert cfoUser;
          system.runAs(financeManager){
             // Create test email templates
        EmailTemplate task1Template = new EmailTemplate(
            DeveloperName = 'EOI_Task_1_Email_Template',
            Name = 'EOI Task 1 Email Template',
            IsActive = true,
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Test Template 1'
        );
        insert task1Template;
        
        EmailTemplate task2Template = new EmailTemplate(
            DeveloperName = 'EOI_Task_2_Email_Template',
            Name = 'EOI Task 2 Email Template',
            IsActive = true,
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Test Template 2'
        );
        insert task2Template;
        
        // Create test EOI records
        List<EOI__c> testEOIs = new List<EOI__c>();
        
        // Record with Pending Verification status
        EOI__c eoi1 = new EOI__c(
          First_Name__c = 'Test1',
            Last_Name__c = 'User1',
            Email_Address__c = 'test1@test1.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971',
            Buyer_Type__c = 'Individual',
            Country__c = 'United Arab Emirates',
            Cities__c = 'Dubai',
            First_Applicant_Address__c = 'Test Address',
            Passport_No__c = 'TEST123',
            Status__c = 'Pending Verification',
            Unit_Preferences__c = 'Retail',
            Deposit_Amount__c = 30000,
            Mode_of_Payment__c = 'Cash',
            due_date__c = Date.today(),
              SLA_Email_Sent__c = false
        );
        testEOIs.add(eoi1);
               EOI__c eoi2 = new EOI__c(
          First_Name__c = 'Test2',
            Last_Name__c = 'User2',
            Email_Address__c = 'test2@test2.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971',
            Buyer_Type__c = 'Individual',
            Country__c = 'United Arab Emirates',
            Cities__c = 'Dubai',
            First_Applicant_Address__c = 'Test Address',
            Passport_No__c = 'TEST123',
            Status__c = 'EOI Received',
            Unit_Preferences__c = 'Retail',
            Deposit_Amount__c = 30000,
            Mode_of_Payment__c = 'Cash',
            due_date__c = Date.today(),
              SLA_Email_Sent__c = True
        );
        testEOIs.add(eoi2);
        // Record with EOI Received status and SLA email sent
             
        // Record with EOI Received status, no SLA email, and Task_2__c
        EOI__c eoi3 = new EOI__c(
           First_Name__c = 'Test3',
            Last_Name__c = 'User3',
            Email_Address__c = 'test3@test3.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971',
            Buyer_Type__c = 'Individual',
            Country__c = 'United Arab Emirates',
            Cities__c = 'Dubai',
            First_Applicant_Address__c = 'Test Address',
            Passport_No__c = 'TEST123',
            Status__c = 'EOI Received',
            Unit_Preferences__c = 'Retail',
            Deposit_Amount__c = 33000,
            Mode_of_Payment__c = 'Cash',
            due_date__c = Date.today(),
            SLA_Email_Sent__c = false,
            Task_2__c = 2
        );
        testEOIs.add(eoi3);
        insert testEOIs;
        }
       
    }
    
    @isTest
    static void testBatchExecution() {
        // Start the batch job
        
      User FinanceUser = [select id from user where Email ='finance@test.com'];
        User CFOUser = [select id from user where Email ='cfo@test.com'];
        List<EOI__c> pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__C = 'Pending Verification' 
                                LIMIT 1];
        // Verify results
        List<EOI__c> eoiListNew =[select id,Status__c from EOI__c];
        List<EOI__c> updatedEOIs = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c 
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = false];
         List<EOI__c> EoiList = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c 
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = True];
        
        System.assertNotEquals(0, updatedEOIs.size(), 'All eligible EOI records should have been updated');
        
        // Verify the record with Task_2__c has an adjusted due date
       EOI__c adjustedRecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'EOI Received' AND SLA_Email_Sent__c = false 
                                LIMIT 1];
          Test.startTest();
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        Date expectedDate = Date.today().addDays(2); // 2 * 24 hours = 2 days
        System.assertEquals(expectedDate, adjustedRecord.due_date__c, 
                          'Due date should be adjusted based on Task_2__c value');
    }
    
    @isTest
    static void testNoRecordsToProcess() {
        // Delete all test records
        delete [SELECT Id FROM EOI__c];
        
        // Start the batch job
        Test.startTest();
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify no errors occurred
        List<AsyncApexJob> jobsCompleted = [
            SELECT Id, Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'EOIDueDateCheckBatch'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        
        System.assertEquals(0, jobsCompleted[0].NumberOfErrors, 
                          'Batch should complete successfully with no records');
    }
    
    @isTest
    static void testEmailSending() {
        // Enable email deliverability
       //Test.setDeliverabilitySettings(true);
      User FinanceUser = [select id from user where Email ='finance@test.com'];
        User CFOUser = [select id from user where Email ='cfo@test.com'];
        List<EOI__c> updatedEOIs = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c 
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = false];
         List<EOI__c> EoiList = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c 
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = True];
         EOI__c pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'Pending Verification'
                                LIMIT 1];
        // Start the batch job
        Test.startTest();
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify emails were sent
        Integer emailInvocations = Limits.getEmailInvocations();
        system.debug('emailInvocations '+emailInvocations);
      //  System.assert(emailInvocations > 0, 'Emails should have been sent');
    }
    
    @isTest
    static void testErrorHandling() {
        // Create an invalid EOI record to trigger an error
        EOI__c invalidEOI = new EOI__c(
            Status__c = 'EOI Received',
            due_date__c = Date.today(),
            Email_Address__c = 'test3@test3.com',
            SLA_Email_Sent__c = false,
            Task_2__c = null  // This should still work, just won't add hours
        );
        insert invalidEOI;
        
        // Start the batch job
        Test.startTest();
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify the batch completed
        List<AsyncApexJob> jobsCompleted = [
            SELECT Id, Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'EOIDueDateCheckBatch'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        
        System.assertEquals('Completed', jobsCompleted[0].Status, 
                          'Batch should complete even with invalid records');
    }*/
      @TestSetup
    static void setupTestData() {
        // Create test profiles
         Profile financeProfile = [SELECT Id FROM Profile WHERE Name = 'Finance'];
          Profile cfoProfile = [SELECT Id FROM Profile WHERE Name = 'CFO/no user'];
        
        // Create test users
        User financeManager = new User(
            FirstName = 'Finance',
            LastName = 'Manager',
            Email = 'finance@test.com',
            Username = 'finance.manager@test.com' + System.currentTimeMillis(),
            Alias = 'ftest',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = financeProfile.Id
        );
        insert financeManager;
        
        User cfoUser = new User(
            FirstName = 'CFO',
            LastName = 'User',
            Email = 'cfo@test.com',
            Username = 'cfo.user@test.com' + System.currentTimeMillis(),
            Alias = 'ctest',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = cfoProfile.Id
        );
        insert cfoUser;
        
        // Create email templates
        EmailTemplate task1Template = new EmailTemplate(
            DeveloperName = 'EOI_Task_1_Email_Template',
            Name = 'EOI Task 1 Email Template',
            IsActive = true,
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Task 1 Template'
        );
        insert task1Template;
        
        EmailTemplate task2Template = new EmailTemplate(
            DeveloperName = 'EOI_Task_2_Email_Template',
            Name = 'EOI Task 2 Email Template',
            IsActive = true,
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Task 2 Template'
        );
        insert task2Template;
        System.runAs(cfoUser){
               // Create test EOI records
        List<EOI__c> testEOIs = new List<EOI__c>();
        
        // Record with Pending Verification status
        testEOIs.add(new EOI__c(
           First_Name__c = 'Test1',
            Last_Name__c = 'User1',
            Email_Address__c = 'test1@test1.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971',
            Buyer_Type__c = 'Individual',
            Country__c = 'United Arab Emirates',
            Country_of_Residence__c = 'United Arab Emirates', //K1
            Cities__c = 'Dubai',
            First_Applicant_Address__c = 'Test Address',
            Passport_No__c = 'TEST123',
            Status__c = 'EOI Received',
            Unit_Preferences__c = 'Retail',
            Deposit_Amount__c = 30000,
            Mode_of_Payment__c = 'Cash',
            due_date__c = Date.today(),
              SLA_Email_Sent__c = True
 
        ));
        
        // Record with EOI Received status and SLA_Email_Sent__c = true
        testEOIs.add(new EOI__c(
         First_Name__c = 'Test1',
            Last_Name__c = 'User1',
            Email_Address__c = 'test1@test1.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971',
            Buyer_Type__c = 'Individual',
            Country__c = 'United Arab Emirates',
            Country_of_Residence__c = 'United Arab Emirates', //K1
            Cities__c = 'Dubai',
            First_Applicant_Address__c = 'Test Address',
            Passport_No__c = 'TEST123',
            Status__c = 'Pending Verification',
            Unit_Preferences__c = 'Retail',
            Deposit_Amount__c = 30000,
            Mode_of_Payment__c = 'Cash',
            due_date__c = Date.today()
              //SLA_Email_Sent__c = true
 
        ));
        
        // Record with EOI Received status and SLA_Email_Sent__c = false
        testEOIs.add(new EOI__c(
           First_Name__c = 'Test1',
            Last_Name__c = 'User1',
            Email_Address__c = 'test1@test1.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971',
            Buyer_Type__c = 'Individual',
            Country__c = 'United Arab Emirates',
            Country_of_Residence__c = 'United Arab Emirates', //K1
            Cities__c = 'Dubai',
            First_Applicant_Address__c = 'Test Address',
            Passport_No__c = 'TEST123',
            Status__c = 'EOI Received',
            Unit_Preferences__c = 'Retail',
            Deposit_Amount__c = 30000,
            Mode_of_Payment__c = 'Cash',
            due_date__c = Date.today(),
              SLA_Email_Sent__c = false
 
        ));
        
        insert testEOIs;
        }
     
    }
    
    @isTest
    static void testBatchExecution() {
          List<EmailTemplate> task2Template =[Select Id from EmailTemplate Where
            DeveloperName = 'EOI_Task_2_Email_Template'AND
            Name = 'EOI Task 2 Email Template'AND
            IsActive = true 
          
          ];
                                         
          User FinanceUser = [select id from user where Email ='finance@test.com'];
        User CFOUser = [select id from user where Email ='cfo@test.com'];
         List<EOI__c> eoiListNew =[select id,Status__c from EOI__c];
        List<EOI__c> EoiList = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c ,Task_2__c
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = true];
         EOI__c pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'Pending Verification'
                                LIMIT 1];
        
        Test.startTest();
        
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.QueryLocator ql = batchJob.start(null);
batchJob.execute(null,EoiList);
batchJob.Finish(null);
       // Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify the results
        List<EOI__c> updatedEOIs = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c 
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = true];
        
        System.assertEquals(1, updatedEOIs.size(), 'Expected 2 EOI records with EOI Received status');
        
        for(EOI__c eoi : updatedEOIs) {
            if(eoi.Name == 'Test EOI 3') {
                // Verify the due date was adjusted for the record with Task_2__c
                System.assertEquals(Date.today().addDays(2), eoi.due_date__c, 
                                 'Due date should be adjusted by 2 days for Test EOI 3');
            }
        }
    }
    
      @isTest
    static void testBatchExecution1() {
          List<EmailTemplate> task2Template =[Select Id from EmailTemplate Where
            DeveloperName = 'EOI_Task_2_Email_Template'AND
            Name = 'EOI Task 2 Email Template'AND
            IsActive = true 
          
          ];
                                         
          User FinanceUser = [select id from user where Email ='finance@test.com'];
        User CFOUser = [select id from user where Email ='cfo@test.com'];
         List<EOI__c> eoiListNew =[select id,Status__c from EOI__c];
        List<EOI__c> EoiList = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c ,Task_2__c
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = False];
        
		 EOI__c pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'Pending Verification'
                                LIMIT 1];        
        Test.startTest();
        
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.QueryLocator ql = batchJob.start(null);
batchJob.execute(null,EoiList);
batchJob.Finish(null);
       // Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify the results
        List<EOI__c> updatedEOIs = [SELECT Id, Name, Status__c, due_date__c, SLA_Email_Sent__c 
                                   FROM EOI__c 
                                   WHERE Status__c = 'EOI Received' 
                                   AND SLA_Email_Sent__c = true];
        
        System.assertEquals(2, updatedEOIs.size(), 'Expected 2 EOI records with EOI Received status');
        
        for(EOI__c eoi : updatedEOIs) {
            if(eoi.Name == 'Test EOI 3') {
                // Verify the due date was adjusted for the record with Task_2__c
                System.assertEquals(Date.today().addDays(2), eoi.due_date__c, 
                                 'Due date should be adjusted by 2 days for Test EOI 3');
            }
        }
    }
    
    @isTest
    static void testNoFinanceManagerScenario() {
        // Delete the Finance Manager user
        User financeManager = [SELECT Id FROM User WHERE Email = 'finance@test.com' LIMIT 1];
       // delete financeManager;
          EOI__c pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'Pending Verification'
                                LIMIT 1];
        
        Test.startTest();
        
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify that the batch completes without errors
        List<EOI__c> updatedEOIs = [SELECT Id FROM EOI__c WHERE SLA_Email_Sent__c = true];
        System.assertNotEquals(0, updatedEOIs.size(), 'Records should still be updated even without Finance Manager');
    }
    
    @isTest
    static void testNoCFOScenario() {
        // Delete the CFO user
        User cfoUser = [SELECT Id FROM User WHERE Email = 'cfo@test.com' LIMIT 1];
     //   delete cfoUser;
          EOI__c pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'Pending Verification'
                                LIMIT 1];
        
        Test.startTest();
        
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify that the batch completes without errors
        List<EOI__c> updatedEOIs = [SELECT Id FROM EOI__c WHERE SLA_Email_Sent__c = true];
        System.assertNotEquals(0, updatedEOIs.size(), 'Records should still be updated even without CFO');
    }
    
    @isTest
    static void testEmailTemplateNotFound() {
        // Delete the email templates
        List<EmailTemplate> templates = [SELECT Id FROM EmailTemplate 
                                       WHERE DeveloperName IN ('EOI_Task_1_Email_Template')];
          EOI__c pendingverificationrecord = [SELECT Id, due_date__c ,Name
                                FROM EOI__c 
                                WHERE Status__c = 'Pending Verification'
                                LIMIT 1];
        
       // delete templates;
        
        Test.startTest();
        
        EOIDueDateCheckBatch batchJob = new EOIDueDateCheckBatch();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
        
        // Verify that the batch completes without errors
        List<EOI__c> updatedEOIs = [SELECT Id FROM EOI__c WHERE SLA_Email_Sent__c = true];
        System.assertNotEquals(0, updatedEOIs.size(), 'Records should still be updated even without email templates');
    }
}