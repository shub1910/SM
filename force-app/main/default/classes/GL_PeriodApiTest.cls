@isTest
public class GL_PeriodApiTest {
	@isTest
    static void testCreateGLPeriodSuccess() {
        // Setup test data
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Test GL Period',
            Oracle_Period_Id__c = 'TestOraclePeriod1',
            LedgerId__c = 'TestLedger1',
            Module__c = 'AP',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today(),
            PeriodEndDate__c = Date.today().addDays(30)
        );
        insert glPeriod;

        // Prepare mock request data
        String requestBody = '[{' +
            '"SFID": "' + glPeriod.Id + '",' +
            '"OraclePeriodId": "TestOraclePeriod1",' +
            '"OraclePeriodName": "Test GL Period",' +
            '"LedgerId": "TestLedger1",' +
            '"Module": "AP",' +
            '"Status": "Closed",' +
            '"StartDate": "' + Date.today() + '",' +
            '"EndDate": "' + Date.today().addDays(30) + '"}]';
        
        // Mock the RestContext request and response
        Test.startTest();
        
        RestContext.response = new RestResponse();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/SyncGLPeriod'; //Request URL
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;

        // Call the method to test
        GL_PeriodApi.CreateGLPeriod();
        System.debug('RestContext.response '+RestContext.response);
        System.debug('res.responseBody.toString() '+res.responseBody.toString());

        List<GL_PeriodApi.ResponseWrapper> responseBodyNew = (List<GL_PeriodApi.ResponseWrapper>)JSON.deserialize(res.responseBody.toString(), List<GL_PeriodApi.ResponseWrapper>.class);
        System.debug('responseBodyNew '+responseBodyNew);
        // Check response
        System.assertEquals(200, responseBodyNew[0].statusCode, 'Expected response status code is 200');
        System.assert(responseBodyNew[0].message.contains('Success'), 'Expected Success in response');
        Test.stopTest();
    }

    @isTest
    static void testCreateGLPeriodSuccessCatch() {
        // Setup test data
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Test GL Period',
            Oracle_Period_Id__c = 'TestOraclePeriod1',
            LedgerId__c = 'TestLedger1',
            Module__c = 'AP',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today(),
            PeriodEndDate__c = Date.today().addDays(30)
        );
        insert glPeriod;

        // Prepare mock request data
        String requestBody = '[{' +
            '"SFID": "' + glPeriod.Id + '",' +
            '"OraclePeriodId": "TestOraclePeriod1",' +
            '"OraclePeriodName": "Test GL Period",' +
            '"LedgerId": "TestLedger1",' +
            '"Module": "AP",' +
            '"Status": "Active",' +
            '"StartDate": "' + Date.today() + '",' +
            '"EndDate": "' + Date.today().addDays(30) + '"}]';
        
        // Mock the RestContext request and response
        Test.startTest();
        
        RestContext.response = new RestResponse();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/SyncGLPeriod'; //Request URL
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;

        // Call the method to test
        GL_PeriodApi.CreateGLPeriod();
        System.debug('RestContext.response '+RestContext.response);
        System.debug('res.responseBody.toString() '+res.responseBody.toString());

        List<GL_PeriodApi.ResponseWrapper> responseBodyNew = (List<GL_PeriodApi.ResponseWrapper>)JSON.deserialize(res.responseBody.toString(), List<GL_PeriodApi.ResponseWrapper>.class);
        System.debug('responseBodyNew '+responseBodyNew);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateGLPeriodFailureDueToMissingOraclePeriodId() {
        // Setup test data
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Test GL Period',
            Oracle_Period_Id__c = 'TestOraclePeriod1',
            LedgerId__c = 'TestLedger1',
            Module__c = 'AP',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today(),
            PeriodEndDate__c = Date.today().addDays(30)
        );
        insert glPeriod;

        // Prepare mock request data with missing OraclePeriodId
        String requestBody = '[{' +
            '"SFID": "' + glPeriod.Id + '",' +
            '"OraclePeriodId": "",' +
            '"OraclePeriodName": "Test GL Period",' +
            '"LedgerId": "TestLedger1",' +
            '"Module": "AP",' +
            '"Status": "Open",' +
            '"StartDate": "' + Date.today() + '",' +
            '"EndDate": "' + Date.today().addDays(30) + '"}]';
        
        // Mock the RestContext request and response
        Test.startTest();
        
        RestContext.response = new RestResponse();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/SyncGLPeriod'; //Request URL
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;

        // Call the method to test
        GL_PeriodApi.CreateGLPeriod();
        System.debug('RestContext.response '+RestContext.response);
        System.debug('res.responseBody.toString() '+res.responseBody.toString());

        List<GL_PeriodApi.ResponseWrapper> responseBodyNew = (List<GL_PeriodApi.ResponseWrapper>)JSON.deserialize(res.responseBody.toString(), List<GL_PeriodApi.ResponseWrapper>.class);
        System.debug('responseBodyNew '+responseBodyNew);
        // Check response
        System.assertEquals(400, responseBodyNew[0].statusCode, 'Expected response status code is 400');
        System.assert(responseBodyNew[0].message.contains('OraclePeriodId is required'), 'Expected failure message for missing OraclePeriodId');
        Test.stopTest();
    }

    @isTest
    static void testCreateGLPeriodFailureDueToModule() {
        // Setup test data
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Test GL Period',
            Oracle_Period_Id__c = 'TestOraclePeriod1',
            LedgerId__c = 'TestLedger1',
            Module__c = 'AP',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today(),
            PeriodEndDate__c = Date.today().addDays(30)
        );
        insert glPeriod;

        // Prepare mock request data with missing Module
        String requestBody = '[{' +
            '"SFID": "' + glPeriod.Id + '",' +
            '"OraclePeriodId": "TestOraclePeriod1",' +
            '"OraclePeriodName": "Test GL Period",' +
            '"LedgerId": "TestLedger1",' +
            '"Module": "",' +
            '"Status": "Open",' +
            '"StartDate": "' + Date.today() + '",' +
            '"EndDate": "' + Date.today().addDays(30) + '"}]';
        
        // Mock the RestContext request and response
        Test.startTest();

        RestContext.response = new RestResponse();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/SyncGLPeriod'; //Request URL
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;

        // Call the method to test
        GL_PeriodApi.CreateGLPeriod();
        System.debug('RestContext.response '+RestContext.response);
        System.debug('res.responseBody.toString() '+res.responseBody.toString());

        List<GL_PeriodApi.ResponseWrapper> responseBodyNew = (List<GL_PeriodApi.ResponseWrapper>)JSON.deserialize(res.responseBody.toString(), List<GL_PeriodApi.ResponseWrapper>.class);
        System.debug('responseBodyNew '+responseBodyNew);
        // Check response
        System.assertEquals(400, responseBodyNew[0].statusCode, 'Expected response status code is 400');
        System.assert(responseBodyNew[0].message.contains('Module is Required'), 'Expected failure message for missing Module');
        Test.stopTest();
    }

    @isTest
    static void testCreateGLPeriodFailureDueToStatus() {
        // Setup test data
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Test GL Period',
            Oracle_Period_Id__c = 'TestOraclePeriod1',
            LedgerId__c = 'TestLedger1',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today(),
            PeriodEndDate__c = Date.today().addDays(30)
        );
        insert glPeriod;

        // Prepare mock request data with missing Module
        String requestBody = '[{' +
            '"SFID": "' + glPeriod.Id + '",' +
            '"OraclePeriodId": "TestOraclePeriod1",' +
            '"OraclePeriodName": "Test GL Period",' +
            '"LedgerId": "TestLedger1",' +
            '"Module": "GL",' +
            '"Status": "",' +
            '"StartDate": "' + Date.today() + '",' +
            '"EndDate": "' + Date.today().addDays(30) + '"}]';
        
        // Mock the RestContext request and response
        Test.startTest();

        RestContext.response = new RestResponse();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/SyncGLPeriod'; //Request URL
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;

        // Call the method to test
        GL_PeriodApi.CreateGLPeriod();
        System.debug('RestContext.response '+RestContext.response);
        System.debug('res.responseBody.toString() '+res.responseBody.toString());

        List<GL_PeriodApi.ResponseWrapper> responseBodyNew = (List<GL_PeriodApi.ResponseWrapper>)JSON.deserialize(res.responseBody.toString(), List<GL_PeriodApi.ResponseWrapper>.class);
        System.debug('responseBodyNew '+responseBodyNew);
        // Check response
        System.assertEquals(400, responseBodyNew[0].statusCode, 'Expected response status code is 400');
        System.assert(responseBodyNew[0].message.contains('Status is Mandatory'), 'Expected failure message for missing Module');
        Test.stopTest();
    }

    @isTest
    static void testCreateGLPeriodFailureDueToInvalidSFID() {
        // Prepare mock request data with non-existing SFID
        String requestBody = '[{' +
            '"SFID": "nonExistingSFID",' +
            '"OraclePeriodId": "TestOraclePeriod1",' +
            '"OraclePeriodName": "Test GL Period",' +
            '"LedgerId": "TestLedger1",' +
            '"Module": "AP",' +
            '"Status": "Active",' +
            '"StartDate": "' + Date.today() + '",' +
            '"EndDate": "' + Date.today().addDays(30) + '"}]';
        
        // Mock the RestContext request and response
        Test.startTest();
        
        RestContext.response = new RestResponse();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/SyncGLPeriod'; //Request URL
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(requestBody);

        RestContext.request = req;
        RestContext.response = res;

        // Call the method to test
        GL_PeriodApi.CreateGLPeriod();
        System.debug('RestContext.response '+RestContext.response);
        System.debug('res.responseBody.toString() '+res.responseBody.toString());

        List<GL_PeriodApi.ResponseWrapper> responseBodyNew = (List<GL_PeriodApi.ResponseWrapper>)JSON.deserialize(res.responseBody.toString(), List<GL_PeriodApi.ResponseWrapper>.class);
        System.debug('responseBodyNew '+responseBodyNew);
        // Check response
        System.assertEquals(400, responseBodyNew[0].statusCode, 'Expected response status code is 400');
        System.assert(responseBodyNew[0].message.contains('Provided SFID do not exist in Salesforce.'), 'Expected failure message for invalid SFID');
        
        Test.stopTest();
    }
}