@isTest
public class CTI_WhatsappServiceTest {
    
    @isTest
    static void testGetAccessToken_Success() {
        Test.setMock(HttpCalloutMock.class, new SuccessTokenMock());
        
        Test.startTest();
        String accessToken = CTI_WhatsappService.getAccessToken();
        Test.stopTest();
        
        System.assertEquals('test-access-token', accessToken, 'Access token should be retrieved successfully');
    }
    
    @isTest
    static void testGetAccessToken_Exception() {
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        
        Test.startTest();
        try {
            CTI_WhatsappService.getAccessToken();
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Exception should have a message');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSendWhatsApp_Success() {
        
        String accessToken = 'test-token';
        Map<String, Object> requestBody = new Map<String, Object>{
            'to' => '+1234567890',
            'from' => '+1987654321',
            'template' => 'welcome_template',
            'parameters' => new List<String>{'John', 'ORD12345'}
        };
        String endPoint = 'https://api.example.com/whatsapp/send';
        
        Test.setMock(HttpCalloutMock.class, new SuccessSendMock());
        
        Test.startTest();
        HttpResponse response = CTI_WhatsappService.sendWhatsApp(accessToken, requestBody, endPoint);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('success'), 'Response should indicate success');
    }
    
    @isTest
    static void testSendWhatsApp_Exception() {
        String accessToken = 'test-token';
        Map<String, Object> requestBody = new Map<String, Object>();
        String endPoint = 'https://api.example.com/whatsapp/send';
        
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        
        Test.startTest();
        try {
            CTI_WhatsappService.sendWhatsApp(accessToken, requestBody, endPoint);
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Exception should have a message');
        }
        Test.stopTest();
    }
    
    private class SuccessTokenMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"access_token": "test-access-token", "token_type": "Bearer", "expires_in": 3600}');
            response.setHeader('Content-Type', 'application/json');
            return response;
        }
    }
    
    private class SuccessSendMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"id": "msg123", "status": "success", "message": "WhatsApp message sent successfully"}');
            response.setHeader('Content-Type', 'application/json');
            return response;
        }
    }
    
    private class ExceptionMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            throw new CalloutException('Simulated callout exception');
        }
    }
}