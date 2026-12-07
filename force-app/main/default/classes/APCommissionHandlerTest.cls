@isTest
public class APCommissionHandlerTest {
    
    @testSetup
    static void setupTestData() {
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        
      	Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        Agency__c testAgency = new Agency__c(Name='Test Agency');
        Insert  testAgency;
		
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Commission_Detail__c commDetail = new Commission_Detail__c(
           Sales_Booking__c = sb.Id
        );
        insert commDetail;
        
        List<CommissionPayable__c> commissionPayables = new List<CommissionPayable__c>();
        
        CommissionPayable__c cpWithAgency = new CommissionPayable__c(
            Agency__c = testAgency.Id,
            CommissionDetail__c = commDetail.Id,  
            Commission_Amount__c = 1000.00,      
            Status__c = 'Paid'       
        );
        commissionPayables.add(cpWithAgency);
        
        CommissionPayable__c cpWithUser = new CommissionPayable__c(
            User__c = testUser.Id,
            CommissionDetail__c = commDetail.Id,  
            Commission_Amount__c = 2000.00,       
            Status__c = 'Paid'       
        );
        commissionPayables.add(cpWithUser);
        
        insert commissionPayables;
        
        // Create test Case
        Case testCase = new Case(
            AccountId = testAccount.Id,
            Status = 'New',
            Origin = 'Web'
        );
        insert testCase;
    }
    @isTest
    static void testCommissionPayableAgencySync() {
        Test.startTest();
        
        List<CommissionPayable__c> cpList = [SELECT Id, Agency__c, User__c 
                                            FROM CommissionPayable__c 
                                            WHERE Agency__c != null];
        
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        APCommissionHandler.CommissionPayableSyncCallout(cpList);
        
        Test.stopTest();
        
        // Add assertions here based on expected behavior
        // For example, verify that the queueable job was enqueued
        List<AsyncApexJob> jobs = [SELECT Id, Status FROM AsyncApexJob 
                                  WHERE ApexClass.Name = 'APCommissionHandler'];
        //System.assert(!jobs.isEmpty(), 'Expected queueable job to be created');
    }
    
    @isTest
    static void testCommissionPayableUserSync() {
        Test.startTest();
        
        List<CommissionPayable__c> cpList = [SELECT Id, Agency__c, User__c 
                                            FROM CommissionPayable__c 
                                            WHERE User__c != null];
        
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        APCommissionHandler.CommissionPayableSyncCallout(cpList);
        
        Test.stopTest();
        
        List<AsyncApexJob> jobs = [SELECT Id, Status FROM AsyncApexJob 
                                  WHERE ApexClass.Name = 'APCommissionHandler'];
      //  System.assert(!jobs.isEmpty(), 'Expected queueable job to be created');
    }
    
    @isTest
    static void testCaseAccountSync() {
        Test.startTest();
        
        List<Case> caseList = [SELECT Id, AccountId FROM Case];
        
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        APCommissionHandler.CaseAccountSyncCallout(caseList);
        APCommissionHandler.CaseAccountSyncCallout(new List<ID>{caseList[0].id});
        
        
        Test.stopTest();
        
        List<AsyncApexJob> jobs = [SELECT Id, Status FROM AsyncApexJob 
                                  WHERE ApexClass.Name = 'APCommissionHandler'];
      //  System.assert(!jobs.isEmpty(), 'Expected queueable job to be created');
    }
    
    @isTest
    static void testQueueableExecutionEmployee() {
        User testUser = [SELECT Id FROM User LIMIT 1];
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Commission_Detail__c commDetail = new Commission_Detail__c(
           Sales_Booking__c = sb.Id
        );
        insert commDetail;
        
        CommissionPayable__c cpWithUser = new CommissionPayable__c(
            User__c = testUser.Id,
            CommissionDetail__c = commDetail.Id,  
            Commission_Amount__c = 2000.00,       
            Status__c = 'Paid'       
        );
        
        
        insert cpWithUser;
        
        CommissionPayable__c cp = [SELECT Id, Agency__c, User__c 
                                            FROM CommissionPayable__c 
                                            WHERE User__c = :testUser.Id  LIMIT 1];
        Map<Id, Id> testMap = new Map<Id, Id>();
        testMap.put(UserInfo.getUserId(), testUser.Id);
        
        Test.startTest();
        
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        APCommissionHandler.CommissionPayableSyncCallout(new List<CommissionPayable__c>{cp});
        APCommissionHandler handler = new APCommissionHandler(
            new Map<Id,Id>{cp.Id => cp.User__c},
            'Employee'
        );
        handler.execute(null);
        Test.stopTest();
        
        // Add assertions based on expected behavior after execution
    }
    
    @isTest
    static void testQueueableExecutionAgency() {
        Agency__c testAgency = [SELECT Id FROM Agency__c LIMIT 1];
        Map<Id, Id> testMap = new Map<Id, Id>();
        testMap.put(UserInfo.getUserId(), testAgency.Id);
        
        Test.startTest();
        
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        System.enqueueJob(new APCommissionHandler(testMap, 'Agency'));
        
        Test.stopTest();
        
        // Add assertions based on expected behavior after execution
    }
    
    @isTest
    static void testQueueableExecutionAccount() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Map<Id, Id> testMap = new Map<Id, Id>();
        testMap.put(UserInfo.getUserId(), testAccount.Id);
        
        Test.startTest();
        
        // Mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        System.enqueueJob(new APCommissionHandler(testMap, 'Account'));
        
        Test.stopTest();
        
        // Add assertions based on expected behavior after execution
    }
    
    // Mock HTTP Response Generator class
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success"}');
            res.setStatusCode(200);
            return res;
        }
    }
}