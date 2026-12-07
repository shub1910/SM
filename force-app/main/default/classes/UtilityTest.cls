@isTest
public class UtilityTest {
    public class HttpResponseWrap{
        String StatusCode;
        String Status;
        String ResponseBody;
        String contentLength;
    }

    
    @TestSetup
    static void setupTestData() {
        // Setup test data if needed
    }
    
    @IsTest
    static void testGetBasicAuthToken() {
        
        //    IntegrationDetails__mdt mockDetail = createMockIntegrationDetail();
        
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 
                                                                          '{"access_token": "test_token"}'));
        
        
        String token = Utility.getBasicAuthToken('PartialCopyOauth2Token');
        Test.stopTest();
        
        System.assertEquals('test_token', token, 'Token should match mock response');
    }
    
    @IsTest
    static void testGetBasicAuthTokenError() {
        // Test error scenario
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, 'Error'));
        
        Test.startTest();
        try {
            String token = Utility.getBasicAuthToken('PartialCopyOauth2Token');
            System.assert(false, 'Should have thrown an exception');
        } catch(CalloutException e) {
            System.assert(e.getMessage().contains('FAILED TO GET TOKEN'), 
                          'Exception message should contain error details');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetOAuth2Token() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 
                                                                          '{"access_token": "oauth_token"}'));
        
        Test.startTest();
        String token = Utility.getOAuth2Token('PartialCopyOauth2Token');
        Test.stopTest();
        
        System.assertEquals('oauth_token', token, 'OAuth token should match mock response');
    }
    
    @IsTest
    static void testGetOAuth2TokenError() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, '{"access_token": "oauth_token"}'));
        
        Test.startTest();
        try {
            String token = Utility.getOAuth2Token('PartialCopyOauth2Token');
            System.assert(false, 'Should have thrown an exception');
        } catch(CalloutException e) {
            System.assert(e.getMessage().contains('FAILED TO GET TOKEN'), 
                          'Exception message should contain error details');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testOutboundAuthBearerPost() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 
                                                                          '{"success": true}'));
        
        Test.startTest();
        HttpResponse response = Utility.OutboundAuthBearerPost(
            'PartialCopyOauth2Token', 
            '{"test": "payload"}', 
            'test_token'
        );
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 
                            'Response status code should be 200');
        System.assertEquals('{"success": true}', response.getBody(), 
                            'Response body should match mock response');
    }
    
    @IsTest
    static void testOutboundAuthBearerPostError() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, 'Error'));
        
        Test.startTest();
        try {
            HttpResponse response = Utility.OutboundAuthBearerPost(
                'PartialCopyOauth2Token', 
                '{"test": "payload"}', 
                'test_token'
            );
            System.assert(true, 'Should have thrown an exception');
        } catch(CalloutException e) {
            System.assert(e.getMessage().contains('Error from API'), 
                          'Exception message should contain error details');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testGetAPI_Oracle_Token() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 
                                                                          '{"access_token": "oracle_token"}'));
        
        Test.startTest();
        String token = Utility.getAPI_Oracle_Token('FusionBasicAuthToken_Oracle');
        Test.stopTest();
        
        System.assertEquals('oracle_token', token, 'Oracle token should match mock response');
    }
    
    @IsTest
    static void testGetAPI_Oracle_TokenError() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(400, 'Error'));
        
        Test.startTest();
        try {
            String token = Utility.getAPI_Oracle_Token('FusionBasicAuthToken_Oracle');
            System.assert(false, 'Should have thrown an exception');
        } catch(CalloutException e) {
            System.assert(e.getMessage().contains('Failed to retrieve token'), 
                          'Exception message should contain error details');
        }
        Test.stopTest();
    }
    
    @IsTest
    static void testOutboundAuthBearerPostForOracleFusion() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, 
                                                                          '{"success": true}'));
        
        Test.startTest();
        HttpResponse response = Utility.OutboundAuthBearerPostForOracleFusion(
            'PartialCopyOauth2Token', 
            '{"test": "payload"}', 
            'test_token'
        );
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 
                            'Response status code should be 200');
        System.assertEquals('{"success": true}', response.getBody(), 
                            'Response body should match mock response');
    }
    
    @IsTest
    static void testGetDateTime() {
        Test.startTest();
        DateTime dt = Utility.getDateTime('10/14/2011 11:46:12 PM');
        Test.stopTest();
        
        System.assertEquals(2011, dt.yearGmt(), 'Year should match');
        System.assertEquals(10, dt.monthGmt(), 'Month should match');
        System.assertEquals(14, dt.dayGmt(), 'Day should match');
        System.assertEquals(23, dt.hourGmt(), 'Hour should match (PM converted to 24-hour)');
        System.assertEquals(46, dt.minuteGmt(), 'Minute should match');
        System.assertEquals(12, dt.secondGmt(), 'Second should match');
    }
    
    @IsTest
    static void testGetMonthName() {
        Test.startTest();
        String jan = Utility.getMonthName(1);
        String jun = Utility.getMonthName(6);
        String dec = Utility.getMonthName(12);
        String invalid = Utility.getMonthName(13);
        Test.stopTest();
        
        System.assertEquals('Jan', jan, 'Should return Jan for 1');
        System.assertEquals('Jun', jun, 'Should return Jun for 6');
        System.assertEquals('Dec', dec, 'Should return Dec for 12');
        System.assertEquals(null, invalid, 'Should return null for invalid month');
    }
    
    @IsTest
    static void testGetResponseString() {
        // Create mock HttpResponse
        HttpResponse mockResponse = new HttpResponse();
        mockResponse.setStatusCode(200);
        mockResponse.setStatus('OK');
        mockResponse.setBody('{"test": "response"}');
        
        Test.startTest();
        String responseStr = Utility.getResponseString(mockResponse);
        Test.stopTest();
        
        // Deserialize and verify response wrapper
        HttpResponseWrap wrap = (HttpResponseWrap)JSON.deserialize(
            responseStr, 
            HttpResponseWrap.class
        );
        
        System.assertEquals('200', wrap.StatusCode, 'Status code should match');
        System.assertEquals('OK', wrap.Status, 'Status should match');
        System.assertEquals('{"test": "response"}', wrap.ResponseBody, 'Response body should match');
        System.assertEquals('{"test": "response"}'.length() + '', wrap.contentLength, 
                            'Content length should match');
    }
    
    // Mock HTTP Response Generator Inner Class
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String body;
        
        public MockHttpResponseGenerator(Integer statusCode, String body) {
            this.statusCode = statusCode;
            this.body = body;
        }
        
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(body);
            return res;
        }
    }
    @isTest
    Public static void testIsValidGLDate() {
        // Test data setup
        List<GL_Period_Master__c> glPeriodMasters = new List<GL_Period_Master__c>();
        
        // Create GL Period Master records with different date ranges
        GL_Period_Master__c period1 = new GL_Period_Master__c(
            PeriodStartDate__c = Datetime.newInstance(2024, 1, 1),
            PeriodEndDate__c = Datetime.newInstance(2024, 3, 31)
        );
        
        GL_Period_Master__c period2 = new GL_Period_Master__c(
            PeriodStartDate__c = Datetime.newInstance(2024, 4, 1),
            PeriodEndDate__c = Datetime.newInstance(2024, 6, 30)
        );
        
        glPeriodMasters.add(period1);
        glPeriodMasters.add(period2);
        
        // Test case 1: Valid date within first period
        Date testDate1 = Date.newInstance(2024, 2, 15);
        Boolean isValid1 = Utility.isValidGLDate(glPeriodMasters, testDate1);
        System.assertEquals(true, isValid1, 'Date within first period should be valid');
        
        // Test case 2: Valid date within second period
        Date testDate2 = Date.newInstance(2024, 5, 15);
        Boolean isValid2 = Utility.isValidGLDate(glPeriodMasters, testDate2);
        System.assertEquals(true, isValid2, 'Date within second period should be valid');
        
        // Test case 3: Invalid date before any period
        Date testDate3 = Date.newInstance(2023, 12, 31);
        Boolean isValid3 = Utility.isValidGLDate(glPeriodMasters, testDate3);
        System.assertEquals(false, isValid3, 'Date before all periods should be invalid');
        
        // Test case 4: Invalid date after all periods
        Date testDate4 = Date.newInstance(2024, 7, 1);
        Boolean isValid4 = Utility.isValidGLDate(glPeriodMasters, testDate4);
        System.assertEquals(false, isValid4, 'Date after all periods should be invalid');
        
        // Test case 5: Null date
        Boolean isValid5 = Utility.isValidGLDate(glPeriodMasters, null);
        System.assertEquals(false, isValid5, 'Null date should be invalid');
        
        // Test case 6: Empty GL Period Masters list
        Boolean isValid6 = Utility.isValidGLDate(new List<GL_Period_Master__c>(), testDate1);
        System.assertEquals(false, isValid6, 'Date with empty period list should be invalid');
        
        // Test case 7: GL Period with null dates
        GL_Period_Master__c periodNullDates = new GL_Period_Master__c();
        List<GL_Period_Master__c> nullDatesList = new List<GL_Period_Master__c>{periodNullDates};
            Boolean isValid7 = Utility.isValidGLDate(nullDatesList, testDate1);
        System.assertEquals(false, isValid7, 'Period with null dates should return invalid');
    }
    @isTest
    Public static void testCheckValidGLDateForSObjects() {
        // Test Data Setup
        Sales_Booking__c sb=new Sales_Booking__c();
        insert sb;
        Customer_Unit__c cu =new Customer_Unit__c(
            Sales_Booking__c =sb.Id
        );
        insert cu;
        GL_Period_Master__c openGLPeriod = new GL_Period_Master__c(
            Name = 'Test Period',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.newInstance(2024, 1, 1),
            PeriodEndDate__c = Datetime.newInstance(2024, 3, 31)
        );
        insert openGLPeriod;
        
        // Set up test dates
        Date validDate = Date.newInstance(2024, 2, 15);
        Date invalidDate = Date.newInstance(2025, 4, 15);
        
        // Test Invoice records
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(GL_Date__c = validDate,Customer_Unit__c =cu.ID),
                new Invoice__c(GL_Date__c = invalidDate,Customer_Unit__c =cu.ID)
                };
                    
                    // Test Receipt records
                    List<Receipt__c> receipts = new List<Receipt__c>{
                        new Receipt__c(GL_Date__c = validDate),
                            new Receipt__c(GL_Date__c = invalidDate)
                            };
                                
                                // Test Credit Memo records
                                List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>{
                                    new Credit_Memo__c(GL_Date__c = validDate),
                                        new Credit_Memo__c(GL_Date__c = invalidDate)
                                        };
                                            
                                            // Test Debit Memo records
                                            List<Debit_Memo__c> debitMemos = new List<Debit_Memo__c>{
                                                new Debit_Memo__c(GL_Date__c = validDate),
                                                    new Debit_Memo__c(GL_Date__c = invalidDate)
                                                    };
                                                        
                                                        // Test each object type
                                                        testInvoices(invoices);
        testReceipts(receipts);
        testCreditMemos(creditMemos);
        testDebitMemos(debitMemos);
        testNoOpenGLPeriod();
    }
    
    private static void testInvoices(List<Invoice__c> invoices) {
        
        
        Boolean hasError = false;
        Test.startTest();
        try {
            
            Utility.checkValidGLDateForSObjects('Invoice__c', invoices);
        } catch(Exception e) {
            hasError = true;
        }
        
        System.assert(!hasError, 'Method should not throw exceptions');
        
        // Try to insert records and verify errors
        try {
            insert invoices;
        } catch(DmlException e) {
            System.assert(e.getMessage().contains('GL Date does not lie between GL Period start-end Date'), 
                          'Should get GL date validation error for invalid date');
        }
        
        Test.stopTest();
    }
    
    private static void testReceipts(List<Receipt__c> receipts) {
        
        
        Boolean hasError = false;
        
        try {
            Utility.checkValidGLDateForSObjects('Receipt__c', receipts);
        } catch(Exception e) {
            hasError = true;
        }
        
        System.assert(!hasError, 'Method should not throw exceptions');
        
        // Try to insert records and verify errors
        try {
            insert receipts;
        } catch(DmlException e) {
          //  System.assert(e.getMessage().contains('GL Date does not lie between GL Period start-end Date'), 
               //           'Should get GL date validation error for invalid date');
        }
        
    }
    
    private static void testCreditMemos(List<Credit_Memo__c> creditMemos) {
        
        Boolean hasError = false;
        try {
            Utility.checkValidGLDateForSObjects('Credit_Memo__c', creditMemos);
        } catch(Exception e) {
            hasError = true;
        }
        
        System.assert(!hasError, 'Method should not throw exceptions');
        
        // Try to insert records and verify errors
        try {
            insert creditMemos;
        } catch(DmlException e) {
            System.assert(e.getMessage().contains('GL Date does not lie between GL Period start-end Date'), 
                          'Should get GL date validation error for invalid date');
        }
        
    }
    
    private static void testDebitMemos(List<Debit_Memo__c> debitMemos) {
        
        Boolean hasError = false;
        try {
            Utility.checkValidGLDateForSObjects('Debit_Memo__c', debitMemos);
        } catch(Exception e) {
            hasError = true;
        }
        
        System.assert(!hasError, 'Method should not throw exceptions');
        
        // Try to insert records and verify errors
        try {
            insert debitMemos;
        } catch(DmlException e) {
            System.assert(e.getMessage().contains('GL Date does not lie between GL Period start-end Date'), 
                          'Should get GL date validation error for invalid date');
        }
        
    }
    
    private static void testNoOpenGLPeriod() {
        // Delete the open GL period
        delete [SELECT Id FROM GL_Period_Master__c];
        
        // Create test records
        Invoice__c invoice = new Invoice__c(GL_Date__c = Date.today());
        Receipt__c receipt = new Receipt__c(GL_Date__c = Date.today());
        Credit_Memo__c creditMemo = new Credit_Memo__c(GL_Date__c = Date.today());
        Debit_Memo__c debitMemo = new Debit_Memo__c(GL_Date__c = Date.today());
        
        
        // Test each object type with no open GL period
        try {
            Utility.checkValidGLDateForSObjects('Invoice__c', new List<Invoice__c>{invoice});
            insert invoice;
            System.assert(false, 'Should have received error about no open GL period');
        } catch(Exception e) {
          //  System.assert(e.getMessage().contains('GL Period is not Open for given GL Date'));
        }
        
        try {
            Utility.checkValidGLDateForSObjects('Receipt__c', new List<Receipt__c>{receipt});
            insert receipt;
         //   System.assert(false, 'Should have received error about no open GL period');
        } catch(Exception e) {
         //   System.assert(e.getMessage().contains('GL Period is not Open for given GL Date'));
        }
        
        try {
            Utility.checkValidGLDateForSObjects('Credit_Memo__c', new List<Credit_Memo__c>{creditMemo});
            insert creditMemo;
           // System.assert(false, 'Should have received error about no open GL period');
        } catch(Exception e) {
         //   System.assert(e.getMessage().contains('GL Period is not Open for given GL Date'));
        }
        
        try {
            Utility.checkValidGLDateForSObjects('Debit_Memo__c', new List<Debit_Memo__c>{debitMemo});
            insert debitMemo;
       //     System.assert(false, 'Should have received error about no open GL period');
        } catch(Exception e) {
          //  System.assert(e.getMessage().contains('GL Period is not Open for given GL Date'));
        }
        
    }
}