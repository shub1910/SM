@isTest
public class APSupplierBankSyncQueableTest {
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
        
        
        List<Case> caseList = [SELECT Id, AccountId FROM Case];
        Map<id,id> CaseAccountIdLst = new Map<id,id>();
        CaseAccountIdLst.put(caseList[0].Id, caseList[0].AccountId);
        
        APSupplierBankSyncQueable banySyncQue = new APSupplierBankSyncQueable(CaseAccountIdLst,'Account');
        System.enqueueJob(banySyncQue);
        
        APSupplierBankSyncQueable banySyncQue1 = new APSupplierBankSyncQueable(CaseAccountIdLst,'Agency');
        System.enqueueJob(banySyncQue1);
       // banySyncQue.CpaySuplierIdLst = CaseAccountIdLst; 
    }
    
}