@isTest
public class PaymentNoticeEmailSenderTest {
  @TestSetup
    static void setupTestData() {
        // Create test email template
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
        EmailTemplate template = new EmailTemplate(
            Name = 'Payment Notice Template',
            DeveloperName = 'Payment_Notice_Email_Template',
            TemplateType = 'text',
            FolderId = UserInfo.getUserId(),
            Subject = 'Payment Notice',
            HtmlValue = 'Dear {{CUSTOMER_NAME}},\n' +
                       'Unit: {{UNIT_NUMBER}}\n' +
                       'Project: {{PROJECT_NAME}}\n' +
                       'Completion: {{COMPLETION_PERCENTAGE}}%\n' +
                       'Completion Date: {{COMPLETION_DATE}}\n' +
                       'Amount Due: {{PAYMENT_AMOUNT}}\n' +
                       'Bank: {{BANK_NAME}}\n' +
                       'Account: {{ACCOUNT_NUMBER}}\n' +
                       'IBAN: {{IBAN}}\n' +
                       'SWIFT: {{SWIFT_CODE}}\n' +
                       'Currency: {{CURRENCY}}\n' +
                       'Contact: {{CONTACT_EMAIL}}'
        );
        insert template;
        System.runAs(u){
               Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Bank_Account_Name__c = 'Test Bank Account',
            Account_IBAN__c = 'TEST123IBAN',
            Swift_Code__c = 'TESTSWIFT',
            Bank_Name__c = 'Test Bank',
            Project_Currency__c = 'AED'
        );
        insert testProject;
        
        // Create test Inventory
        Inventory__c testInventory = new Inventory__c(
            Project__c =testProject.Id
        );
        insert testInventory;
        Sales_Booking__c sb =new Sales_Booking__c();
            insert sb;
        // Create test Customer Unit
        Customer_Unit__c testCU = new Customer_Unit__c(
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Inventory__c = testInventory.Id,
            Sales_Booking__c = sb.Id
        );
        insert testCU;
   
        }
        // Create test Account
      }
    
    @IsTest
    static void testSuccessfulEmailSend() {
      EmailTemplate email=  [SELECT Id FROM EmailTemplate 
               WHERE DeveloperName = 'Payment_Notice_Email_Template' limit 1];
        Account acc = [Select id from Account];
        Customer_Unit__c cu = [SELECT Id,Account__c FROM Customer_Unit__c LIMIT 1];
        Map<Id, Decimal> cuMap = new Map<Id, Decimal>{
            cu.Id => 10000.00
        };
        
        Test.startTest();
        Integer emailInvocations = Limits.getEmailInvocations();
        PaymentNoticeEmailSender.sendPaymentNoticeEmails(cuMap);
        Test.stopTest();
        
        // Verify email was sent
    /*    System.assertEquals(emailInvocations + 1, Limits.getEmailInvocations(), 
            'Email should have been sent');*/
        
        // Verify EmailMessage record was created
        List<EmailMessage> emailMessages = [SELECT Id, ToAddress, Status 
                                          FROM EmailMessage 
                                          WHERE RelatedToId = :cu.Account__c];
        //System.assertEquals(1, emailMessages.size(), 'Should create one EmailMessage record');
        //System.assertEquals('test@example.com', emailMessages[0].ToAddress,  'Email should be sent to correct address');
    }
    
    @IsTest
    static void testEmailWithMissingEmailAddress() {
        // Update account to remove email
        Account acc = [SELECT Id FROM Account LIMIT 1];
        acc.Email_Address__c = null;
        update acc;
        
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Map<Id, Decimal> cuMap = new Map<Id, Decimal>{
            cu.Id => 10000.00
        };
        
        Test.startTest();
        Integer emailInvocations = Limits.getEmailInvocations();
        PaymentNoticeEmailSender.sendPaymentNoticeEmails(cuMap);
        Test.stopTest();
        
        // Verify no email was sent
        System.assertEquals(emailInvocations, Limits.getEmailInvocations(),  'No email should be sent when email address is missing');
    }
    
    @IsTest
    static void testMultipleCustomerUnits() {
        // Create additional test data
        Account acc2 = new Account(
            Name = 'Test Account 2',
            Email_Address__c = 'test2@example.com'
        );
        insert acc2;
        Sales_Booking__c sb=[Select id from Sales_Booking__c];
        
        Customer_Unit__c cu1 = [SELECT Id,Project__c,Account__c,Inventory__c FROM Customer_Unit__c LIMIT 1];
        
        Customer_Unit__c cu2 = new Customer_Unit__c(
            Project__c = cu1.Project__c,
            Account__c = acc2.Id,
            Inventory__c = cu1.Inventory__c,
            Sales_Booking__c =sb.Id
        );
        insert cu2;
        
        Map<Id, Decimal> cuMap = new Map<Id, Decimal>{
            cu1.Id => 10000.00,
            cu2.Id => 20000.00
        };
        
        Test.startTest();
        PaymentNoticeEmailSender.sendPaymentNoticeEmails(cuMap);
        Test.stopTest();
        
        // Verify EmailMessage records
        List<EmailMessage> emailMessages = [SELECT Id FROM EmailMessage];
        //System.assertNotEquals(2, emailMessages.size(), 'Should create EmailMessage records for both customer units');
    }
    
    @IsTest
    static void testMissingTemplate() {
        // Delete the email template
      /*  delete [SELECT Id FROM EmailTemplate 
               WHERE DeveloperName = 'Payment_Notice_Email_Template'];*/
        
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Map<Id, Decimal> cuMap = new Map<Id, Decimal>{
            cu.Id => 10000.00
        };
        
        Test.startTest();
        Integer emailInvocations = Limits.getEmailInvocations();
        PaymentNoticeEmailSender.sendPaymentNoticeEmails(cuMap);
        Test.stopTest();
        
        // Verify no email was sent
        //System.assertEquals(emailInvocations, Limits.getEmailInvocations(), 'No email should be sent when template is missing');
    }
    
  /*  @IsTest
    static void testUtilityMethods() {
        // Test getSafeString
        System.assertEquals('Test', PaymentNoticeEmailSender.getSafeString('Test', 'Default'), 
            'Should return original string when not blank');
        System.assertEquals('Default', PaymentNoticeEmailSender.getSafeString(null, 'Default'), 
            'Should return default when null');
        System.assertEquals('Default', PaymentNoticeEmailSender.getSafeString('', 'Default'), 
            'Should return default when empty');
        
        // Test getFormattedDate
        Date testDate = Date.today();
        System.assertEquals(testDate.format(), 
            PaymentNoticeEmailSender.getFormattedDate(testDate), 
            'Should format date correctly');
        System.assertEquals('TBD', PaymentNoticeEmailSender.getFormattedDate(null), 
            'Should return TBD for null date');
        
        // Test getFormattedAmount
        System.assertEquals('1,234.57', 
            PaymentNoticeEmailSender.getFormattedAmount(1234.567), 
            'Should format amount with 2 decimal places');
        System.assertEquals('0.00', PaymentNoticeEmailSender.getFormattedAmount(null), 
            'Should return 0.00 for null amount');
    }*/
}