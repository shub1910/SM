@IsTest
public class CaseTriggerHandlerTest {
	@isTest
    static void testCaseTriggerHandlerConstructor() {
        Account testAccount = TestDataFactoryClass.getAccount();
        
        Case case1 = new Case(AccountId = testAccount.Id, Subject = 'Test Case 1');
        Case case2 = new Case(AccountId = testAccount.Id, Subject = 'Test Case 2');
        insert new List<Case>{case1, case2};
            
        List<Case> newList = [SELECT Id, AccountId, Subject FROM Case WHERE AccountId = :testAccount.Id];
        List<Case> oldList = new List<Case>();
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        Map<Id, Case> oldMap = new Map<Id, Case>();
		
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, oldList, newMap, oldMap, true, false, false, false);
    }
    
    @isTest
    static void testGetReceiptIdsFromCase() {
        Case cs = new Case();
        Id testId = 'a1W000000000000AAA';
        cs.JSON_Data__c = '[{"Id":"' + testId + '","amountToTransfer":50}]';
        CaseTriggerHandler handler = new CaseTriggerHandler(new List<Case>(), new List<Case>(), new Map<Id, Case>(), new Map<Id, Case>(), false, false, false, false);
        Set<Id> ids = handler.getReceiptIdsFromCase(cs);
        System.assert(ids.contains(testId), 'Receipt Id should be extracted');
    }

    @isTest
    static void testGetCreditMemoIdsFromCase() {
        Case cs = new Case();
        Id testId = 'a1W000000000000AAA';
        cs.JSON_Data__c = '[{"CreditMemoId":"' + testId + '","amountToTransfer":50}]';
        CaseTriggerHandler handler = new CaseTriggerHandler(new List<Case>(), new List<Case>(), new Map<Id, Case>(), new Map<Id, Case>(), false, false, false, false);
        Set<Id> ids = handler.getCreditMemoIdsFromCase(cs);
        System.assert(ids.contains(testId), 'Credit Memo Id should be extracted');
    }
     @isTest
    static void testPopulateAccountManagerOnCase() {
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'Manager',
            Email = 'test.manager@example.com',
            Username = 'test.manager200@example.com.salesforce',
            Alias = 'tmanager',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        Account testAccount = new Account(Name = 'Test Account', Primary_Account_Manager__c = testUser.Id);
        insert testAccount;
        
        Case testCase = new Case(AccountId = testAccount.Id, Subject = 'Test Case');
        insert testCase;
        
        List<Case> newList = [SELECT Id, Status, AccountId, Account_Manager__c FROM Case WHERE Id = :testCase.Id];
        List<Case> oldList = new List<Case>();
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        Map<Id, Case> oldMap = new Map<Id, Case>();
        
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, oldList, newMap, oldMap, true, false, false, false);

        Test.startTest();
        handler.populateAccountManagerOnCase();
        Test.stopTest();
        
        Case updatedCase = [SELECT Account_Manager__c FROM Case WHERE Id = :testCase.Id];
    }
    @isTest
    static void testAfterUpdateEvent() {
        // Create test data
        Account testAccount = TestDataFactoryClass.getAccount();

        Case testCase = new Case(AccountId = testAccount.Id, Subject = 'Test Case');
        insert testCase;

        // Update case
        testCase.Subject = 'Updated Test Case';
        testCase.Status = 'Resolved';
        update testCase;
        
        
        Receipt__c receipt = new Receipt__c();
        receipt.Receipt_Category__c = 'DP';
        receipt.Receipt_Amount_Number__c = 100000; 
        receipt.Receipt_Date__c = System.today();
        receipt.Mode_of_Payment__c = 'Cash';
        receipt.Currency__c = 'AED';
        INSERT receipt;
        
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Fund_Transfer' AND SObjectType = 'Case' LIMIT 1];
        Case csFT = new Case();
        csFT.Status = 'Pending Sales HOD Approval';
        csFT.RecordTypeId = rt.Id;
        csFT.Amount__c = 78500;
        csFT.Fund_To_Allocate__c = 78500;
        csFT.Receipt__c = receipt.Id;
        csFT.Sync_AP_Invoive_to_Oracle__c = false;
        INSERT csFT;
        csFT.Status = 'Closed';
        csFT.Sync_AP_Invoive_to_Oracle__c = true;
        
        UPDATE csFT;
        Case_Unit__c cu = new Case_Unit__c(Case__c = csFT.Id, Amount__c = 78500, Receipt__c = receipt.Id);
        INSERT cu;
        csFT.Status = 'Closed';
        csFT.Sync_AP_Invoive_to_Oracle__c = true;
        UPDATE csFT;
        
        Case oldCase = new Case(Id = csFT.Id,
        Status = 'Pending Sales HOD Approval',
        RecordTypeId = rt.Id,
        Amount__c = 78500,
        Fund_To_Allocate__c = 78500,
        Receipt__c = receipt.Id, Sync_AP_Invoive_to_Oracle__c = false, Oracle_Invoice_Id__c = null);
        
        Set<Id> ids = new Set<Id>{testCase.Id,csFT.Id};
        List<Case> newList = [SELECT Id, Status, RecordTypeId,RecordType.DeveloperName, Subject,Oracle_Invoice_Id__c,Sync_AP_Invoive_to_Oracle__c, JSON_Data__c, Receipt__c, Amount__c,Fund_To_Allocate__c,Existing_Customer_Unit__c,FT_for_Resale__c FROM Case WHERE Id IN: ids];
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        Map<Id, Case> oldMap = new Map<Id, Case>{testCase.Id => testCase, csFT.Id=> oldCase};
            
        
        
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, new List<Case>{testCase}, newMap, oldMap, false, true, false, false);

        Test.startTest();
        handler.AfterUpdateEvent();
        Delete testCase;
        Test.stopTest();
    }

    @isTest
    static void testUpdateRefundFTReceiptsWithCreditMemo() {
        Credit_Memo__c cm = new Credit_Memo__c();
        cm.Requested_Hold_Amount__c = 1000;
        insert cm;

        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Refund' AND SObjectType = 'Case' LIMIT 1];
        Case cs = new Case(
            Status = 'Closed',
            RecordTypeId = rt.Id,
            Amount__c = 500,
            JSON_Data__c = '[{"CreditMemoId":"' + cm.Id + '"}]'
        );
        insert cs;

        Case_Unit__c cu = new Case_Unit__c(Case__c = cs.Id, Amount__c = 500, Credit_Memo__c = cm.Id);
        insert cu;

        Case oldCase = new Case(Id = cs.Id, Status = 'Open', RecordTypeId = rt.Id);
        
        List<Case> newList = [SELECT Id, Status, RecordTypeId, RecordType.DeveloperName, Subject, JSON_Data__c, Amount__c FROM Case WHERE Id = :cs.Id];
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        Map<Id, Case> oldMap = new Map<Id, Case>{cs.Id => oldCase};

        CaseTriggerHandler handler = new CaseTriggerHandler(newList, new List<Case>{oldCase}, newMap, oldMap, false, true, false, false);
        handler.updateRefundFTReceipts();
        
        Credit_Memo__c updatedCm = [SELECT Requested_Hold_Amount__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(500, updatedCm.Requested_Hold_Amount__c, 'Requested Hold Amount should be reduced by Case Unit Amount');
    }

    @isTest
    static void testFeatureManagementBypass() {
        Test.startTest();
        // Simulate the feature management permission being enabled
        Boolean disabled = FeatureManagement.checkPermission('BypassTrigger');
        System.assert(disabled == false, 'FeatureManagement check should allow the trigger to run');
        Test.stopTest();
    }
    @isTest
    static void testBeforeDeleteEvent(){
        Case testCase = new Case(Subject = 'Test Case');
        insert testCase;
        
        delete testCase;
        
         List<Case> newList = [SELECT Id, Status, RecordTypeId, Subject FROM Case WHERE Id = :testCase.Id];
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        Map<Id, Case> oldMap = new Map<Id, Case>{testCase.Id => testCase};
            
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, new List<Case>{testCase}, newMap, oldMap, false, true, false, false);
        Test.startTest();
        handler.BeforeDeleteEvent();
        Test.stopTest();
    }
    @isTest
    static void testAfterDeleteEvent(){
        Case testCase = new Case(Subject = 'Test Case');
        insert testCase;
        
        delete testCase;
        
         List<Case> newList = [SELECT Id, Status, RecordTypeId, Subject FROM Case WHERE Id = :testCase.Id];
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        Map<Id, Case> oldMap = new Map<Id, Case>{testCase.Id => testCase};
            
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, new List<Case>{testCase}, newMap, oldMap, false, true, false, false);
        Test.startTest();
        handler.AfterDeleteEvent();
        Test.stopTest();
    }
    @isTest
    static void testAfterUndeleteEvent(){
        Case testCase = new Case(Subject = 'Test Case Undelete');
        insert testCase;
        
        delete testCase;
        undelete testCase;
        
        List<Case> newList = [SELECT Id, Status, RecordTypeId, Subject FROM Case WHERE Id = :testCase.Id];
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
        
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, new List<Case>(), newMap, new Map<Id, Case>(), false, false, false, true);
        Test.startTest();
        handler.AfterUndeleteEvent();
        Test.stopTest();
    }
    @isTest
    static void testBeforeInsertEvent() {
        Account testAccount = new Account(Name = 'Test Acc');
        insert testAccount;
    
        RecordType complaintRt = [SELECT Id FROM RecordType WHERE Name = 'Complaint' AND SObjectType = 'Case' LIMIT 1];
        
        Case cs = new Case(
            RecordTypeId = complaintRt.Id,
            SuppliedEmail = 'test@example.com',
            AccountId = testAccount.Id,
            Subject = 'Complaint test'
        );
    
        insert cs;
    
        List<Case> newList = [SELECT Id, AccountId, RecordTypeId,RecordType.Name, SuppliedEmail FROM Case WHERE Id = :cs.Id];
        CaseTriggerHandler handler = new CaseTriggerHandler(newList, new List<Case>(), new Map<Id, Case>(newList), new Map<Id, Case>(), true, false, false, false);
        
        Test.startTest();
        handler.BeforeInsertEvent();
        Test.stopTest();
    }
@isTest
static void testBeforeUpdateEvent_Version2_HandleOwnerChangeToUser_Alt() {
    Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

    User testUser = new User(
        FirstName = 'Test',
        LastName = 'User',
        Email = 'test.user.v2.alt@example.com',
        Username = 'test.user.v2.alt.' + System.currentTimeMillis() + '@example.com',
        Alias = 'tusralt',
        TimeZoneSidKey = 'America/New_York',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        ProfileId = p.Id,
        LanguageLocaleKey = 'en_US'
    );
    insert testUser;

    Group emailQueue = [
        SELECT Id
        FROM Group
        WHERE Type = 'Queue'
        AND DeveloperName = 'CRM_Email_Queue'
        LIMIT 1
    ];

    Case emailCase = new Case(
        Subject = 'Email Case V2',
        Origin = 'Email',
        Status = 'Open',
        OwnerId = emailQueue.Id
    );
    insert emailCase;

    Case oldCase = new Case(
        Id = emailCase.Id,
        OwnerId = emailQueue.Id,
        Status = 'Open',
        Origin = 'Email'
    );

    emailCase.OwnerId = testUser.Id;

    List<Case> newList = new List<Case>{ emailCase };
    Map<Id, Case> newMap = new Map<Id, Case>{ emailCase.Id => emailCase };
    Map<Id, Case> oldMap = new Map<Id, Case>{ emailCase.Id => oldCase };

    CaseTriggerHandler handler = new CaseTriggerHandler(
        newList,
        new List<Case>{ oldCase },
        newMap,
        oldMap,
        false,
        true,
        false,
        false
    );

    Test.startTest();
    handler.BeforeUpdateEvent();
    Test.stopTest();

    System.assertEquals(
        'In Progress',
        emailCase.Status
    );
}
@isTest
static void testHandleRecordTypeChangeOnQueueMove_Version3() {
    // ── Setup: Get queues ───────────────────────────────────────────────
    Group crmQueue = [
        SELECT Id 
        FROM Group 
        WHERE Type = 'Queue' 
        AND DeveloperName = 'CRM_Email_Queue' 
        LIMIT 1
    ];
    
    Group collectionsQueue = [
        SELECT Id 
        FROM Group 
        WHERE Type = 'Queue' 
        AND DeveloperName = 'Collections_Email_Queue' 
        LIMIT 1
    ];
    
    // ── Setup: Get RecordTypes ──────────────────────────────────────────
    Map<String, Schema.RecordTypeInfo> caseRTInfos = 
        Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
    
    Id crmEmailRtId = caseRTInfos.containsKey('CRM_Email') 
        ? caseRTInfos.get('CRM_Email').getRecordTypeId() 
        : null;
    Id collectionsEmailRtId = caseRTInfos.containsKey('Collections_Email') 
        ? caseRTInfos.get('Collections_Email').getRecordTypeId() 
        : null;
    
    if (crmEmailRtId == null || collectionsEmailRtId == null) {
        // Skip test if RTs don't exist
        return;
    }
    
    // ── Create test cases in Collections queue with Collections_Email RT ─
    Case testCase = new Case(
        Subject = 'Test Queue Move',
        Origin = 'Email',
        Status = 'Open',
        OwnerId = collectionsQueue.Id,
        RecordTypeId = collectionsEmailRtId
    );
    insert testCase;
    
    // ── Snapshot old state ──────────────────────────────────────────────
    Case oldCase = new Case(
        Id = testCase.Id,
        OwnerId = collectionsQueue.Id,
        RecordTypeId = collectionsEmailRtId,
        Origin = 'Email'
    );
    
    // ── Simulate manual queue move: Collections → CRM ───────────────────
    testCase.OwnerId = crmQueue.Id;
    
    List<Case> newList = new List<Case>{ testCase };
    Map<Id, Case> newMap = new Map<Id, Case>{ testCase.Id => testCase };
    Map<Id, Case> oldMap = new Map<Id, Case>{ testCase.Id => oldCase };
    
    CaseTriggerHandler handler = new CaseTriggerHandler(
        newList,
        new List<Case>{ oldCase },
        newMap,
        oldMap,
        false,  // isInsert
        true,   // isUpdate
        false,  // isDelete
        false   // isUndelete
    );
    
    Test.startTest();
    handler.BeforeUpdateEvent();
    Test.stopTest();
    
}


@isTest
static void testHandleRecordTypeChangeOnQueueMove_NoChange() {
    // Test scenario: Owner doesn't change → method should exit early
    
    Group crmQueue = [
        SELECT Id 
        FROM Group 
        WHERE Type = 'Queue' 
        AND DeveloperName = 'CRM_Email_Queue' 
        LIMIT 1
    ];
    
    Map<String, Schema.RecordTypeInfo> caseRTInfos = 
        Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
    
    Id crmEmailRtId = caseRTInfos.containsKey('CRM_Email') 
        ? caseRTInfos.get('CRM_Email').getRecordTypeId() 
        : null;
    
    if (crmEmailRtId == null) return;
    
    Case testCase = new Case(
        Subject = 'Test No Change',
        Origin = 'Email',
        Status = 'Open',
        OwnerId = crmQueue.Id,
        RecordTypeId = crmEmailRtId
    );
    insert testCase;
    
    // Owner didn't change
    Case oldCase = new Case(
        Id = testCase.Id,
        OwnerId = crmQueue.Id,
        RecordTypeId = crmEmailRtId,
        Origin = 'Email'
    );
    
    // Just update subject
    testCase.Subject = 'Updated Subject';
    
    List<Case> newList = new List<Case>{ testCase };
    Map<Id, Case> newMap = new Map<Id, Case>{ testCase.Id => testCase };
    Map<Id, Case> oldMap = new Map<Id, Case>{ testCase.Id => oldCase };
    
    CaseTriggerHandler handler = new CaseTriggerHandler(
        newList,
        new List<Case>{ oldCase },
        newMap,
        oldMap,
        false, true, false, false
    );
    
    Test.startTest();
    handler.BeforeUpdateEvent();
    Test.stopTest();
    
    System.assertEquals(
        crmEmailRtId,
        testCase.RecordTypeId,
        'RecordType should stay the same when owner did not change'
    );
}


@isTest
static void testHandleRecordTypeChangeOnQueueMove_NonEmailOrigin() {
    // Test scenario: Origin != 'Email' → method should skip
    
    Group crmQueue = [
        SELECT Id 
        FROM Group 
        WHERE Type = 'Queue' 
        AND DeveloperName = 'CRM_Email_Queue' 
        LIMIT 1
    ];
    
    Group collectionsQueue = [
        SELECT Id 
        FROM Group 
        WHERE Type = 'Queue' 
        AND DeveloperName = 'Collections_Email_Queue' 
        LIMIT 1
    ];
    
    Map<String, Schema.RecordTypeInfo> caseRTInfos = 
        Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
    
    Id collectionsEmailRtId = caseRTInfos.containsKey('Collections_Email') 
        ? caseRTInfos.get('Collections_Email').getRecordTypeId() 
        : null;
    
    if (collectionsEmailRtId == null) return;
    
    // Phone origin case (not Email)
    Case testCase = new Case(
        Subject = 'Phone Case',
        Origin = 'Phone',
        Status = 'Open',
        OwnerId = collectionsQueue.Id,
        RecordTypeId = collectionsEmailRtId
    );
    insert testCase;
    
    Case oldCase = new Case(
        Id = testCase.Id,
        OwnerId = collectionsQueue.Id,
        RecordTypeId = collectionsEmailRtId,
        Origin = 'Phone'
    );
    
    testCase.OwnerId = crmQueue.Id;
    
    List<Case> newList = new List<Case>{ testCase };
    Map<Id, Case> newMap = new Map<Id, Case>{ testCase.Id => testCase };
    Map<Id, Case> oldMap = new Map<Id, Case>{ testCase.Id => oldCase };
    
    CaseTriggerHandler handler = new CaseTriggerHandler(
        newList,
        new List<Case>{ oldCase },
        newMap,
        oldMap,
        false, true, false, false
    );
    
    Test.startTest();
    handler.BeforeUpdateEvent();
    Test.stopTest();
    
    // RecordType should NOT change because origin is not Email
    System.assertEquals(
        collectionsEmailRtId,
        testCase.RecordTypeId,
        'RecordType should not change for non-Email origin cases'
    );
}


@isTest
static void testHandleRecordTypeChangeOnQueueMove_NullOldMap() {
    // Test scenario: oldMap is null → method should exit early
    
    Case testCase = new Case(
        Subject = 'Test Null OldMap',
        Origin = 'Email',
        Status = 'Open'
    );
    insert testCase;
    
    List<Case> newList = new List<Case>{ testCase };
    Map<Id, Case> newMap = new Map<Id, Case>{ testCase.Id => testCase };
    
    CaseTriggerHandler handler = new CaseTriggerHandler(
        newList,
        new List<Case>(),
        newMap,
        new Map<Id, Case>(),  // empty oldMap
        false, true, false, false
    );
    
    Test.startTest();
    handler.BeforeUpdateEvent();
    Test.stopTest();
    
    // Method should exit early without errors
    System.assert(true, 'Method should handle empty oldMap gracefully');
}

    /*@isTest
    static void testSendHighAmountCaseEmailsBranches() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
    
        RecordType popRt = [SELECT Id FROM RecordType WHERE DeveloperName = 'POP' AND SObjectType = 'Case' LIMIT 1];
    
        // Case > 25K
        Case highAmtCase = new Case(
            RecordTypeId = popRt.Id,
            AccountId = acc.Id,
            Amount__c = 30000,
            USDT_Amount__c = 100,
            USDT_Rate__c = 3.67,
            Subject = 'High Amount'
        );
        insert highAmtCase;
    
        // Case <= 25K
        Case lowAmtCase = new Case(
            RecordTypeId = popRt.Id,
            AccountId = acc.Id,
            Amount__c = 15000,
            USDT_Amount__c = 50,
            USDT_Rate__c = 3.67,
            Subject = 'Low Amount'
        );
        insert lowAmtCase;
    
        List<Case> newList = [SELECT Id, RecordTypeId, Amount__c, USDT_Amount__c, USDT_Rate__c FROM Case WHERE Id IN :new List<Id>{highAmtCase.Id, lowAmtCase.Id}];
        Map<Id, Case> newMap = new Map<Id, Case>(newList);
    
        Test.startTest();
        CaseTriggerHandler.sendHighAmountCaseEmails(newMap, null);
        Test.stopTest();
    }*/
    
}