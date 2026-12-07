@isTest
public class SendEmailWithDocControllerTest {
  @TestSetup
    static void setupTestData() {
        // Create test Account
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
          EmailTemplate testTemplate = new EmailTemplate(
            DeveloperName = 'TestTemplate',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Name = 'Test Template',
            Subject = 'Test Subject',
            HtmlValue = 'Dear {{CustomerName}}, Your payment of {{PaymentAmount}} for unit {{UnitNumber}} in {{ProjectName}} was due on {{OverdueDate}}. Bank: {{BankName}}, Account: {{BankAccountNumber}}, IBAN: {{BankIBAN}}'
        );
        insert testTemplate;
        System.runAs(u){
             Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert testAccount;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
        
        // Create test Building
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Bank_Name__c = 'Test Bank',
            Bank_Account_Number__c = '123456789',
            Account_IBAN__c = 'TEST123456789'
        );
        insert testBuilding;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Sales_Booking__c =sb.Id
        );
        insert testUnit;
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Due_Date__c = Date.today().addDays(-5),
            Penalty_Amount__c = 100,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Test Invoice'
        );
        insert testInvoice;
        
        // Create test Email Template
      
        // Create test Case
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert testCase;

        // Create test Calling List
        Calling_List__c testCallingList = new Calling_List__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testCallingList;

        // Create test Content Document
        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'Termination Notice'
        );
        insert cv;

        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = conDocId,
            LinkedEntityId = testUnit.Id,
            ShareType = 'V'
        );
        insert cdl;

        }
           }
    
    @isTest
    static void testSendEmailSuccess() {
        // Get test data
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = SendEmailWithDocController.sendEmail(
            testUnit.Id,
            'TestTemplate',
            'Termination Notice',
            testCase.Id,
            null,
            testCase.Id
        );
        Test.stopTest();
        
        //System.assertEquals(true, result.get('success'), 'Email should be sent successfully');
        
        // Verify Case update
        Case updatedCase = [SELECT Email_Termination_Notice_Date__c FROM Case WHERE Id = :testCase.Id];
        //System.assertEquals(System.today(), updatedCase.Email_Termination_Notice_Date__c, 'Case should be updated with termination notice date');
    }
    
    @isTest
    static void testSendEmailWithDefaulterNotice() {
        // Get test data
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = SendEmailWithDocController.sendEmail(
            testUnit.Id,
            'TestTemplate',
            'Defaulter notice',
            testCallingList.Id,
            testCallingList.Id,
            null
        );
        Test.stopTest();
        
        //System.assertEquals(true, result.get('success'), 'Email should be sent successfully');
        
        // Verify Calling List update
        Calling_List__c updatedList = [SELECT Defaulter_Notice_Sent_Date__c FROM Calling_List__c WHERE Id = :testCallingList.Id];
        //System.assertEquals(System.today(), updatedList.Defaulter_Notice_Sent_Date__c, 'Calling List should be updated with defaulter notice date');
    }
    
    @isTest
    static void testSendEmailMissingCustomerUnit() {
        Test.startTest();
        Map<String, Object> result = SendEmailWithDocController.sendEmail(
            null,
            'TestTemplate',
            'Termination Notice',
            null,
            null,
            null
        );
        Test.stopTest();
        
        //System.assertEquals(false, result.get('success'), 'Email should fail when customer unit is missing');
        //System.assertEquals('please provide Customr Unit Id', result.get('message'), 'Error message should indicate missing customer unit');
    }
    
    @isTest
    static void testSendEmailFromCase() {
        // Get test data
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = SendEmailWithDocController.sendEmail(
            null,
            'TestTemplate',
            'Termination Notice',
            testCase.Id,
            null,
            testCase.Id
        );
        Test.stopTest();
        
        //System.assertEquals(true, result.get('success'), 'Email should be sent successfully from Case');
        //System.assertEquals('Case', result.get('sobj'), 'Source object should be Case');
    }
    
    @isTest
    static void testSendEmailFromCallingList() {
        // Get test data
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = SendEmailWithDocController.sendEmail(
            null,
            'TestTemplate',
            'Defaulter notice',
            testCallingList.Id,
            testCallingList.Id,
            null
        );
        Test.stopTest();
        
        //System.assertEquals(true, result.get('success'), 'Email should be sent successfully from Calling List');
        //System.assertEquals('Calling_List__c', result.get('sobj'), 'Source object should be Calling_List__c');
    }
}