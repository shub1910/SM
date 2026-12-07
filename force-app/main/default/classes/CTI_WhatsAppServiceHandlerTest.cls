@isTest
public class CTI_WhatsAppServiceHandlerTest {
    
    @TestSetup
    static void setupTestData() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias = 'testuser',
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
        
        Account testAccount = new Account(
            Name = 'Test Account',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '7038717334'
        );
        insert testAccount;
        
        Calling_List__c cl = new Calling_List__c(
            Account__c = testAccount.Id
        );
        insert cl;
        
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            MobilePhone = '7038717334',
            Status = 'Open',
            Email = 'test@gmail.com'
        );
        insert testLead;
        
        WhatsApp_Request__c whatsAppRequest = new WhatsApp_Request__c();
        whatsAppRequest.Account__c = testAccount.Id;
        whatsAppRequest.Calling_List__c = cl.Id;
        whatsAppRequest.Status__c = 'Completed';
        insert whatsAppRequest;
    }
    
    @isTest
    static void testFlowExecutionInput_Validate_Success() {
        Test.startTest();
        
        CTI_WhatsAppServiceHandler.FlowExecutionInput input = new CTI_WhatsAppServiceHandler.FlowExecutionInput();
        input.flowId = 'test-flow-id';
        input.fromAddress = '+1987654321';
        input.toAddress = '+1234567890';
        input.recordId = [SELECT Id FROM Account LIMIT 1].Id;
        input.customerName = 'John Doe';
        input.templateName = 'welcome_template';
        input.parameterKeys = 'name,order_number';
        input.isAgentInitiated = 'true';
        input.agentEmail = 'agent@example.com';
        input.division = 'Test';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Boolean isValid = input.validate();
        
        Test.stopTest();
        
        System.assertEquals(true, isValid, 'Validation should pass with all required fields');
    }
    
    @isTest
    static void testWhatsAppDataInput_Validate_Success() {
        Test.startTest();
        
        CTI_WhatsAppServiceHandler.WhatsAppDataInput input = new CTI_WhatsAppServiceHandler.WhatsAppDataInput();
        input.recordId = [SELECT Id FROM Account LIMIT 1].Id;
        input.accountId = [SELECT Id FROM Account LIMIT 1].Id;
        input.toAddress = '+1234567890';
        input.fromAddress = '+1987654321';
        input.division = 'Test';
        input.templateName = 'welcome_template';
        input.actualMessageBody = 'Test message';
        input.flowId = 'test-flow-id';
        input.parameterKeys = 'name,order_number';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Boolean isValid = input.validate();
        
        Test.stopTest();
        
        System.assertEquals(true, isValid, 'Validation should pass with all required fields');
    }
    
    @isTest
    static void testExecuteWhatsAppFlow_Success() {
        Test.setMock(HttpCalloutMock.class, new SuccessTokenAndSendMock());
        
        CTI_WhatsAppServiceHandler.FlowExecutionInput input = new CTI_WhatsAppServiceHandler.FlowExecutionInput();
        input.flowId = 'test-flow-id';
        input.fromAddress = '+1987654321';
        input.toAddress = '+1234567890';
        input.recordId = [SELECT Id FROM Account LIMIT 1].Id;
        input.customerName = 'John Doe';
        input.templateName = 'welcome_template';
        input.parameterKeys = 'name,order_number';
        input.isAgentInitiated = 'true';
        input.agentEmail = 'agent@example.com';
        input.division = 'Test';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Test.startTest();
        CTI_WhatsAppServiceHandler.FlowExecutionResponse response = 
            CTI_WhatsAppServiceHandler.executeWhatsAppFlow(input);
        Test.stopTest();
        
        System.assertEquals(true, response.success, 'Flow execution should be successful');
        System.assertEquals(200, response.statusCode, 'Status code should be 200');
        System.assertEquals('WhatsApp message sent successfully', response.message);
        System.assertEquals('test-execution-id', response.executionId, 'Execution ID should match');
    }
    
    @isTest
    static void testExecuteWhatsAppFlow_TokenFailure() {
        Test.setMock(HttpCalloutMock.class, new TokenFailureMock());
        
        CTI_WhatsAppServiceHandler.FlowExecutionInput input = new CTI_WhatsAppServiceHandler.FlowExecutionInput();
        input.flowId = 'test-flow-id';
        input.fromAddress = '+1987654321';
        input.toAddress = '+1234567890';
        input.recordId = [SELECT Id FROM Account LIMIT 1].Id;
        input.customerName = 'John Doe';
        input.templateName = 'welcome_template';
        input.parameterKeys = 'name,order_number';
        input.isAgentInitiated = 'true';
        input.agentEmail = 'agent@example.com';
        input.division = 'Test';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Test.startTest();
        CTI_WhatsAppServiceHandler.FlowExecutionResponse response = 
            CTI_WhatsAppServiceHandler.executeWhatsAppFlow(input);
        Test.stopTest();
        
        System.assertEquals(false, response.success, 'Flow execution should fail');
        System.assertEquals('Failed to obtain access token', response.message);
    }
    
    @isTest
    static void testExecuteWhatsAppFlow_ApiFailure() {
        Test.setMock(HttpCalloutMock.class, new SendFailureMock());
        
        CTI_WhatsAppServiceHandler.FlowExecutionInput input = new CTI_WhatsAppServiceHandler.FlowExecutionInput();
        input.flowId = 'test-flow-id';
        input.fromAddress = '+1987654321';
        input.toAddress = '+1234567890';
        input.recordId = [SELECT Id FROM Account LIMIT 1].Id;
        input.customerName = 'John Doe';
        input.templateName = 'welcome_template';
        input.parameterKeys = 'name,order_number';
        input.isAgentInitiated = 'true';
        input.agentEmail = 'agent@example.com';
        input.division = 'Test';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Test.startTest();
        CTI_WhatsAppServiceHandler.FlowExecutionResponse response = 
            CTI_WhatsAppServiceHandler.executeWhatsAppFlow(input);
        Test.stopTest();
        
        System.assertEquals(false, response.success, 'Flow execution should fail');
        System.assertEquals(400, response.statusCode, 'Status code should be 400');
        System.assert(response.message.contains('Flow execution failed'), 'Message should indicate failure');
    }
    
    @isTest
    static void testCreateWhatsAppRecords_WithCallingList_Success() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        CTI_WhatsAppServiceHandler.WhatsAppDataInput input = new CTI_WhatsAppServiceHandler.WhatsAppDataInput();
        input.recordId = testCallingList.Id;
        input.accountId = testAccount.Id;
        input.toAddress = '+1234567890';
        input.fromAddress = '+1987654321';
        input.division = 'Test';
        input.templateName = 'welcome_template';
        input.actualMessageBody = 'Hello {1}, your order {2} is confirmed';
        input.flowId = 'flow-123';
        input.parameterKeys = 'name,order_number';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Test.startTest();
        CTI_WhatsAppServiceHandler.InsertResult result = 
            CTI_WhatsAppServiceHandler.createWhatsAppRecords(input);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Records should be created successfully');
        
        WhatsApp_Request__c createdRequest = [SELECT Id, Calling_List__c, Account__c FROM WhatsApp_Request__c WHERE Account__c = :testAccount.Id LIMIT 1];
        System.assertEquals(testCallingList.Id, createdRequest.Calling_List__c);
        System.assertEquals(testAccount.Id, createdRequest.Account__c);
    }
    
    @isTest
    static void testCreateWhatsAppRecords_WithLead_Success() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        CTI_WhatsAppServiceHandler.WhatsAppDataInput input = new CTI_WhatsAppServiceHandler.WhatsAppDataInput();
        input.recordId = testLead.Id;
        input.accountId = testAccount.Id;
        input.toAddress = '+1234567890';
        input.fromAddress = '+1987654321';
        input.division = 'Test';
        input.templateName = 'welcome_template';
        input.actualMessageBody = 'Hello {1}, your order {2} is confirmed';
        input.flowId = 'flow-123';
        input.parameterKeys = 'name,order_number';
        input.parameterValues = new List<String>{'John', 'ORD12345'};
        
        Test.startTest();
        CTI_WhatsAppServiceHandler.InsertResult result = 
            CTI_WhatsAppServiceHandler.createWhatsAppRecords(input);
        Test.stopTest();
        
        System.assertEquals(true, result.success, 'Records should be created successfully');
        
        WhatsApp_Request__c createdRequest = [SELECT Id, Lead__c, Account__c FROM WhatsApp_Request__c WHERE Lead__c = :testLead.Id LIMIT 1];
        System.assertEquals(testLead.Id, createdRequest.Lead__c);
        System.assertEquals(testAccount.Id, createdRequest.Account__c);
    }
    
    @isTest
    static void testCreateWhatsAppRecords_Exception() {
        CTI_WhatsAppServiceHandler.WhatsAppDataInput input = new CTI_WhatsAppServiceHandler.WhatsAppDataInput();
        input.recordId = null;
        
        Test.startTest();
        CTI_WhatsAppServiceHandler.InsertResult result = 
            CTI_WhatsAppServiceHandler.createWhatsAppRecords(input);
        Test.stopTest();
        
        System.assertEquals(false, result.success, 'Record creation should fail');
        System.assertNotEquals(null, result.errorMessage, 'Error message should be populated');
    }
    
    @isTest
    static void testInsertResultClass() {
        Test.startTest();
        
        CTI_WhatsAppServiceHandler.InsertResult result = new CTI_WhatsAppServiceHandler.InsertResult();
        System.assertEquals(false, result.success, 'Success should default to false');
        
        result.success = true;
        result.errorMessage = 'Test error';
        
        System.assertEquals(true, result.success);
        System.assertEquals('Test error', result.errorMessage);
        
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWhatsAppConversation_WithAccount() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        WhatsApp_Request__c testRequest = [SELECT Id FROM WhatsApp_Request__c WHERE Account__c = :testAccount.Id LIMIT 1];
        
        String sfRecordId = testAccount.Id;
        String toNumber = '+1234567890';
        String endDateTimeStr = '2026-03-04T10:30:00Z';
        String fromNumber = '+1987654321';
        String startDateTimeStr = '2026-03-04T10:00:00Z';
        String conversationId = 'conv-12345';
        String queueId = 'queue-001';
        String userEmail = 'test@gmail.com';
        String optOut = 'Yes';
        String status = 'Agent Initiated';
        
        Test.startTest();
        Map<String, Id> result = CTI_WhatsAppServiceHandler.processWhatsAppConversation(
            sfRecordId, toNumber, endDateTimeStr, fromNumber, 
            startDateTimeStr, conversationId, queueId, userEmail, optOut, status
        );
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'WhatsApp Message Id should not be null');
    }
    
    @isTest
    static void testProcessWhatsAppConversation_WithCallingList() {
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        WhatsApp_Request__c testRequest = [SELECT Id FROM WhatsApp_Request__c WHERE Calling_List__c = :testCallingList.Id LIMIT 1];
        
        String sfRecordId = testCallingList.Id;
        String toNumber = '+1234567890';
        String endDateTimeStr = '2026-03-04T10:30:00Z';
        String fromNumber = '+1987654321';
        String startDateTimeStr = '2026-03-04T10:00:00Z';
        String conversationId = 'conv-12345';
        String queueId = 'queue-001';
        String userEmail = 'test@gmail.com';
        String optOut = 'Yes';
        String status = 'Completed';
        
        Test.startTest();
        Map<String, Id> result = CTI_WhatsAppServiceHandler.processWhatsAppConversation(
            sfRecordId, toNumber, endDateTimeStr, fromNumber, 
            startDateTimeStr, conversationId, queueId, userEmail, optOut, status
        );
        Test.stopTest();
    }
    @isTest
    static void testRunningInASandbox() {
        Test.startTest();
        Boolean result = CTI_WhatsAppServiceHandler.runningInASandbox;
        Test.stopTest();
        
        System.assertEquals([SELECT IsSandbox FROM Organization LIMIT 1].IsSandbox, result);
    }
    
    private class SuccessTokenAndSendMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            
            if (request.getEndpoint().contains('oauth/token')) {
                response.setStatusCode(200);
                response.setBody('{"access_token": "test-access-token", "token_type": "Bearer", "expires_in": 3600}');
            } else {
                response.setStatusCode(200);
                response.setBody('{"id": "test-execution-id", "status": "success"}');
            }
            
            return response;
        }
    }
    
    private class TokenFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setStatusCode(401);
            response.setBody('{"error": "invalid_client"}');
            return response;
        }
    }
    
    private class SendFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            
            if (request.getEndpoint().contains('oauth/token')) {
                response.setStatusCode(200);
                response.setBody('{"access_token": "test-access-token"}');
            } else {
                response.setStatusCode(400);
                response.setBody('{"error": "invalid_request", "message": "Invalid parameters"}');
            }
            
            return response;
        }
    }
    @isTest
    static void testGetCallingListRecordTypes() {
        Test.startTest();
        Set<String> result = CTI_WhatsAppServiceHandler.getCallingListRecordTypes();
        Test.stopTest();
    }
    @isTest
    static void TestLeadRecordTypes() {
        Test.startTest();
        Set<String> result = CTI_WhatsAppServiceHandler.getLeadRecordTypes();
        Test.stopTest();
    }
}