@isTest
private class CTI_GenesysWhatsappAPITest {
    
    @testSetup
    static void setupTestData() {
        
        Id recordTypeIdCollection = Schema.SobjectType.Calling_List__c.RecordTypeInfosByName.get('Collection_List').RecordTypeId;
        
        Account testAccount = new Account(
            Name = 'Test Customer',
            Mobile_Number__c = '1234567890'
        );
        insert testAccount;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias = 'testusr',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'testuser_' + DateTime.now().getTime() + '@example.com'
        );
        insert testUser;
        
        Calling_List__c testCallingList = new Calling_List__c(
            Account__c = testAccount.Id,
            RecordTypeId = recordTypeIdCollection,
            OwnerId = testUser.Id,
            Ziwo_Phone__c = '1234567890'
        );
        insert testCallingList;
        
        Lead testLead = New Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Email = 'tlead@gmail.com',
            Mobile_Country_Code__c = 'India: 91',
            MobilePhone = '8877887788'
        );
        insert testLead;
        
        WhatsApp_Request__c whatsAppRequest = new WhatsApp_Request__c(
            Calling_List__c = testCallingList.Id,
            Account__c = testAccount.Id
        );
        insert whatsAppRequest;
    }
    
    @isTest
    static void testGetAgentActionCL_Success() {
        Calling_List__c testCallingList = [SELECT Id, Ziwo_Phone__c, Owner.Email, Account__r.Name 
                                           FROM Calling_List__c 
                                           WHERE Ziwo_Phone__c = '1234567890' 
                                           LIMIT 1];
        
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        
        Map<String, String> requestBody = new Map<String, String>();
        requestBody.put('contactNo', testCallingList.Ziwo_Phone__c);
        requestBody.put('BUName', 'Collection');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Success', result.status, 'Status should be Success');
    }
    
    @isTest
    static void testGetAgentActionLead_Success() {
        Lead testLead = [SELECT Id, MobilePhone, Owner.Email, Primary_Mobile_Number__c, Name 
                         FROM Lead 
                         WHERE MobilePhone = '8877887788' 
                         LIMIT 1];
        
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        
        Map<String, String> requestBody = new Map<String, String>();
        requestBody.put('contactNo', testLead.Primary_Mobile_Number__c);
        requestBody.put('BUName', 'TeleSales');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Success', result.status, 'Status should be Success');
    }
    
    @isTest
    static void testGetAgentAction_NoCallingListFound() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        
        Map<String, String> requestBody = new Map<String, String>();
        requestBody.put('contactNo', '9999999999');
        requestBody.put('BUName', 'Collection');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Error', result.status, 'Status should be Error');
    }
    
    @isTest
    static void testGetAgentAction_ContactNoBlank() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        
        Map<String, String> requestBody = new Map<String, String>();
        requestBody.put('contactNo', '');
        requestBody.put('BUName', 'Collection');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Error', result.status, 'Status should be Error');
    }
    
    @isTest
    static void testGetAgentAction_BUNameBlank() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        
        Map<String, String> requestBody = new Map<String, String>();
        requestBody.put('contactNo', '9876543210');
        requestBody.put('BUName', '');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Error', result.status, 'Status should be Error');
    }
    
    @isTest
    static void testGetAgentAction_InvalidBUName() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        
        Map<String, String> requestBody = new Map<String, String>();
        requestBody.put('contactNo', '9876543210');
        requestBody.put('BUName', 'InvalidBU');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Error', result.status, 'Status should be Error');
    }
    
    @isTest
    static void testChatLogAction_Success() {
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c WHERE Ziwo_Phone__c = '1234567890' LIMIT 1];
        
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/CHATLOG';
        request.httpMethod = 'POST';
        
        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('SFRecordId', testCallingList.Id);
        requestBody.put('ToNumber', '1234567890');
        requestBody.put('FromNumber', '0987654321');
        requestBody.put('ConversationId', 'conv_12345');
        requestBody.put('QueueId', 'queue_123');
        requestBody.put('UserId', 'testuser@example.com');
        requestBody.put('StartDateTime', '2026-03-16T10:30:00Z');
        requestBody.put('EndDateTime', '2026-03-16T10:35:00Z');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Success', result.status, 'Status should be Success');
    }
    
    @isTest
    static void testChatLogAction_InvalidSFRecordId() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/CHATLOG';
        request.httpMethod = 'POST';
        
        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('SFRecordId', 'invalid123');
        requestBody.put('ToNumber', '1234567890');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Error', result.status, 'Status should be Error');
        System.assertEquals('400', result.statusCode, 'Status code should be 400');
        System.assertEquals('Invalid SFRecordId format', result.errorMessage, 'Error message should match');
    }
    
    @isTest
    static void testChatLogAction_NoWhatsAppRequestFound() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/CHATLOG';
        request.httpMethod = 'POST';
        
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Customer' LIMIT 1];
        Calling_List__c newCallingList = new Calling_List__c(
            Account__c = testAccount.Id,
            Ziwo_Phone__c = '5555555555'
        );
        insert newCallingList;
        
        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('SFRecordId', newCallingList.Id);
        requestBody.put('ToNumber', '1234567890');
        request.requestBody = Blob.valueOf(JSON.serialize(requestBody));
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
    }
    
    @isTest
    static void testResponseWrapperClass() {
        Test.startTest();
        CTI_GenesysWhatsappAPI.ResponseWrapper wrapper = new CTI_GenesysWhatsappAPI.ResponseWrapper();
        wrapper.creEmail = 'test@example.com';
        wrapper.status = 'Test';
        wrapper.statusCode = '200';
        wrapper.errorMessage = 'Test Error';
        wrapper.customerName = 'Test Customer';
        wrapper.recordId = 'record123';
        wrapper.messageId = 'msg123';
        wrapper.message = 'Test Message';
        Test.stopTest();
    }
    
    @isTest
    static void testJSONException() {
        Test.startTest();
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();
        
        request.requestURI = '/services/apexrest/samanaSFDC/whatsapp/GETAGENT';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('Invalid JSON');
        
        RestContext.request = request;
        RestContext.response = response;
        
        CTI_GenesysWhatsappAPI.ResponseWrapper result = CTI_GenesysWhatsappAPI.handleRequest();
        Test.stopTest();
        
        System.assertEquals('Error', result.status, 'Status should be Error');
    }
}