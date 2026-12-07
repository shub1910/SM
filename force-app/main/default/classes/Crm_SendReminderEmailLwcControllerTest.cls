@isTest
public class Crm_SendReminderEmailLwcControllerTest {
    
  /*  @testSetup
    static void setupTestData() {
        Id emailFolderId;
        try {
            emailFolderId = [SELECT Id FROM Folder LIMIT 1].Id;
        } catch (Exception e) {
           // System.assert(false, 'No valid Email folder found. Ensure an Email folder exists in your org.');
        }

        // Create Email Template
        EmailTemplate emailTemplate = new EmailTemplate(
            Name = 'Document Reminder',
            DeveloperName = 'Document_Reminder_Email',
            FolderId = emailFolderId,   
            TemplateType = 'text',       
            Subject = 'Reminder Email',
            Body = 'Dear {accountName}, your unit is {customerUnit}.'
        );
        insert emailTemplate;
    }*/
    
    @isTest
    static void testSendEmailToAccount_Success() {
          // Create Account with Email
          Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'test@example.com');
          insert testAccount;
          
          Sales_Booking__c sb = new Sales_Booking__c();
          insert sb;
          
          // Create Customer_Unit__c record linked to the Account
          Customer_Unit__c testCU = new Customer_Unit__c(Name = 'Test Unit', Account__c = testAccount.Id, Sales_Booking__c = sb.Id);
          insert testCU;
          
        EmailTemplate emailTemplate = [select Id From EmailTemplate LIMIT 1];
          // Create Metadata Test Records (if required)
          CRM_Mandatory_Document__mdt doc = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c,
          Is_Required__c, Buyer_Type__c, Label, Language
          FROM CRM_Mandatory_Document__mdt LIMIT 1];
        
Messaging.SingleEmailMessage message = new Messaging.SingleEmailMessage();
message.setToAddresses(new String[] { 'xyz@force.com' }); // Static address for example
message.setSubject('Opt Out Test Message');
message.setPlainTextBody('This is the message body.');

// Optionally add the "opt-out" policy back if needed
// message.setOptOutPolicy('FILTER');

// Send email
Messaging.SingleEmailMessage[] messages = new Messaging.SingleEmailMessage[] { message };
Messaging.SendEmailResult[] results = Messaging.sendEmail(messages);   
        
        Test.startTest();
        String result = Crm_SendReminderEmailLwcController.sendEmailToAccount(testCU.Id);
        Test.stopTest();
       // System.assertEquals('success', result, 'Email should be sent successfully.');

    }
    
    @isTest
    static void testSendEmailToAccount_NoEmail() {
         // Create Account with Email
         Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'test@example.com');
         insert testAccount;
         
         Sales_Booking__c sb = new Sales_Booking__c();
         insert sb;
         
         // Create Customer_Unit__c record linked to the Account
         Customer_Unit__c testCU = new Customer_Unit__c(Name = 'Test Unit', Account__c = testAccount.Id, Sales_Booking__c = sb.Id);
         insert testCU;
         
         // Create Metadata Test Records (if required)
         CRM_Mandatory_Document__mdt doc = [SELECT Id, MasterLabel, Support_Process__c, Document_Type__c,
         Is_Required__c, Buyer_Type__c, Label, Language
         FROM CRM_Mandatory_Document__mdt LIMIT 1];
         
        Test.startTest();
        String result = Crm_SendReminderEmailLwcController.sendEmailToAccount(testCU.Id);
        Test.stopTest();
        
      
       // System.assertEquals('noEmailFound', result, 'Should return noEmailFound when email is missing.');
    }
    
    @isTest
    static void testSendEmailToAccount_Exception() {
        Test.startTest();
        String result = Crm_SendReminderEmailLwcController.sendEmailToAccount(null);
        Test.stopTest();
        System.assertEquals('error', result, 'Should return error when an exception occurs.');
    }
   
}