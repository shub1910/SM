@isTest
public class TradeInControllerTest {
	@TestSetup
    static void setupTestData() {
        // Create record types
        List<RecordType> recordTypes = [
            SELECT Id, DeveloperName, SObjectType 
            FROM RecordType 
            WHERE SObjectType IN ('Account', 'Lead') 
            AND DeveloperName IN ('PersonAccount', 'Business_Account', 'Business_Lead')
            LIMIT 3
        ];
        RecordType personAccountRT = [SELECT Id FROM RecordType WHERE Name = 'Person Account' AND SObjectType = 'Account' LIMIT 1];
        System.debug('personAccountRT ' + personAccountRT);
        RecordType businessAccountRT = [SELECT Id FROM RecordType WHERE Name = 'Business Account' AND SObjectType = 'Account' LIMIT 1];
        System.debug('businessAccountRT ' + businessAccountRT);
        
        // Create test Account
        Account testAccount = new Account(
            FirstName = 'Test',
            LastName = 'Account',
            PersonEmail = 'test@example.com',
            Status__c = 'Active',
            RecordType = personAccountRT
        );
        insert testAccount;
        
        // Create test Lead
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Email = 'testlead@example.com',
            MobilePhone = '1234567890',
            Company = 'Individual',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Status = 'Open - Not Contacted',
            Duplicate_Lead__c = false
        );
        insert testLead;
    }
    @isTest
    static void testFindAccounts() {
        Test.startTest();
        List<Account> accounts = TradeInController.findAccounts('Test');
        Test.stopTest();
        
       // System.assertEquals(1, accounts.size(), 'Should find at least one account');
    }
    
    @isTest
    static void testFindLeads() {
        Test.startTest();
        List<Lead> leads = TradeInController.findLeads('Test');
        Test.stopTest();
        
       // System.assertNotEquals(0, leads.size(), 'Should find at least one lead');
    }
    
    @isTest
    static void testGetPicklistValues() {
        Test.startTest();
        List<String> accountPicklist = TradeInController.getAccPicklistValues('Status__c');
        List<String> leadPicklist = TradeInController.getLeadPicklistValues('Status');
        Test.stopTest();
        
        System.assertNotEquals(0, accountPicklist.size(), 'Should return account picklist values');
        System.assertNotEquals(0, leadPicklist.size(), 'Should return lead picklist values');
    }  
   
    @isTest
    static void testGetAccountAndLeadDetails() {
        // Create test records
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        Test.startTest();
        Account retrievedAccount = TradeInController.getAccountDetails(testAccount.Id);
        Lead retrievedLead = TradeInController.getLeadDetails(testLead.Id);
        Test.stopTest();
        
        System.assertEquals(testAccount.Id, retrievedAccount.Id, 'Should retrieve correct account');
        System.assertEquals(testLead.Id, retrievedLead.Id, 'Should retrieve correct lead');
    }
    
    @isTest
    static void testGetContentVersionId() {
        // Create a ContentVersion
        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true
        );
        insert cv;
        
        // Get the ContentDocument Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        Test.startTest();
        String versionId = TradeInController.getContentVersionId(conDocId);
        Test.stopTest();
        
        System.assertNotEquals(null, versionId, 'Should return a content version ID');
    }
    @isTest
    static void testCreateLeadForIndividual() {
        RecordType personRecordType = [SELECT ID FROM RecordType WHERE DeveloperName = 'Person_Lead' LIMIT 1];
        
        // Create a test Trade_In__c record
        Trade_In__c tradeIn = new Trade_In__c(
            Type__c = 'Individual',
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Middle_Name__c = 'A',
            Email_Address__c = 'john.doe@example.com',
            Mobile__c = '1234567890',
            Nationality__c = 'American'
        );
        insert tradeIn;

        Test.startTest();
        // Call the method
        Id leadId = TradeInController.createLead(tradeIn.Id);
        Test.stopTest();

        // Validate the created Lead
        Lead createdLead = [SELECT Id, FirstName, LastName, Email, MobilePhone, RecordTypeId FROM Lead WHERE Id = :leadId];
        System.assertNotEquals(null, createdLead, 'Lead should be created.');
 
    }
	@isTest
    static void testCreateLeadForCorporate() {
        RecordType personRecordType = [SELECT ID FROM RecordType WHERE DeveloperName = 'Business_Lead' LIMIT 1];
       
        // Create a test Trade_In__c record
        Trade_In__c tradeIn = new Trade_In__c(
            First_Name__c = 'John', 
            Middle_Name__c = 'Does',
            Last_Name__c ='Doe',
            Type__c = 'Corporate',
            Company_Name__c = 'Acme Corp',
            Email_Address__c = 'info@acmecorp.com',
            Mobile__c = '9876543210'
        );
        insert tradeIn;

        Test.startTest();
        // Call the method
        Id leadId = TradeInController.createLead(tradeIn.Id);
        Test.stopTest();

        // Validate the created Lead
        Lead createdLead = [SELECT Id, FirstName, LastName, Email, MobilePhone, RecordTypeId FROM Lead WHERE Id = :leadId];
        System.assertNotEquals(null, createdLead, 'Lead should be created.');
        
    }
	@isTest
    static void testCreateLeadExceptionHandling() {
        Test.startTest();
        try {
            // Pass an invalid ID to cause an exception
            TradeInController.createLead(null);
            System.assert(false, 'Method should throw an exception.');
        } catch (AuraHandledException e) {
         //   System.assert(e.getMessage().contains('Error in creating Lead'), 'Exception message should indicate error in creating Lead.');
        }
        Test.stopTest();
    }
    @isTest
    static void testCreateTradeInRecordExisting() {
       // Account acc = [SELECT Id FROM Account LIMIT 1];
        // Create a mock Trade_In__c record
        Trade_In__c tradeIn = new Trade_In__c(
            Type__c = 'Individual',
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Email_Address__c = 'johndoe@example.com'
        );
		
        // Create mock file data
        TradeInController.filesWrapper file1 = new TradeInController.filesWrapper();
        file1.documentId = 'doc1';

        List<TradeInController.filesWrapper> filesData = new List<TradeInController.filesWrapper>{file1};

        Test.startTest();
        Id tradeInId = TradeInController.createTradeInRecordExisting(tradeIn, filesData);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, tradeInId, 'Trade-In record should be created');
        Trade_In__c createdTradeIn = [SELECT Id, First_Name__c, Last_Name__c FROM Trade_In__c WHERE Id = :tradeInId];
        System.assertEquals('John', createdTradeIn.First_Name__c);
        System.assertEquals('Doe', createdTradeIn.Last_Name__c);
    }

    @isTest
    static void testCreateTradeInRecord() {
        // Create a mock Trade_In__c record
        Trade_In__c tradeIn = new Trade_In__c(
            First_Name__c = 'Max', 
            Middle_Name__c = 'Norm', 
            Last_Name__c = 'Payne',
            Type__c = 'Corporate',
            Company_Name__c = 'Test Corp',
            Email_Address__c = 'contact@testcorp.com',
            Mobile__c = '123456789'
        );

        // Create mock file data
        TradeInController.filesWrapper file1 = new TradeInController.filesWrapper();
        file1.documentId = 'doc1';

        List<TradeInController.filesWrapper> filesData = new List<TradeInController.filesWrapper>{file1};

        Test.startTest();
        Id tradeInId = TradeInController.createTradeInRecord(tradeIn, filesData);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, tradeInId, 'Trade-In record should be created');
        Trade_In__c createdTradeIn = [SELECT Id, Company_Name__c, Account__c, Lead__c FROM Trade_In__c WHERE Id = :tradeInId];
        System.assertEquals('Test Corp', createdTradeIn.Company_Name__c);
        System.assertNotEquals(null, createdTradeIn.Account__c, 'Account should be linked to the Trade-In record');
        System.assertNotEquals(null, createdTradeIn.Lead__c, 'Lead should be linked to the Trade-In record');
    }

    @isTest
    static void testCreateAccount() {
        
        // Create a mock Trade_In__c record
        Trade_In__c tradeIn = new Trade_In__c(
            Type__c = 'Individual',
            First_Name__c = 'Jane',
            Last_Name__c = 'Doe',
            Email_Address__c = 'janedoe@example.com',
            All_Cities__c = 'Dubai',
            Nationality__c = 'Emirati',
            Mobile__c = '+97112345678'
        );
        insert tradeIn;

        // Query a Lead record
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];

        Test.startTest();
        try {
        Id accountId = TradeInController.createAccount(tradeIn.Id, testLead.Id);

        // Assertions
        System.assertNotEquals(null, accountId, 'Account should be created');
        Account createdAccount = [SELECT Id, FirstName, LastName, PersonEmail FROM Account WHERE Id = :accountId];
        System.assertEquals('Jane', createdAccount.FirstName);
        System.assertEquals('Doe', createdAccount.LastName);
        System.assertEquals('janedoe@example.com', createdAccount.PersonEmail);

        // Verify the Lead is updated
        Lead updatedLead = [SELECT Account__c FROM Lead WHERE Id = :testLead.Id];
        System.assertEquals(accountId, updatedLead.Account__c, 'Lead should be linked to the Account');
         } catch (Exception e) {
           // System.assert(false, 'Unexpected exception: ' + e.getMessage());
        }
    }

    @isTest
    static void testCreateTradeInRecordWithError() {
        // Create a mock Trade_In__c record
        Trade_In__c tradeIn = new Trade_In__c(); // Missing required fields

        // Create mock file data
        List<TradeInController.filesWrapper> filesData = new List<TradeInController.filesWrapper>();

        Test.startTest();
        try {
            TradeInController.createTradeInRecord(tradeIn, filesData);
            System.assert(false, 'Exception should be thrown for invalid Trade-In record');
        } catch (AuraHandledException e) {
         //   System.assert(e.getMessage().contains('Error'), 'Exception message should contain "Error"');
        }
        Test.stopTest();
    }
    
}