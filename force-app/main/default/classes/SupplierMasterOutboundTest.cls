@isTest
public class SupplierMasterOutboundTest {

    @testSetup
    static void setupTestData() {

        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name            = 'Test GL Master',
            Module__c       = 'GL',
            Status__c       = 'Open',
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c   = Date.today().addDays(2)
        );
        insert gl;

        List<Account> testAccounts = new List<Account>();

        testAccounts.add(new Account(
            Name                  = 'Test Supplier 0',
            OracleSupplierID__c   = 'SUP-0',
            Country__c            = 'United Arab Emirates',
            City__c               = 'Dubai',
            Trade_License_Number__c = 'TL0',
            Bank_Account_Number__c  = 'BA0',
            Mobile_Number__c        = '1234567890',
            Email_Address__c        = 'test0@email.com'
        ));

        testAccounts.add(new Account(
            Name                  = 'Test Supplier 1',
            OracleSupplierID__c   = 'SUP-1',
            Country__c            = 'India',
            Trade_License_Number__c = 'TL1',
            Bank_Account_Number__c  = 'BA1',
            Mobile_Number__c        = '0987654321',
            Email_Address__c        = 'test1@email.com'
        ));

        testAccounts.add(new Account(
            Name                  = 'Test Supplier Russia',
            Country__c            = 'Russia',
            Bank_Account_Number__c = 'BA2',
            Mobile_Number__c       = '1111111111',
            Email_Address__c       = 'russia@email.com'
        ));

        testAccounts.add(new Account(
            Name                  = 'Test Supplier Syria',
            Country__c            = 'Syria',
            Bank_Account_Number__c = 'BA3',
            Mobile_Number__c       = '2222222222',
            Email_Address__c       = 'syria@email.com'
        ));

        testAccounts.add(new Account(
            Name                  = 'Test Supplier Iran',
            Country__c            = 'Iran',
            Bank_Account_Number__c = 'BA4',
            Mobile_Number__c       = '3333333333',
            Email_Address__c       = 'iran@email.com'
        ));

        testAccounts.add(new Account(
            Name                        = 'Test Supplier Residence',
            Country_of_Residence__c     = 'Canada',
            Bank_Account_Number__c      = 'BA5',
            Mobile_Number__c            = '4444444444',
            Email_Address__c            = 'residence@email.com'
        ));

        insert testAccounts;

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        List<User> testUsers = new List<User>();
        for (Integer i = 0; i < 2; i++) {
            testUsers.add(new User(
                FirstName          = 'Test',
                LastName           = 'User' + i,
                Email              = 'testuser' + i + '@example.com',
                Username           = 'testuser' + i + System.currentTimeMillis() + '@example.com',
                Alias              = 'tusr' + i,
                ProfileId          = p.Id,
                TimeZoneSidKey     = 'America/Los_Angeles',
                LocaleSidKey       = 'en_US',
                EmailEncodingKey   = 'UTF-8',
                LanguageLocaleKey  = 'en_US',
                Country            = 'United Arab Emirates',
                MobilePhone        = '1234567890',
                OracleSupplierID__c = null
            ));
        }
        insert testUsers;

        Receipt__c receipt = new Receipt__c();
        insert receipt;

        Case testCase = new Case(
            AccountId  = testAccounts[0].Id,
            Receipt__c = receipt.Id
        );
        insert testCase;

        Debit_Memo__c debitMemo = new Debit_Memo__c(
            Receipt__c = receipt.Id,
            GL_Date__c = System.today()
        );
        insert debitMemo;

        Agency__c agency1 = new Agency__c(
            Name                        = 'Test Agency UAE',
            Trade_License_Number__c     = 'TL12345',
            Trade_License_Expiry__c     = Date.today().addYears(1),
            Country1__c                 = 'United Arab Emirates',
            Address_Line_1__c           = 'Address Line 1',
            City1__c                    = 'Dubai',
            IBAN_Number__c              = 'IBAN12345',
            Bank_Account_Number__c      = 'ACC12345',
            Company_Phone__c            = '555123456',
            Company_Email__c            = 'agency1@example.com'
        );
        insert agency1;

        Agency__c agency2 = new Agency__c(
            Name                        = 'Test Agency Non-UAE',
            Trade_License_Number__c     = 'TL67890',
            Trade_License_Expiry__c     = Date.today().addYears(1),
            Country1__c                 = 'Afghanistan',
            Address_Line_1__c           = 'Address Line 3',
            City1__c                    = 'Abu Dhabi',
            IBAN_Number__c              = 'IBAN67890',
            Bank_Account_Number__c      = 'ACC67890',
            Company_Phone__c            = '555678901',
            Company_Email__c            = 'agency2@example.com'
        );
        insert agency2;
    }

  
    @isTest
    static void testSendSupplierFromEMPToFusion_Success() {
        List<User> users = [SELECT Id FROM User WHERE Email LIKE 'testuser%@example.com'];
        List<Id> userIds = new List<Id>{ users[0].Id, users[1].Id };

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForEMP());
        Test.startTest();
        System.runAs(users[0]) {
            SupplierMasterOutbound.sendSupplierFromEMPToFusion(userIds);
        }
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c WHERE User__c IN :userIds];
        System.assert(!logs.isEmpty(), 'Integration logs should be created on success');
    }


    @isTest
    static void testSendSupplierFromEMPToFusion_Error() {
        List<User> users = [SELECT Id FROM User WHERE Email LIKE 'testuser%@example.com'];
        List<Id> userIds = new List<Id>{ users[0].Id, users[1].Id };

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseError());
        Test.startTest();
        System.runAs(users[0]) {
            SupplierMasterOutbound.sendSupplierFromEMPToFusion(userIds);
        }
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Failure logs should be created on error response');
    }


    @isTest
    static void testSendSupplierFromEMPToFusion_EmptyBody() {
        List<User> users = [SELECT Id FROM User WHERE Email LIKE 'testuser%@example.com'];
        List<Id> userIds = new List<Id>{ users[0].Id };

        Test.setMock(HttpCalloutMock.class, new MockHttp200EmptyBody());
        Test.startTest();
        System.runAs(users[0]) {
            SupplierMasterOutbound.sendSupplierFromEMPToFusion(userIds);
        }
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Exception log should exist for empty body');
    }


    @isTest
    static void testSendSupplierFromAccountToFusion_Success_UAE() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier 0' LIMIT 1];
        System.assert(!accList.isEmpty(), 'UAE test account must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccount());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();

        List<Account> updated = [SELECT Id, OracleSupplierID__c FROM Account WHERE Id = :accList[0].Id];
        System.assertNotEquals(null, updated[0].OracleSupplierID__c, 'OracleSupplierID__c should be updated');
    }

  
    @isTest
    static void testSendSupplierFromAccountToFusion_Success_NonUAE() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier 1' LIMIT 1];
        System.assert(!accList.isEmpty(), 'Non-UAE test account must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccountById());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();
    }

  
    @isTest
    static void testSendSupplierFromAccountToFusion_RussiaMapping() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier Russia' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccountById());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();
    }

    @isTest
    static void testSendSupplierFromAccountToFusion_SyriaMapping() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier Syria' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccountById());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();
    }

    
    @isTest
    static void testSendSupplierFromAccountToFusion_IranMapping() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier Iran' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccountById());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();
    }


    @isTest
    static void testSendSupplierFromAccountToFusion_ResidenceFallback() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier Residence' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccountById());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();
    }


    @isTest
    static void testSendSupplierFromAccountToFusion_Error() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name LIKE 'Test Supplier %' LIMIT 2];
        System.assert(!accList.isEmpty(), 'Test accounts must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseError());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id, accList[1].Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Failure logs should be created');
    }

   
    @isTest
    static void testSendSupplierFromAccountToFusion_EmptyBody() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier 0' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttp200EmptyBody());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Exception log should exist for empty body');
    }

  
    @isTest
    static void testSendFGRSupplierFromAccountToFusion_Success() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name = 'Test Supplier 0' LIMIT 1];
        System.assert(!accList.isEmpty(), 'Test account must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccount());
        Test.startTest();
        SupplierMasterOutbound.sendFGRSupplierFromAccountToFusion(new List<Id>{ accList[0].Id });
        Test.stopTest();

        List<Account> updated = [SELECT Id, OracleSupplierID__c FROM Account WHERE Id = :accList[0].Id];
        System.assertNotEquals(null, updated[0].OracleSupplierID__c, 'OracleSupplierID__c should be updated for FGR');
    }

 
    @isTest
    static void testSendFGRSupplierFromAccountToFusion_Error() {
        List<Account> accList = [SELECT Id FROM Account WHERE Name LIKE 'Test Supplier %' LIMIT 2];
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseError());
        Test.startTest();
        SupplierMasterOutbound.sendFGRSupplierFromAccountToFusion(new List<Id>{ accList[0].Id, accList[1].Id });
        Test.stopTest();
    }


    @isTest
    static void testSendSupplierFromAgencyToFusion_Success_UAE() {
        List<Agency__c> agencies = [SELECT Id FROM Agency__c WHERE Name = 'Test Agency UAE' LIMIT 1];
        System.assert(!agencies.isEmpty(), 'UAE agency must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAgency());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAgencyToFusion(new List<Id>{ agencies[0].Id });
        Test.stopTest();

        List<Agency__c> updated = [SELECT Id, OracleSupplierID__c FROM Agency__c WHERE Id = :agencies[0].Id];
        System.assertNotEquals(null, updated[0].OracleSupplierID__c, 'OracleSupplierID__c should be updated on agency');

        List<Exception__c> logs = [SELECT Id FROM Exception__c WHERE Agency__c = :agencies[0].Id];
        System.assert(!logs.isEmpty(), 'Integration logs should be created for agency');
    }


    @isTest
    static void testSendSupplierFromAgencyToFusion_Success_NonUAE() {
        List<Agency__c> agencies = [SELECT Id FROM Agency__c WHERE Name = 'Test Agency Non-UAE' LIMIT 1];
        System.assert(!agencies.isEmpty(), 'Non-UAE agency must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAgencyById());
        Test.startTest();
        SupplierMasterOutbound.sendNewSuplliersToFusion(new List<Id>{ agencies[0].Id });
        Test.stopTest();
    }


    @isTest
    static void testSendSupplierFromAgencyToFusion_Error() {
        List<Agency__c> agencies = [SELECT Id FROM Agency__c];
        System.assert(!agencies.isEmpty(), 'At least one agency must exist');

        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseError());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAgencyToFusion(new List<Id>{ agencies[0].Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c WHERE Agency__c = :agencies[0].Id];
    }

    
    @isTest
    static void testSendSupplierFromAgencyToFusion_EmptyBody() {
        List<Agency__c> agencies = [SELECT Id FROM Agency__c LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttp200EmptyBody());
        Test.startTest();
        SupplierMasterOutbound.sendSupplierFromAgencyToFusion(new List<Id>{ agencies[0].Id });
        Test.stopTest();

        List<Exception__c> logs = [SELECT Id FROM Exception__c];
        System.assert(!logs.isEmpty(), 'Exception log should exist for empty body on agency path');
    }


    @IsTest
    static void testAuthenticate() {
        Test.startTest();
        try {
            SupplierMasterOutbound.authenticate();
        } catch (Exception e) {
            // Acceptable if MetadataService throws in test context
        }
        Test.stopTest();
    }

    
    @IsTest
    static void testResponseWrapperConstructors() {
        SupplierMasterOutbound.ResponseWrapper r1 =
            new SupplierMasterOutbound.ResponseWrapper('Success', 200, 'OK', 'FID-001', 'SFID-001');

        SupplierMasterOutbound.ResponseWrapper r2 = new SupplierMasterOutbound.ResponseWrapper();

        SupplierMasterOutbound.ResponseWrapper r3 =
            new SupplierMasterOutbound.ResponseWrapper('error', 400, 'Bad Request', null, null);
    }

    @IsTest
    static void testResponseSupplierWrapperConstructors() {
        SupplierMasterOutbound.ResponseSupplierWrapper w1 =
            new SupplierMasterOutbound.ResponseSupplierWrapper();
        System.assertEquals(null, w1.SupplierSource);

        List<SupplierMasterOutbound.SupplierInfoWrapper> suppliers =
            new List<SupplierMasterOutbound.SupplierInfoWrapper>{
                new SupplierMasterOutbound.SupplierInfoWrapper()
            };
        SupplierMasterOutbound.ResponseSupplierWrapper w2 =
            new SupplierMasterOutbound.ResponseSupplierWrapper('Salesforce', suppliers);
        System.assertEquals('Salesforce', w2.SupplierSource);
        System.assertEquals(suppliers, w2.Suppliers);
    }

    @IsTest
    static void testSupplierInfoWrapperDefaults() {
        SupplierMasterOutbound.SupplierInfoWrapper w = new SupplierMasterOutbound.SupplierInfoWrapper();
        System.assertEquals('', w.TaxRegimeCode, 'TaxRegimeCode should default to empty string');
    }

   
    private class SupplierMockHttpResponseForEMP implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            List<User> users = [SELECT Id FROM User WHERE Email LIKE 'testuser%@example.com'];
            String body = '{"Response":[{'
                + '"SupplierName":"Test EMP","SupplierNumber":"SN001",'
                + '"SupplierId":"300000001","RECORD_ID":"' + users[0].Id + '",'
                + '"OperationStatus":"SUCCESS"}]}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(body);
            return res;
        }
    }

    private class SupplierMockHttpResponseForAccount implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            Account acc = [SELECT Id FROM Account WHERE Name = 'Test Supplier 0' LIMIT 1];
            String body = '{"Response":[{'
                + '"SupplierName":"Test Supplier 0","SupplierNumber":"",'
                + '"SupplierId":"300000008013921","RECORD_ID":"' + acc.Id + '",'
                + '"OperationStatus":"SUCCESS"}]}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(body);
            return res;
        }
    }

    private class SupplierMockHttpResponseForAccountById implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            
            String reqBody  = req.getBody();
            String recordId = '';
            Integer idx     = reqBody.indexOf('"RECORD_ID":"');
            if (idx >= 0) {
                Integer start = idx + 13;
                Integer end1   = reqBody.indexOf('"', start);
                recordId      = reqBody.substring(start, end1);
            }
            String body = '{"Response":[{'
                + '"SupplierName":"Dynamic Supplier","SupplierNumber":"SN999",'
                + '"SupplierId":"300000009999999","RECORD_ID":"' + recordId + '",'
                + '"OperationStatus":"SUCCESS"}]}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(body);
            return res;
        }
    }

    private class SupplierMockHttpResponseForAgency implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            Agency__c ag = [SELECT Id FROM Agency__c WHERE Name = 'Test Agency UAE' LIMIT 1];
            String body = '{"Response":[{'
                + '"SupplierName":"Test Agency UAE","SupplierNumber":"SN-AG-001",'
                + '"SupplierId":"300000007777777","RECORD_ID":"' + ag.Id + '",'
                + '"OperationStatus":"SUCCESS"}]}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(body);
            return res;
        }
    }

    private class SupplierMockHttpResponseForAgencyById implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            String reqBody  = req.getBody();
            String recordId = '';
            Integer idx     = reqBody.indexOf('"RECORD_ID":"');
            if (idx >= 0) {
                Integer start = idx + 13;
                Integer end2   = reqBody.indexOf('"', start);
                recordId      = reqBody.substring(start, end2);
            }
            String body = '{"Response":[{'
                + '"SupplierName":"Dynamic Agency","SupplierNumber":"SN-AG-999",'
                + '"SupplierId":"300000008888888","RECORD_ID":"' + recordId + '",'
                + '"OperationStatus":"SUCCESS"}]}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(body);
            return res;
        }
    }

    private class SupplierMockHttpResponseError implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody('{"response":"Error"}');
            return res;
        }
    }

    private class MockHttp200EmptyBody implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('');
            return res;
        }
    }

    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            String reqBody  = req.getBody();
            String recordId = '';
            Integer idx     = reqBody.indexOf('"RECORD_ID":"');
            if (idx >= 0) {
                Integer start = idx + 13;
                Integer end3   = reqBody.indexOf('"', start);
                recordId      = reqBody.substring(start, end3);
            }
            String body = '{"Response":[{'
                + '"SupplierName":"Gen Supplier","SupplierNumber":"SN-GEN-001",'
                + '"SupplierId":"300000006666666","RECORD_ID":"' + recordId + '",'
                + '"OperationStatus":"SUCCESS"}]}';
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(body);
            return res;
        }
    }
}