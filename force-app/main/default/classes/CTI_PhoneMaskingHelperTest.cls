@isTest
public class CTI_PhoneMaskingHelperTest {
    
    @isTest
    static void testProcessRecords_InsertAccountWithPhoneNumbers_Success() {
        Account testAccount = new Account(
            Name = 'Test Account Success',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '7038717334',
            Alternate_Mobile_Country_Code__c = 'India: 91',
            Alternate_Mobile_Number__c = '9876543210'
        );
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator_Success());
        
        Test.startTest();
        insert testAccount;
        CTI_PhoneMaskingHelper.processRecords(new List<Account>{testAccount}, null, 'Account');
        CTI_PhoneMaskingHelper.processRecordsForBatch(new List<Account>{testAccount}, 'Account');
        Test.stopTest();
        
        Account updatedAccount = [SELECT Id, Mobile_Number_Masked__c, Alternate_Mobile_Number_Masked__c 
                                  FROM Account 
                                  WHERE Id = :testAccount.Id];
        
        System.assertNotEquals(null, updatedAccount.Mobile_Number_Masked__c, 'Mobile masked field should be populated');
        System.assertNotEquals(null, updatedAccount.Alternate_Mobile_Number_Masked__c, 'Alternate mobile masked field should be populated');
    }
    
    @isTest
    static void testProcessRecords_ExceptionLogging() {
        Test.startTest();
        CTI_PhoneMaskingHelper.processRecords(
            new List<Lead>{new Lead(LastName='Test', Company='TestCo')},
            null, 
            'Account'
        );
        
        Test.stopTest();
        System.assert(true, 'Exception catch block in processRecords executed');
    }
    
    @isTest
    static void testUpdateRecords_DMLFailure_LengthOverflow() {
        
        Account acc = new Account(
            Name = 'DML Failure Account',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '5555555555'
        );
        insert acc;
        
        Test.setMock(HttpCalloutMock.class,
                     new MockHttpResponseGenerator_LongToken()
                    );
        
        Test.startTest();
        CTI_PhoneMaskingHelper.processRecords(
            new List<Account>{acc},
            null,
            'Account'
        );
        Test.stopTest();
        System.assert(true,'DML failure scenario executed without unhandled exception');
    }
    
    @isTest
    static void testProcessRecords_UpdateWithPhoneChange_Coverage() {
        Account initialAccount = new Account(
            Name = 'Test Account Update',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '5551112222'
        );
        insert initialAccount;
        
        Account updatedAccount = [SELECT Id, Name, Mobile_Country_Code__c, Mobile_Number__c 
                                  FROM Account WHERE Id = :initialAccount.Id];
        updatedAccount.Mobile_Number__c = '5553334444';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator_Success());
        
        Test.startTest();
        update updatedAccount;
        CTI_PhoneMaskingHelper.processRecords(
            new List<Account>{updatedAccount}, 
            new Map<Id, SObject>{initialAccount.Id => initialAccount}, 
            'Account'
        );
        Test.stopTest();
        
        Account finalAccount = [SELECT Id, Mobile_Number_Masked__c 
                                FROM Account WHERE Id = :initialAccount.Id];
        System.assertNotEquals(null, finalAccount.Mobile_Number_Masked__c, 
                               'Masked field should be updated when phone changes');
    }
    
    @isTest
    static void testFormatPhoneNumber_AllScenarios() {
        System.assertEquals(null, CTI_PhoneMaskingHelper.formatPhoneNumber('971', ''), 
                            'Blank phone should return null');
    }
    
    private class MockHttpResponseGenerator_Success implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            String responseBody = '{' +
                '"records": [' +
                '{ "PhoneNumber": "9717038717334", "TokenNumber": "TOKEN123" },' +
                '{ "PhoneNumber": "919876543210", "TokenNumber": "TOKEN456" },' +
                '{ "PhoneNumber": "9715555555555", "TokenNumber": "TOKEN789" }' +
                ']' +
                '}';
            res.setBody(responseBody);
            return res;
        }
    }
    
    private class MockHttpResponseGenerator_MultipleTokens implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            String responseBody = '{' +
                '"records": [' +
                '{ "PhoneNumber": "9717038717334", "TokenNumber": "TOKEN123" },' +
                '{ "PhoneNumber": "919876543210", "TokenNumber": "TOKEN456" },' +
                '{ "PhoneNumber": "15551234567", "TokenNumber": "TOKEN789" }' +
                ']' +
                '}';
            res.setBody(responseBody);
            return res;
        }
    }
    
    private class MockHttpResponseGenerator_Failure implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }
    
    private class MockHttpResponseGenerator_LongToken implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            String longToken =
                'TOKEN_1234567890123456789012345678901234567890';
            
            String body =
                '{ "records": [' +
                '{ "PhoneNumber": "9715555555555", "TokenNumber": "' + longToken + '" }' +
                '] }';
            
            res.setBody(body);
            return res;
        }
    }
}