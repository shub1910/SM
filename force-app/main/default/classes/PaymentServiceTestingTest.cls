@isTest
public class PaymentServiceTestingTest {
    
    // Mock implementation of HttpCalloutMock
    private class MockHttpResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Location', 'https://example.com');
            res.setHeader('proxyPort', '50001');
            res.setHeader('proxyHost', 'https://samanadevelopers--samanadev.sandbox.my.salesforce.com/');
            res.setHeader('proxySet', 'true');
            res.setBody('{"status":"success","message":"Mock payment processed"}');
            res.setStatusCode(200);
            return res;
        }
    }

    @isTest
    static void testMakeCallout() {
        // Set the mock response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());

        // Call the method
        String responseBody = PaymentServiceTesting.makeCallout();

        // Log for debugging
        System.debug('Response Body: ' + responseBody);

        // Assertions
        System.assertNotEquals(null, responseBody, 'Response body should not be null');
        System.assert(responseBody.contains('Mock payment processed'), 'Response should contain the success message');
    }
}