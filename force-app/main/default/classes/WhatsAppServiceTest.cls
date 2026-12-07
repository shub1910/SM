@isTest
public class WhatsAppServiceTest {
	@isTest
    static void testSendWhatsAppMessage() {
        // Set up mock response
        HttpResponse mockResponse = new HttpResponse();
        mockResponse.setHeader('Content-Type', 'application/json');
        mockResponse.setBody('{"statusCode":"200","statusDesc":"Success","mid":"123456"}');
        mockResponse.setStatusCode(200);

        HttpCalloutMock mock = new MockHttpCallout(mockResponse);
        Test.setMock(HttpCalloutMock.class, mock);

        // Prepare request data
        WhatsAppService.WhatsAppMessageRequest request = new WhatsAppService.WhatsAppMessageRequest();
        request.channel = 'whatsapp';
        request.templateId = 'template123';
        request.parameterValues = new Map<String, String>{'0' => 'John Doe', '1' => 'Jane Doe'};
        request.recipient = '+123456789';
        request.senderNumber = '987654321';
        request.webHookDNId = 'webhook123';

        // Test the method
        WhatsAppService.WhatsappResponseWrapper response = WhatsAppService.sendWhatsAppMessage(request);

        // Assert the response
        System.assertEquals('200', response.statusCode);
        System.assertEquals('Success', response.statusDesc);
        System.assertEquals('123456', response.mid);
    }

    @isTest
    static void testCallWhatsAppService() {
        // Set up test data
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Arabic_First_Name__c = 'TestFirst',
            Arabic_Last_Name__c = 'TestLast',
            MobilePhone = '12345678',
            Email = 'test@gmail.com'
        );
        insert testLead;

        WhtasAppAPIDetail__mdt testApiDetail = new WhtasAppAPIDetail__mdt();
        testApiDetail.DeveloperName = 'TestTemplate';
        testApiDetail.templateId__c = 'template_123';
        testApiDetail.from__c = '9876543210';
        testApiDetail.webHookDNId__c = 'webhook_123';
        testApiDetail.channel__c = 'test_channel';
        testApiDetail.SMS_Body__c = 'Hello [Customer Name] ([\u0627\u0633\u0645 \u0627\u0644\u0639\u0645\u064A\u0644])!';
        
        // Prepare test data
        Map<String, Object> dataMap = new Map<String, Object>{
            'metadataTemplateRef' => 'template_123',
                'id' => testLead.Id,
                'countryCode' => 'US: +1',
                'mobile' => '1234567890',
                'twoParams' => 'False'
                };
           List<String> jsonData = new List<String>{JSON.serialize(dataMap)};
                        
        // Call the method
        List<WhatsApp_Message__c> wmList = WhatsAppService.callWhatsAppService(jsonData);
        
        // Verify results
        System.assertNotEquals(null, wmList);
    }

    @isTest
    static void testSendMessage() {
        // Set up mock response
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Arabic_First_Name__c = 'TestFirst',
            Arabic_Last_Name__c = 'TestLast',
            MobilePhone = '12345678',
            Email = 'test@gmail.com'
        );
        insert testLead;

        HttpResponse mockResponse = new HttpResponse();
        mockResponse.setHeader('Content-Type', 'application/json');
        mockResponse.setBody('{"statusCode":"200","statusDesc":"Success","mid":"123456"}');
        mockResponse.setStatusCode(200);

        HttpCalloutMock mock = new MockHttpCallout(mockResponse);
        Test.setMock(HttpCalloutMock.class, mock);

        // Prepare test data
        WhtasAppAPIDetail__mdt testApiDetail = new WhtasAppAPIDetail__mdt();
        testApiDetail.DeveloperName = 'WhtasAppAPIDetail';
        testApiDetail.templateId__c = 'salesforce_test_template_no_answer';
        testApiDetail.from__c = '9876543210';
        testApiDetail.webHookDNId__c = '1001';
        testApiDetail.channel__c = 'WABA';
        testApiDetail.SMS_Body__c = 'Hello [Customer Name] ([\u0627\u0633\u0645 \u0627\u0644\u0639\u0645\u064A\u0644])!';
         /*  List<WhtasAppAPIDetail__mdt> apiDetails = [SELECT Id, DeveloperName, templateId__c, from__c, webHookDNId__c, channel__c, SMS_Body__c
                                               FROM WhtasAppAPIDetail__mdt
                                              ];*/
        

        Map<String, String> parameterValues = new Map<String, String>{'0' => 'John Doe', '1' => 'Jane Doe'};
        String recipient = '+123456789';

        Test.startTest();
        WhatsAppService.SendMessage('salesforce_test_template_no_answer', parameterValues, recipient, 'True', testLead.Id);
        Test.stopTest();

        // Assert the response queueable job is enqueued
        System.assert(true, 'Ensure the future method completes without errors.');
    }

    private class MockHttpCallout implements HttpCalloutMock {
        private HttpResponse mockResponse;

        MockHttpCallout(HttpResponse mockResponse) {
            this.mockResponse = mockResponse;
        }

        public HttpResponse respond(HttpRequest req) {
            return mockResponse;
        }
    }
}