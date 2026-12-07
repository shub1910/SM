@isTest
public class SupplierBankMasterOutboundTest {
	@testSetup
    static void setupTestData() {
        
         
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User u1 = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test.com' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
           
        );
        insert u1;
          User u2 = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test.com' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
           
        );
        insert u2;
       List<Account> testAccounts = new List<Account>();
        for (Integer i = 0; i < 2; i++) {
            Account acc = new Account(
                Name = 'Test Supplier ' + i,
                //OracleSupplierID__c = 'SUP-' + i,
				OracleSupplierID__c = '300000008108237',
                City__c = 'Dubai',
                Trade_License_Number__c = 'TL' + i,
                Bank_Account_Number__c = 'BA' + i,
                Mobile_Number__c = '1234567890',
                Email_Address__c = 'test' + i + '@email.com'
            );
            testAccounts.add(acc);
        }
        insert testAccounts;
        
        // Create Test Users
        List<User> testUsers = new List<User>();
        for (Integer i = 0; i < 2; i++) {
            User usr = new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@example.com',
                Username = 'testuser' + System.currentTimeMillis() + '@example.com',
                Alias = 'tusr' + i,
                ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                Country = 'United Arab Emirates',
                MobilePhone = '1234567890',
                OracleSupplierID__c = null
            );
            testUsers.add(usr);
        }
        insert testUsers;
        Receipt__c recepit = new Receipt__c();
        insert recepit;
        
        Case testCase = new Case(
            AccountId = testAccounts[0].Id,
            Receipt__c = recepit.id,
            Refund_Mode_Of_Payment__c = 'Bank Transfer',
            Mode_Of_Payment__c = 'Bank Transfer',
            Bank_Account_Name__c = 'Reddy 123',
            Bank_Branch__c = 'Main Branch',
            Bank_Name__c = 'Test',
            Swift_Code__c = '7486568794328',
            Account_IBAN__c = 'AE251234566132654',
            Bank_Account_Number__c = '47845358463896',
            Currency__c = 'AED'
          
        );
        insert testCase;
    }


	@isTest
    static void testSendSupplierBankFromAccountToFusion() {
        Test.startTest();
        List<String> caseIds = new List<String>();
        for (Case c : [SELECT Id FROM Case LIMIT 1]) {
            caseIds.add(c.Id);
        }
		//Account acc = [SELECT Id,OracleSupplierID__c FROM Account WHERE OracleSupplierID__c = 'SUP-0' LIMIT 1];
		//acc.OracleSupplierID__c = '300000008108237';
		//Update acc;

        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
		Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAccount());
        SupplierBankMasterOutbound.sendSupplierBankFromAccountToFusion(caseIds);
        Test.stopTest();
    }

	@IsTest
    static void testSendSupplierBankFromAgencyToFusion() {
        // Create test data
        Agency__c agency2 = new Agency__c(
            Name = 'Test Supplier 2',
            Trade_License_Number__c = 'TL67890',
            Trade_License_Expiry__c = Date.today().addYears(1),
            Country1__c = 'Afghanistan',
            Address_Line_1__c = 'Address Line 3',
            Address_Line_2__c = 'Address Line 4',
            PO_Box__c = 'PO456',
            City1__c = 'Abu Dhabi',
            IBAN_Number__c = 'IBAN67890',
            Bank_Name__c = 'Bank 2',
            Bank_Branch_Name__c = 'Branch 2',
            Bank_Account_Number__c = 'ACC67890',
            Country_Code__c = 'Afghanistan: 93',
            Company_Phone__c = '555678901',
            Company_Email__c = 'test2@example.com',
			OracleSupplierID__c = '321456'
        );
        insert agency2;

        List<Id> agencyIds = new List<Id>{agency2.Id};

        // Mock HTTP Callout
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForAgency());

        // Run the method
        Test.startTest();
        SupplierBankMasterOutbound.sendSupplierBankFromAgencyToFusion(agencyIds);
        Test.stopTest();

    }

    private class SupplierMockHttpResponseForAccount implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            //res.setBody('{"response":"Success"}');
            String body = '{"Response" : [ {"SupplierId" : 300000008108237,"BankAccountNumber" : 1910198910000023232,"SupplierSiteId" : 300000008108258,"SupplierSite" : "Dubai","BusinessUnit" : "Samana International Real Estate Development LLC","IBAN" : "AE05033008989898899901178022","SWIFT" : "SF1010303","IFSC" : "AE05033008989898899901178022","CountryCode" : "AE","CurrencyCode" : "AED","Status" : "Success","ErrorCode" : "","ErrorReason" : "","ErrorDetails" : ""}]}';
            res.setBody(body);
            return res;
        }
    }

	private class SupplierMockHttpResponseForAgency implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            //res.setBody('{"response":"Success"}');
            String body = '{"Response" : [ {"SupplierId" : 321456,"BankAccountNumber" : 1910198910000023232,"SupplierSiteId" : 300000008108258,"SupplierSite" : "Dubai","BusinessUnit" : "Samana International Real Estate Development LLC","IBAN" : "AE05033008989898899901178022","SWIFT" : "SF1010303","IFSC" : "AE05033008989898899901178022","CountryCode" : "AE","CurrencyCode" : "AED","Status" : "Success","ErrorCode" : "","ErrorReason" : "","ErrorDetails" : ""}]}';
            res.setBody(body);
            return res;
        }
    }
    
    @isTest
    static void testSendFGRSupplierBankFromAccountToFusion() {
        // Create Account with OracleSupplierID__c
        Account acc = new Account(
            Name = 'Test FGR Account',
            OracleSupplierID__c = '300000008108237'
        );
        insert acc;
    
        // Create Fixed_Guaranteed_Returns__c (FGR)
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Account__c = acc.Id,
            Account_Currency_Type__c = 'AED',
            IBAN__c = 'AE05033008989898899901178022',
            Swift_Code__c = 'SF1010303',
            FusionBranchID__c = '123',
            FusionBanknameID__c = '456',
            Account_Number__c = '1910198910000023232',
            Mode_Of_Payment__c = 'Bank Transfer'
        );
        insert fgr;
        
        FGR_Payment_Schedule__c ps = new FGR_Payment_Schedule__c(Fixed_Guaranteed_Returns__c = fgr.Id);
        insert ps;
        // Create AP_Invoice__c linked to FGR
        AP_Invoice__c invoice = new AP_Invoice__c(
            Fixed_Guaranteed_Returns__c = fgr.Id,
            FGR_Payment_Schedule__c = ps.Id // For logging purposes
        );
        insert invoice;
    
        // Prepare invoice ID list
        List<String> invoiceIds = new List<String>{invoice.Id};
    
        // Set mock for HTTP callout
        Test.setMock(HttpCalloutMock.class, new SupplierMockHttpResponseForFGR());
    
        Test.startTest();
        SupplierBankMasterOutbound.sendFGRSupplierBankFromAccountToFusion(invoiceIds);
        Test.stopTest();
    }
    private class SupplierMockHttpResponseForFGR implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            String body = '{"Response" : [ {"SupplierId" : "300000008108237","BankAccountNumber" : "1910198910000023232","SupplierSiteId" : "300000008108258","SupplierSite" : "Dubai","BusinessUnit" : "Samana International Real Estate Development LLC","IBAN" : "AE05033008989898899901178022","SWIFT" : "SF1010303","IFSC" : "AE05033008989898899901178022","CountryCode" : "AE","CurrencyCode" : "AED","Status" : "Success","ErrorCode" : "","ErrorReason" : "","ErrorDetails" : ""}]}';
            res.setBody(body);
            return res;
        }
    }
}