@isTest
public class SharepointIntegrationHelperMockTest {
	@IsTest
    static void testSharepointIntegrationHelperMock() {
        Test.setMock(HttpCalloutMock.class, new SharepointIntegrationHelperMock());

        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://darglobal365.sharepoint.com/sites/SalesforceConnect/_api/Web/GetFileByServerRelativePath');
        req.setMethod('GET');

        Http http = new Http();
        HttpResponse res = http.send(req);

        System.assertEquals(200, res.getStatusCode(), 'Status code should be 200');
        System.assertEquals('application/json', res.getHeader('Content-Type'), 'Content-Type should be application/json');
        
        String responseBody = res.getBody();
        System.assertNotEquals(null, responseBody, 'Response body should not be null');
        System.assert(responseBody.contains('"Name":"DarImage(1).jpeg"'), 'Response body should contain the file name');
    }
}