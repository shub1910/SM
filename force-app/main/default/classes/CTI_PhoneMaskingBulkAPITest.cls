@IsTest
private class CTI_PhoneMaskingBulkAPITest {
    
    @IsTest
    static void testGetMaskedNumbers_Success() {
        
        List<String> phoneNumbers = new List<String>{'+1234567890', '+19876543210', '+441234567890'};
            
        Test.setMock(HttpCalloutMock.class, new PhoneMaskingSuccessMock());
        
        Test.startTest();
        Map<String, String> result = CTI_PhoneMaskingBulkAPI.getMaskedNumbers(phoneNumbers);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(3, result.size(), 'Should have 3 tokens');
        System.assertEquals('TOKEN123', result.get('1234567890'), 'Token for +1234567890 should match');
        System.assertEquals('TOKEN456', result.get('19876543210'), 'Token for +19876543210 should match');
        System.assertEquals('TOKEN789', result.get('441234567890'), 'Token for +441234567890 should match');
    }
    
    @IsTest
    static void testGetMaskedNumbers_Non200Response() {
        List<String> phoneNumbers = new List<String>{'+1234567890'};
        
        Test.setMock(HttpCalloutMock.class, new PhoneMaskingNon200Mock());
        
        Test.startTest();
        Map<String, String> result = CTI_PhoneMaskingBulkAPI.getMaskedNumbers(phoneNumbers);
        Test.stopTest();
        
        System.assertEquals(0, result.size(), 'Result should be empty on non-200 response');
    }
    
    @IsTest
    static void testGetMaskedNumbers_ExceptionInCallout() {
        List<String> phoneNumbers = new List<String>{'+1234567890'};
        
        Test.setMock(HttpCalloutMock.class, new PhoneMaskingExceptionMock());
        
        Test.startTest();
        Map<String, String> result = CTI_PhoneMaskingBulkAPI.getMaskedNumbers(phoneNumbers);
        Test.stopTest();
        
        System.assertEquals(0, result.size(), 'Result should be empty on exception');
    }
    
    private class PhoneMaskingSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setStatusCode(200);
            
            String jsonResponse = '{' +
                '"records": [' +
                    '{ "PhoneNumber": "1234567890", "TokenNumber": "TOKEN123" },' +
                    '{ "PhoneNumber": "19876543210", "TokenNumber": "TOKEN456" },' +
                    '{ "PhoneNumber": "441234567890", "TokenNumber": "TOKEN789" }' +
                ']' +
            '}';
            
            response.setBody(jsonResponse);
            return response;
        }
    }
    private class PhoneMaskingNon200Mock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setStatusCode(400);
            response.setBody('Bad Request');
            return response;
        }
    }
    private class PhoneMaskingExceptionMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            throw new CalloutException('Simulated callout exception');
        }
    }
}