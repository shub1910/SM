@isTest
global class CustomCTIExtensionControllerTest {
    
    @testSetup
    static void setupTestData() {
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test.user@example.com',
            Username = 'test.user@example.com.' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = standardProfile.Id,
            LanguageLocaleKey = 'en_US',
            IsActive = true,
            Genesys_Queue_Id__c = 'test_queue_123'
        );
        
        insert testUser;
        
        Account testAccount = new Account(
            Name = 'Test Account',
            Industry = 'Technology'
        );
        insert testAccount;
        
        Lead leadNew = new Lead(
            FirstName = 'Test',
            LastName = 'New Lead',
            Email = 'newlead@gmail.com',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8877887788',
            Status = 'New',
            Company = 'Future Company'
        );
        insert leadNew;
        
        Lead leadFollowUp = new Lead(
            FirstName = 'Test',
            LastName = 'FollowUp Lead',
            Email = 'followup@gmail.com',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8877887788',
            Status = 'Follow-up',
            Company = 'Future Company'
        );
        insert leadFollowUp;
        
        Lead leadQualified = new Lead(
            FirstName = 'Test',
            LastName = 'Qualified Lead',
            Email = 'qualified@gmail.com',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8877887788',
            Status = 'Qualified',
            Company = 'Future Company'
        );
        insert leadQualified;
        
        Calling_List__c testCallingList = new Calling_List__c(
            Account__c = testAccount.Id
        );
        insert testCallingList;
    }
    
    @isTest
    static void testOnClickToDialWithCallingList() {
        User testUser = [SELECT Id, Genesys_Queue_Id__c FROM User WHERE LastName = 'User' AND IsActive = true LIMIT 1];
        Calling_List__c testCallingList = [SELECT Id, Account__r.Name FROM Calling_List__c LIMIT 1];
        
        System.runAs(testUser) {
            Map<String, Object> mockData = new Map<String, Object>();
            mockData.put('phoneNumber', '+1234567890');
            mockData.put('objectName', 'Calling List Record');
            mockData.put('object', 'Calling_List__c');
            mockData.put('objectId', testCallingList.Id);
            
            String jsonData = JSON.serialize(mockData);
            CustomCTIExtensionController controller = new CustomCTIExtensionController();
            String result = controller.onClickToDial(jsonData);
            
            System.assertNotEquals(null, result, 'Result should not be null');
            
            Map<String, Object> resultMap = (Map<String, Object>) JSON.deserializeUntyped(result);
        }
    }
    
    @isTest
    static void testOnClickToDialWithAccount() {
        User testUser = [SELECT Id, Genesys_Queue_Id__c FROM User WHERE LastName = 'User' AND IsActive = true LIMIT 1];
        Account testAccount = [SELECT Id, Name FROM Account LIMIT 1];
        
        System.runAs(testUser) {
            Map<String, Object> mockData = new Map<String, Object>();
            mockData.put('phoneNumber', '+1234567890');
            mockData.put('objectName', 'Test Account');
            mockData.put('object', 'Account');
            mockData.put('objectId', testAccount.Id);
            
            String jsonData = JSON.serialize(mockData);
            
            CustomCTIExtensionController controller = new CustomCTIExtensionController();
            String result = controller.onClickToDial(jsonData);
            
            Map<String, Object> resultMap = (Map<String, Object>) JSON.deserializeUntyped(result);
            Map<String, Object> attributes = (Map<String, Object>) resultMap.get('attributes');
        }
    }
    
    @isTest
    static void testOnClickToDialWithLead() {
        User testUser = [SELECT Id, Genesys_Queue_Id__c FROM User WHERE LastName = 'User' AND IsActive = true LIMIT 1];
        Lead testLead = [SELECT Id, Name FROM Lead WHERE LastName = 'New Lead' LIMIT 1];
        
        System.runAs(testUser) {
            Map<String, Object> mockData = new Map<String, Object>();
            mockData.put('phoneNumber', '+1234567890');
            mockData.put('objectName', 'Test Lead');
            mockData.put('object', 'Lead');
            mockData.put('objectId', testLead.Id);
            
            String jsonData = JSON.serialize(mockData);
            
            CustomCTIExtensionController controller = new CustomCTIExtensionController();
            String result = controller.onClickToDial(jsonData);
            
            Map<String, Object> resultMap = (Map<String, Object>) JSON.deserializeUntyped(result);
            Map<String, Object> attributes = (Map<String, Object>) resultMap.get('attributes');
        }
    }
    
    @isTest
    static void testGetCustomerNameWithInvalidId() {
        try {
            CustomCTIExtensionController.getCustomerName('InvalidId');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('Invalid Salesforce ID'));
        }
    }
    
     @isTest
    static void testOnScreenPopWithUrlAndLeadSharing() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'User' AND IsActive = true LIMIT 1];
        Lead testLead = [SELECT Id, Status, OwnerId FROM Lead WHERE LastName = 'FollowUp Lead' LIMIT 1];
        
        // Ensure lead is not owned by test user
        if (testLead.OwnerId == testUser.Id) {
            // Change owner if needed
            User otherUser = [SELECT Id FROM User WHERE LastName != 'User' AND IsActive = true LIMIT 1];
            testLead.OwnerId = otherUser.Id;
            update testLead;
        }
        
        System.runAs(testUser) {
            Map<String, Object> mockData = new Map<String, Object>();
            Map<String, Object> interaction = new Map<String, Object>();
            Map<String, Object> attributes = new Map<String, Object>();
            
            attributes.put('sf_urlpop', 'https://salesforce.com/test');
            attributes.put('Participant.LeadId', testLead.Id);
            interaction.put('attributes', attributes);
            mockData.put('interaction', interaction);
            
            String jsonData = JSON.serialize(mockData);
            CustomCTIExtensionController controller = new CustomCTIExtensionController();
            String result = controller.onScreenPop(jsonData);
        }
    }
    
    @isTest
    static void testOnScreenPopWithUrlAndLeadOwnerUpdate() {
        User testUser = [SELECT Id FROM User WHERE LastName = 'User' AND IsActive = true LIMIT 1];
        Lead testLead = [SELECT Id, Status, OwnerId FROM Lead WHERE LastName = 'New Lead' LIMIT 1];
        
        System.runAs(testUser) {
            Map<String, Object> mockData = new Map<String, Object>();
            Map<String, Object> interaction = new Map<String, Object>();
            Map<String, Object> attributes = new Map<String, Object>();
            
            attributes.put('sf_urlpop', 'https://salesforce.com/test');
            attributes.put('Participant.LeadId', testLead.Id);
            interaction.put('attributes', attributes);
            mockData.put('interaction', interaction);
            
            String jsonData = JSON.serialize(mockData);
            CustomCTIExtensionController controller = new CustomCTIExtensionController();
            String result = controller.onScreenPop(jsonData);
            
            System.assertNotEquals(null, result);
        }
    }
}