@isTest
private class CTI_WhatsAppQuickActionControllerTest {
    
    @TestSetup
    static void setupTestData() {
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias = 'whtsapp',
            Email = 'whatsapp@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'WhatsApp',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'whatsapp_' + DateTime.now().getTime() + '@test.com',
            Department_Division__c = 'Collection'
        );
        insert testUser;
        
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            MobilePhone = '7038717334',
            Status = 'Open',
            Email = 'test@gmail.com',
            Alternate_Mobile_Number__c = '5648739933',
            Alternate_Mobile_Number_2__c = '5648739933',
            Alternate_Mobile_Number_3__c = '5648739933'
        );
        insert testLead;
        
        Account testAccount = new Account(
            Name = 'Test WhatsApp Account',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '5038717334',
            Alternate_Mobile_Country_Code__c = 'India: 91',
            Alternate_Mobile_Number__c = '9876543210'
        );
        insert testAccount;
        
        Calling_List__c testCallingList = new Calling_List__c(
            Account__c = testAccount.Id,
            Other_Mobile_Number__c = '583482098',
            Other_Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Alternate_Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Alternate_Mobile_Number__c = '583482000'
        );
        insert testCallingList;
    }
    
    @isTest
    static void testGetActiveTemplates_WithMetadata() {
        User testUser = [SELECT Id, Department_Division__c FROM User WHERE Email = 'whatsapp@test.com' LIMIT 1];
        
        List<CTI_WhatsApp_Configuration__mdt> ctiConfigs = [SELECT Id, Department_Division__c 
                                                            FROM CTI_WhatsApp_Configuration__mdt 
                                                            WHERE Department_Division__c = :testUser.Department_Division__c 
                                                            LIMIT 1];
        
        List<WhatsApp_Template_Configuration__mdt> whatsAppTemplates = [SELECT MasterLabel, DeveloperName, Is_Active__c, Department__c, Object_Name__c
                                                                        FROM WhatsApp_Template_Configuration__mdt 
                                                                        WHERE Is_Active__c = true 
                                                                        AND CTI_WhatsApp_Configuration__c = :ctiConfigs[0].Id
                                                                        ORDER BY MasterLabel];
        
        System.runAs(testUser) {
            Test.startTest();
            
            List<CTI_WhatsAppQuickActionController.TemplateWrapper> results = 
                CTI_WhatsAppQuickActionController.getActiveTemplates(testUser.Id);
            
            Test.stopTest();
        }
    }
    
    @isTest
    static void testGetMessagePreview_WithMetadata() {
        Account testAccount = [SELECT Id, Name FROM Account WHERE Name = 'Test WhatsApp Account' LIMIT 1];
        Calling_List__c testCallingList = [SELECT Id, Account__c FROM Calling_List__c WHERE Account__c =: testAccount.Id LIMIT 1];
        User testUser = [SELECT Id, Department_Division__c FROM User WHERE Email = 'whatsapp@test.com' LIMIT 1];
        
        List<WhatsApp_Template_Configuration__mdt> callingListTemplates = [SELECT MasterLabel, DeveloperName, Number_of_Parameters__c, 
                                                                           Parameter_API_Names__c, Template_Body__c, Object_Name__c
                                                                           FROM WhatsApp_Template_Configuration__mdt 
                                                                           WHERE Is_Active__c = true 
                                                                           AND Department__c = :testUser.Department_Division__c
                                                                           AND Object_Name__c = 'Calling_List__c'];
        
        
        List<WhatsApp_Template_Configuration__mdt> accountTemplates = [SELECT MasterLabel, DeveloperName, Number_of_Parameters__c, 
                                                                       Parameter_API_Names__c, Template_Body__c, Object_Name__c
                                                                       FROM WhatsApp_Template_Configuration__mdt 
                                                                       WHERE Is_Active__c = true
                                                                       AND Object_Name__c = 'Account'];
        
        System.runAs(testUser) {
            Test.startTest();
            
            CTI_WhatsAppQuickActionController.PreviewResult result = 
                CTI_WhatsAppQuickActionController.getMessagePreview(testCallingList.Id,'+9715038717334', 
                    callingListTemplates.size() > 0 ? callingListTemplates[0].MasterLabel : 'Welcome_Template'
                );
            
            CTI_WhatsAppQuickActionController.PreviewResult accountResult = 
                CTI_WhatsAppQuickActionController.getMessagePreview(testAccount.Id,'+9715038717334', 
                    accountTemplates.size() > 0 ? accountTemplates[0].MasterLabel : 'Welcome_Template'
                );
            
            Test.stopTest();
        }
    }
    
    @isTest
    static void testSendWhatsAppMessage_WithCallingList() {
        Account testAccount = [SELECT Id, Name FROM Account WHERE Name = 'Test WhatsApp Account' LIMIT 1];
        Calling_List__c testCallingList = [SELECT Id, Account__c FROM Calling_List__c WHERE Account__c =: testAccount.Id LIMIT 1];
        User testUser = [SELECT Id, Email, Department_Division__c FROM User WHERE Email = 'whatsapp@test.com' LIMIT 1];
        
        List<CTI_WhatsApp_Configuration__mdt> configs = [SELECT Department_Division__c, CTI_Flow_Id__c, From_Address__c 
                                                         FROM CTI_WhatsApp_Configuration__mdt 
                                                         WHERE Department_Division__c = :testUser.Department_Division__c 
                                                         LIMIT 1];
        
        List<WhatsApp_Template_Configuration__mdt> templates = [SELECT MasterLabel 
                                                                FROM WhatsApp_Template_Configuration__mdt 
                                                                WHERE Is_Active__c = true 
                                                                AND CTI_WhatsApp_Configuration__c = :configs[0].Id
                                                                AND Object_Name__c = 'Calling_List__c'
                                                                LIMIT 1];
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppCalloutSuccessMock());
        
        System.runAs(testUser) {
            Test.startTest();
            
            String templateName = templates.size() > 0 ? templates[0].MasterLabel : 'Welcome_Template';
            
            CTI_WhatsAppQuickActionController.MessageResult result = 
                CTI_WhatsAppQuickActionController.sendWhatsAppMessage(
                    testCallingList.Id, 
                    '+9715038717334',
                    templateName
                );
            
            Test.stopTest();
        }
    }
    
    @isTest
    static void testSendWhatsAppMessage_WithAccount() {
        Account testAccount = [SELECT Id, Name FROM Account WHERE Name = 'Test WhatsApp Account' LIMIT 1];
        User testUser = [SELECT Id, Email, Department_Division__c FROM User WHERE Email = 'whatsapp@test.com' LIMIT 1];
        
        List<CTI_WhatsApp_Configuration__mdt> configs = [SELECT Department_Division__c, CTI_Flow_Id__c, From_Address__c 
                                                         FROM CTI_WhatsApp_Configuration__mdt 
                                                         WHERE Department_Division__c = :testUser.Department_Division__c 
                                                         LIMIT 1];
        
        List<WhatsApp_Template_Configuration__mdt> templates = [SELECT MasterLabel 
                                                                FROM WhatsApp_Template_Configuration__mdt 
                                                                WHERE Is_Active__c = true 
                                                                AND CTI_WhatsApp_Configuration__c = :configs[0].Id
                                                                AND Object_Name__c = 'Account'
                                                                LIMIT 1];
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppCalloutSuccessMock());
        
        System.runAs(testUser) {
            Test.startTest();
            
            String templateName = templates.size() > 0 ? templates[0].MasterLabel : 'Welcome_Template';
            
            CTI_WhatsAppQuickActionController.MessageResult result = 
                CTI_WhatsAppQuickActionController.sendWhatsAppMessage(
                    testAccount.Id, 
                    '+9715038717334',
                    templateName
                );
            
            Test.stopTest();
        }
    }
    
    @isTest
    static void testSendWhatsAppMessage_WithCalloutFailure() {
        Account testAccount = [SELECT Id, Name FROM Account WHERE Name = 'Test WhatsApp Account' LIMIT 1];
        Calling_List__c testCallingList = [SELECT Id, Account__c FROM Calling_List__c WHERE Account__c =: testAccount.Id LIMIT 1];
        User testUser = [SELECT Id, Email, Department_Division__c FROM User WHERE Email = 'whatsapp@test.com' LIMIT 1];
        
        List<CTI_WhatsApp_Configuration__mdt> configs = [SELECT Department_Division__c, CTI_Flow_Id__c, From_Address__c 
                                                         FROM CTI_WhatsApp_Configuration__mdt 
                                                         WHERE Department_Division__c = :testUser.Department_Division__c 
                                                         LIMIT 1];
        
        List<WhatsApp_Template_Configuration__mdt> templates = [SELECT MasterLabel 
                                                                FROM WhatsApp_Template_Configuration__mdt 
                                                                WHERE Is_Active__c = true 
                                                                AND CTI_WhatsApp_Configuration__c = :configs[0].Id
                                                                AND Object_Name__c = 'Calling_List__c'
                                                                LIMIT 1];
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppCalloutFailureMock());
        
        System.runAs(testUser) {
            Test.startTest();
            
            String templateName = templates.size() > 0 ? templates[0].MasterLabel : 'Welcome_Template';
            
            CTI_WhatsAppQuickActionController.MessageResult result = 
                CTI_WhatsAppQuickActionController.sendWhatsAppMessage(
                    testCallingList.Id, 
                    '+9715038717334',
                    templateName
                );
            
            Test.stopTest();
        }
    }
    
    @isTest
    static void testGetPhoneNumbers_WithAccount() {
        Account testAccount = [SELECT Id, Mobile_Number__c, Alternate_Mobile_Number__c 
                               FROM Account WHERE Name = 'Test WhatsApp Account' LIMIT 1];
        
        Test.startTest();
        List<CTI_WhatsAppQuickActionController.PhoneNumberWrapper> results = 
            CTI_WhatsAppQuickActionController.getPhoneNumbers(testAccount.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetPhoneNumbers_WithLead() {
        Lead testLead = [SELECT Id, MobilePhone 
                               FROM Lead WHERE Name = 'Test Lead' LIMIT 1];
        
        Test.startTest();
        List<CTI_WhatsAppQuickActionController.PhoneNumberWrapper> results = 
            CTI_WhatsAppQuickActionController.getPhoneNumbers(testLead.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetPhoneNumbers_WithCallingList() {
        Calling_List__c testCL = [SELECT Id, Other_Mobile_Number__c, Other_Mobile_Country_Code__c, Alternate_Mobile_Country_Code__c, Alternate_Mobile_Number__c 
                                  FROM Calling_List__c WHERE Account__r.Name = 'Test WhatsApp Account' LIMIT 1];
        
        Test.startTest();
        List<CTI_WhatsAppQuickActionController.PhoneNumberWrapper> results = 
            CTI_WhatsAppQuickActionController.getPhoneNumbers(testCL.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetPhoneNumbers_WithBlankNumbers() {
        
        Account blankAccount = new Account(
            Name = 'Blank Numbers Account',
            Mobile_Number__c = '',
            Alternate_Mobile_Number__c = ''
        );
        insert blankAccount;
        
        Test.startTest();
        List<CTI_WhatsAppQuickActionController.PhoneNumberWrapper> results = 
            CTI_WhatsAppQuickActionController.getPhoneNumbers(blankAccount.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCheckUserPermission() {
        User testUser = [SELECT Id FROM User WHERE Email = 'whatsapp@test.com' LIMIT 1];
        
        System.runAs(testUser) {
            Test.startTest();
            Boolean hasPermission = CTI_WhatsAppQuickActionController.checkUserPermission();
            Test.stopTest();
        }
    }
    
    @isTest
    static void testMaskPhoneNumber() {
        Test.startTest();
        
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test WhatsApp Account' LIMIT 1];
        
        List<CTI_WhatsAppQuickActionController.PhoneNumberWrapper> results = 
            CTI_WhatsAppQuickActionController.getPhoneNumbers(testAccount.Id);
        
        Test.stopTest();
    }
    
    @isTest
    static void testWrapperClasses() {
        Test.startTest();
        
        CTI_WhatsAppQuickActionController.TemplateWrapper templateWrapper = 
            new CTI_WhatsAppQuickActionController.TemplateWrapper('Test Template', 'test-template');
        
        CTI_WhatsAppQuickActionController.PhoneNumberWrapper phoneWrapper = 
            new CTI_WhatsAppQuickActionController.PhoneNumberWrapper();
        phoneWrapper.fullPhoneNumber = '9715038717334';
        phoneWrapper.maskedNumber = '*** *** 7334';
        phoneWrapper.displayLabel = 'Test Label';
        phoneWrapper.fieldName = 'Mobile_Number__c';
        phoneWrapper.countryCode = '971';
        
        CTI_WhatsAppQuickActionController.MessageResult messageResult = 
            new CTI_WhatsAppQuickActionController.MessageResult();
        messageResult.success = true;
        messageResult.message = 'Test Message';
        messageResult.executionId = 'exec-123';
        
        CTI_WhatsAppQuickActionController.PreviewResult previewResult = 
            new CTI_WhatsAppQuickActionController.PreviewResult();
        previewResult.success = true;
        previewResult.previewMessage = 'Test Preview';
        previewResult.parameterValues = new List<String>{'Value1', 'Value2'};
        previewResult.templateBody = 'Template Body';
        previewResult.message = 'Test Message';
        
        Test.stopTest();
    }
    
    private class WhatsAppCalloutSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"id": "test-execution-id", "status": "success"}');
            response.setHeader('Content-Type', 'application/json');
            return response;
        }
    }
    
    private class WhatsAppCalloutFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(400);
            response.setBody('{"error": "Bad Request"}');
            response.setHeader('Content-Type', 'application/json');
            return response;
        }
    }
}