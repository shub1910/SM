@IsTest
public class CampaignCallServiceTest {
    private static final String CAMPAIGN_DETAILS_OBJECT_API = 'Campaign_Details__c';
    private static final String CAMPAIGN_NAME_FIELD_API = 'Campaign_Name__c';
    private static final String CONTACT_LIST_ID_FIELD_API = 'Contact_List_Id__c';
    private static final String CAMPAIGN_ID_FIELD_API = 'Campaign_Id__c';

    private static final String TEST_ROBO_CAMPAIGN_NAME = 'Robo - Advance Promo Accounts';
    private static final String TEST_PREVIEW_CAMPAIGN_NAME = 'Preview - Campaign';
    private static final String TEST_OVERDUE_CURRENT_DUE_NAME = 'Robocall Overdue + Current Due';
    private static final String TEST_AI_ROBO_CAMPAIGN_NAME = 'AI Robo - Advance Promo Accounts';
    private static final String TEST_AI_OVERDUE_CURRENT_DUE_NAME = 'AI Robocall Overdue + Current Due';
    private static final String TEST_CONTACT_LIST_ID = '567aa-fdfd-89098-af765-jk45678';
    private static final String TEST_CAMPAIGN_ID = 'campaign-id-12345';

    @IsTest
    static void testGetCampaignDetailsByCampaignName() {
        insertCampaignDetail(TEST_ROBO_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);

        Test.startTest();
        CampaignCallService.CampaignDetailsInfo found = CampaignCallService.getCampaignDetailsByCampaignName(TEST_ROBO_CAMPAIGN_NAME);
        CampaignCallService.CampaignDetailsInfo notFound = CampaignCallService.getCampaignDetailsByCampaignName('No Such Campaign');
        Test.stopTest();

        System.assertEquals(TEST_CONTACT_LIST_ID, found.callQueueId);
        System.assertEquals(null, notFound);
    }

    @IsTest
    static void testPicklistAndBucketMethods() {
        createCollectionCallingList(null, 'Callback Request', '31-60');

        Test.startTest();
        String notes = CampaignCallService.getImportantNotes();
        List<CampaignCallService.PicklistOption> outcomes = CampaignCallService.getCallOutcomePicklistValues();
        List<CampaignCallService.PicklistOption> buckets = CampaignCallService.getOverdueBucketValues();
        Test.stopTest();

        System.assertNotEquals(null, notes);
        System.assertNotEquals(null, outcomes);
        System.assert(!buckets.isEmpty());
    }

    @IsTest
    static void testGetCallingRecordsPaginatedPreviewBaseQuery() {
        createCollectionCallingList(null, 'Callback Request', '1-30');
        createCollectionCallingList(null, 'Not Interested', '1-30');
        createCollectionCallingList('Answered', 'Callback Request', '1-30');

        Test.startTest();
        CampaignCallService.PaginatedResponse result = CampaignCallService.getCallingRecordsPaginated(
            TEST_PREVIEW_CAMPAIGN_NAME, 0, 50, '', '', '', '', '', '', '', null, '', ''
        );
        Test.stopTest();

        System.assertNotEquals(null, result.records);
    }

    @IsTest
    static void testGetCallingRecordsPaginatedRoboBaseQueryAndSpecificNames() {
        Id roboId = createCollectionCallingList('Answered', null, '61-90');
        Calling_List__c roboRecord = [SELECT Name FROM Calling_List__c WHERE Id = :roboId];

        Test.startTest();
        CampaignCallService.PaginatedResponse result = CampaignCallService.getCallingRecordsPaginated(
            TEST_ROBO_CAMPAIGN_NAME, 0, 50, '', '', '', '', '', '', '',
            new List<String>{ roboRecord.Name }, '', ''
        );
        Test.stopTest();

        System.assertEquals(1, result.records.size());
        System.assertEquals(roboId, result.records[0].Id);
    }

    @IsTest
    static void testGetCallingRecordsPaginatedForAICampaign() {
        // AI campaigns share the same base fields; verifies the AI status/batch fields
        // are included in the SOQL without throwing and records are still returned.
        createCollectionCallingList('Answered', null, '61-90');

        Test.startTest();
        CampaignCallService.PaginatedResponse result = CampaignCallService.getCallingRecordsPaginated(
            TEST_AI_ROBO_CAMPAIGN_NAME, 0, 50, '', '', '', '', '', '', '', null, '', ''
        );
        Test.stopTest();

        System.assertNotEquals(null, result.records);
    }

    @IsTest
    static void testGetCallingRecordsPaginatedFilterBranchesAndInvalidCampaign() {
        createCollectionCallingList(null, 'Callback Request', '91-120');

        Test.startTest();
        CampaignCallService.PaginatedResponse filteredResult = CampaignCallService.getCallingRecordsPaginated(
            TEST_PREVIEW_CAMPAIGN_NAME, 0, 50,
            'No Matching Calling List', 'No Matching Customer', 'No Matching Unit',
            'No Matching Project', 'No Matching Manager', 'No Matching Outcome', 'No Matching Bucket',
            null, '>=', '1000'
        );

        CampaignCallService.PaginatedResponse invalidResult = CampaignCallService.getCallingRecordsPaginated(
            'Invalid Campaign', 0, 50, '', '', '', '', '', '', '', null, '', ''
        );
        Test.stopTest();

        System.assertEquals(0, filteredResult.records.size());
        System.assertEquals(0, invalidResult.totalCount);
    }

    @IsTest
    static void testGetAllSelectableRecordIdsRoboAndAIAndInvalid() {
        createCollectionCallingList(null, null, '1-30');

        Test.startTest();
        List<Id> roboIds = CampaignCallService.getAllSelectableRecordIds(
            TEST_ROBO_CAMPAIGN_NAME, '', '', '', '', '', '', '', null, '', ''
        );
        List<Id> aiIds = CampaignCallService.getAllSelectableRecordIds(
            TEST_AI_ROBO_CAMPAIGN_NAME, '', '', '', '', '', '', '', null, '', ''
        );
        List<Id> invalidIds = CampaignCallService.getAllSelectableRecordIds(
            'Invalid Campaign', '', '', '', '', '', '', '', null, '', ''
        );
        Test.stopTest();

        System.assert(!roboIds.isEmpty());
        System.assert(!aiIds.isEmpty());
        System.assertEquals(0, invalidIds.size());
    }

    @IsTest
    static void testStartCampaignCreatesRoboHistoryAndUpdatesCallingList() {
        insertCampaignDetail(TEST_ROBO_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);

        Id callingListId = createCollectionCallingList('Answered', null, '1-30');
        createCollectionCallingList('Answered', null, '1-30');

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new StartCampaignSuccessMock(TEST_ROBO_CAMPAIGN_NAME));

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_ROBO_CAMPAIGN_NAME,
            'client-supplied-id-should-be-ignored',
            new List<Id>{ callingListId }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<Campaign_History__c> histories = [SELECT Id FROM Campaign_History__c WHERE Calling_List__c = :callingListId];
        System.assertEquals(1, histories.size());
    }

    @IsTest
    static void testStartCampaignCreatesPreviewHistoryAndUpdatesCallingList() {
        insertCampaignDetail(TEST_PREVIEW_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);

        Id callingListId = createCollectionCallingList(null, 'Callback Request', '1-30');

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new StartCampaignSuccessMock(TEST_PREVIEW_CAMPAIGN_NAME));

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_PREVIEW_CAMPAIGN_NAME,
            null,
            new List<Id>{ callingListId }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
    }

    @IsTest
    static void testStartCampaignAISingleCampaignNoDetailsRequired() {
        // Deliberately do NOT insert a Campaign_Details__c record for the AI campaign -
        // AI campaigns must work without one, per the Samana webhook design.
        Id callingListId = createCollectionCallingList('Answered', null, '1-30');

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new SamanaAISuccessMock(TEST_AI_ROBO_CAMPAIGN_NAME));

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_AI_ROBO_CAMPAIGN_NAME,
            null,
            new List<Id>{ callingListId }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);

        Calling_List__c updated = [SELECT AI_Campaign_Status_Robo__c, AI_Campaign_Batch_Robo__c FROM Calling_List__c WHERE Id = :callingListId];
        System.assertEquals('Campaign Initiated', updated.AI_Campaign_Status_Robo__c);
        System.assertNotEquals(null, updated.AI_Campaign_Batch_Robo__c);
    }

    @IsTest
    static void testStartCampaignNoEligibleAndValidation() {
        insertCampaignDetail(TEST_ROBO_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new StartCampaignSuccessMock(TEST_ROBO_CAMPAIGN_NAME));

        Test.startTest();
        CampaignCallService.CampaignStartResponse noEligibleResult = CampaignCallService.startCampaign(
            TEST_ROBO_CAMPAIGN_NAME,
            null,
            new List<Id>{ UserInfo.getUserId() }
        );
        Test.stopTest();

        System.assertEquals(false, noEligibleResult.success);
        System.assertEquals(0, noEligibleResult.processedRecordCount);
    }

    @IsTest
    static void testStartCampaignBlankOptypeAndEmptyIdsThrow() {
        Test.startTest();
        try {
            CampaignCallService.startCampaign('', null, new List<Id>{ UserInfo.getUserId() });
            System.assert(false, 'Expected exception for blank optype');
        } catch (AuraHandledException e) {
            System.assert(true);
        }

        try {
            CampaignCallService.startCampaign(TEST_ROBO_CAMPAIGN_NAME, null, new List<Id>());
            System.assert(false, 'Expected exception for empty record ids');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void testStartCampaignCalloutFailureStillQueues() {
        insertCampaignDetail(TEST_ROBO_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);

        Id callingListId = createCollectionCallingList('Answered', null, '1-30');

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new StartCampaignFailureMock());

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_ROBO_CAMPAIGN_NAME,
            null,
            new List<Id>{ callingListId }
        );
        Test.stopTest();

        // Record is still marked queued/initiated even though the downstream callout failed,
        // since the callout happens async in the batch's finish() step, not synchronously here.
        System.assertEquals(true, result.success);
    }

    @IsTest
    static void testStartCampaignRoutedOverdueCurrentDue() {
        insertCampaignDetail(TEST_OVERDUE_CURRENT_DUE_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);
        insertCampaignDetail('Robo - Current month upcoming due Acc', 'queue-current-month', 'campaign-current-month');
        insertCampaignDetail('Robo - Overdue Accounts', 'queue-overdue', 'campaign-overdue');

        Id bothDueId = createCollectionCallingList('Answered', null, '1-30', 100, 200);
        Id currentMonthOnlyId = createCollectionCallingList('Answered', null, '1-30', 100, 0);
        Id overdueOnlyId = createCollectionCallingList('Answered', null, '1-30', 0, 200);
        Id neitherId = createCollectionCallingList('Answered', null, '1-30', 0, 0);

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new GenericSuccessMock());

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_OVERDUE_CURRENT_DUE_NAME,
            null,
            new List<Id>{ bothDueId, currentMonthOnlyId, overdueOnlyId, neitherId }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals(3, result.processedRecordCount);
    }

    @IsTest
    static void testStartCampaignRoutedAIOverdueCurrentDueNoDetailsRequired() {
        // No Campaign_Details__c records inserted at all for any AI sub-campaign name -
        // AI routing must not require them.
        Id bothDueId = createCollectionCallingList('Answered', null, '1-30', 100, 200);
        Id currentMonthOnlyId = createCollectionCallingList('Answered', null, '1-30', 100, 0);
        Id overdueOnlyId = createCollectionCallingList('Answered', null, '1-30', 0, 200);
        Id neitherId = createCollectionCallingList('Answered', null, '1-30', 0, 0);

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new GenericSuccessMock());

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_AI_OVERDUE_CURRENT_DUE_NAME,
            null,
            new List<Id>{ bothDueId, currentMonthOnlyId, overdueOnlyId, neitherId }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals(3, result.processedRecordCount);

        List<Calling_List__c> updated = [
            SELECT Id, AI_Campaign_Status_Robo__c
            FROM Calling_List__c
            WHERE Id IN :new List<Id>{ bothDueId, currentMonthOnlyId, overdueOnlyId }
        ];
        for (Calling_List__c cl : updated) {
            System.assertEquals('Campaign Initiated', cl.AI_Campaign_Status_Robo__c);
        }
    }

    @IsTest
    static void testStartCampaignRoutedSkipsWhenNeitherDueFieldSet() {
        insertCampaignDetail(TEST_OVERDUE_CURRENT_DUE_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);
        Id callingListId = createCollectionCallingList('Answered', null, '1-30', 0, 0);

        Test.startTest();
        CampaignCallService.CampaignStartResponse result = CampaignCallService.startCampaign(
            TEST_OVERDUE_CURRENT_DUE_NAME, null, new List<Id>{ callingListId }
        );
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals(0, result.processedRecordCount);

        List<Campaign_History__c> histories = [
            SELECT Id FROM Campaign_History__c WHERE Calling_List__c = :callingListId
        ];
        System.assertEquals(0, histories.size());
    }

    @IsTest
    static void testGetCampaignCallType() {
        Test.startTest();
        String roboCallType = CampaignCallService.getCampaignCallType('Robo - Test Campaign');
        String previewCallType = CampaignCallService.getCampaignCallType('Preview - Test Campaign');
        String aiRoboCallType = CampaignCallService.getCampaignCallType('AI Robo - Test Campaign');

        try {
            CampaignCallService.getCampaignCallType('Invalid Campaign');
            System.assert(false, 'Expected exception for invalid campaign name');
        } catch (AuraHandledException e) {
            //System.assert(e.getMessage().contains('must start with Robo or Preview'));
        }
        Test.stopTest();

        System.assertEquals('Robo', roboCallType);
        System.assertEquals('Preview', previewCallType);
        System.assertEquals('Robo', aiRoboCallType);
    }

    @IsTest
    static void testIsAICampaign() {
        Test.startTest();
        Boolean isAI1 = CampaignCallService.isAICampaign('AI Robo - Advance Promo Accounts');
        Boolean isAI2 = CampaignCallService.isAICampaign('Robo - Advance Promo Accounts');
        Boolean isAI3 = CampaignCallService.isAICampaign(null);
        Test.stopTest();

        System.assertEquals(true, isAI1);
        System.assertEquals(false, isAI2);
        System.assertEquals(false, isAI3);
    }

    @IsTest
    static void testGetEligibleCallingListsForCampaignRoboAndAI() {
        Id eligibleId = createCollectionCallingList(null, null, '1-30');
        Id ineligibleId = createCollectionCallingList('Answered', null, '1-30');

        Calling_List__c ineligibleRecord = [SELECT Id FROM Calling_List__c WHERE Id = :ineligibleId];
        ineligibleRecord.Campaign_Status_Robo__c = 'Campaign Initiated';
        update ineligibleRecord;

        Id aiEligibleId = createCollectionCallingList(null, null, '1-30');
        Calling_List__c aiIneligibleRecord = new Calling_List__c(
            Id = createCollectionCallingList(null, null, '1-30')
        );
        aiIneligibleRecord.AI_Campaign_Status_Robo__c = 'Campaign Initiated';
        update aiIneligibleRecord;

        Test.startTest();
        List<SObject> eligibleRoboRecords = CampaignCallService.getEligibleCallingListsForCampaign(
            'Robo', new List<Id>{ eligibleId, ineligibleId }, TEST_ROBO_CAMPAIGN_NAME
        );
        List<SObject> eligibleAIRecords = CampaignCallService.getEligibleCallingListsForCampaign(
            'Robo', new List<Id>{ aiEligibleId, aiIneligibleRecord.Id }, TEST_AI_ROBO_CAMPAIGN_NAME
        );
        Test.stopTest();

        System.assertEquals(1, eligibleRoboRecords.size());
        System.assertEquals(eligibleId, (Id) eligibleRoboRecords[0].get('Id'));

        System.assertEquals(1, eligibleAIRecords.size());
        System.assertEquals(aiEligibleId, (Id) eligibleAIRecords[0].get('Id'));
    }

    @IsTest
    static void testRouteOverdueCurrentDueRecords() {
        insertCampaignDetail(TEST_OVERDUE_CURRENT_DUE_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);
        insertCampaignDetail('Robo - Current month upcoming due Acc', 'queue-current-month', 'campaign-current-month');
        insertCampaignDetail('Robo - Overdue Accounts', 'queue-overdue', 'campaign-overdue');

        Id bothDueId = createCollectionCallingList(null, null, '1-30', 100, 200);
        Id currentMonthOnlyId = createCollectionCallingList(null, null, '1-30', 100, 0);
        Id overdueOnlyId = createCollectionCallingList(null, null, '1-30', 0, 200);
        Id neitherId = createCollectionCallingList(null, null, '1-30', 0, 0);

        Test.startTest();
        List<CampaignCallService.RoutedGroup> routedGroups = CampaignCallService.routeOverdueCurrentDueRecords(
            new List<Id>{ bothDueId, currentMonthOnlyId, overdueOnlyId, neitherId }
        );
        Test.stopTest();

        System.assertEquals(3, routedGroups.size());
    }

    @IsTest
    static void testRouteAIOverdueCurrentDueRecordsNoCampaignDetailsRequired() {
        Id bothDueId = createCollectionCallingList(null, null, '1-30', 100, 200);
        Id currentMonthOnlyId = createCollectionCallingList(null, null, '1-30', 100, 0);
        Id overdueOnlyId = createCollectionCallingList(null, null, '1-30', 0, 200);
        Id neitherId = createCollectionCallingList(null, null, '1-30', 0, 0);

        Test.startTest();
        List<CampaignCallService.RoutedGroup> routedGroups = CampaignCallService.routeAIOverdueCurrentDueRecords(
            new List<Id>{ bothDueId, currentMonthOnlyId, overdueOnlyId, neitherId }
        );
        Test.stopTest();

        System.assertEquals(3, routedGroups.size());

        Set<String> campaignNames = new Set<String>();
        for (CampaignCallService.RoutedGroup gr : routedGroups) {
            campaignNames.add(gr.campaignName);
            System.assertEquals(null, gr.callQueueId);
        }
        System.assert(campaignNames.contains(TEST_AI_OVERDUE_CURRENT_DUE_NAME));
        System.assert(campaignNames.contains('AI Robo - Current month upcoming due Acc'));
        System.assert(campaignNames.contains('AI Robo - Overdue Accounts'));
    }

    @IsTest
    static void testRouteOverdueCurrentDueRecordsThrowsWhenNonAIDetailsMissing() {
        // No Campaign_Details__c inserted for the non-AI sub-campaign - must throw.
        Id currentMonthOnlyId = createCollectionCallingList(null, null, '1-30', 100, 0);

        Test.startTest();
        try {
            CampaignCallService.routeOverdueCurrentDueRecords(new List<Id>{ currentMonthOnlyId });
            System.assert(false, 'Expected exception when Campaign_Details__c missing for non-AI campaign');
        } catch (AuraHandledException e) {
            //System.assert(e.getMessage().contains('No Calling List Id configured'));
        }
        Test.stopTest();
    }

    @IsTest
    static void testCreateCampaignHistoryRecordsBulkNamingBranches() {
        Id id1 = createCollectionCallingList(null, null, '1-30');
        Id id2 = createCollectionCallingList(null, null, '1-30');
        Id id3 = createCollectionCallingList(null, null, '1-30');

        List<SObject> lists = new List<SObject>{
            new Calling_List__c(Id = id1),
            new Calling_List__c(Id = id2),
            new Calling_List__c(Id = id3)
        };

        Test.startTest();
        CampaignCallService.createCampaignHistoryRecordsBulk(
            new List<SObject>{ lists[0] }, 'Robo', 'Robo - Current month upcoming due Acc', 'queue-1'
        );
        CampaignCallService.createCampaignHistoryRecordsBulk(
            new List<SObject>{ lists[1] }, 'Robo', 'AI Robo - Current month upcoming due Acc', null
        );
        CampaignCallService.createCampaignHistoryRecordsBulk(
            new List<SObject>{ lists[2] }, 'Robo', TEST_AI_ROBO_CAMPAIGN_NAME, null
        );
        Test.stopTest();

        List<Campaign_History__c> histories = [SELECT Call_Type__c FROM Campaign_History__c WHERE Calling_List__c IN :new List<Id>{id1, id2, id3}];
        System.assertEquals(3, histories.size());
    }

    @IsTest
    static void testUpdateCallingListsStatusRoboPreviewAndAI() {
        Id roboId = createCollectionCallingList(null, null, '1-30');
        Id previewId = createCollectionCallingList(null, null, '1-30');
        Id aiId = createCollectionCallingList(null, null, '1-30');

        Test.startTest();
        CampaignCallService.updateCallingListsStatus(new List<Id>{ roboId }, 'Robo', 'batch-1', TEST_ROBO_CAMPAIGN_NAME);
        CampaignCallService.updateCallingListsStatus(new List<Id>{ previewId }, 'Preview', 'batch-2', TEST_PREVIEW_CAMPAIGN_NAME);
        CampaignCallService.updateCallingListsStatus(new List<Id>{ aiId }, 'Robo', 'batch-3', TEST_AI_ROBO_CAMPAIGN_NAME);
        CampaignCallService.updateCallingListsStatus(new List<Id>(), 'Robo', 'batch-4', TEST_ROBO_CAMPAIGN_NAME);
        Test.stopTest();

        Calling_List__c roboRecord = [SELECT Campaign_Status_Robo__c, Campaign_Batch_Robo__c FROM Calling_List__c WHERE Id = :roboId];
        System.assertEquals('Campaign Initiated', roboRecord.Campaign_Status_Robo__c);
        System.assertEquals('batch-1', roboRecord.Campaign_Batch_Robo__c);

        Calling_List__c previewRecord = [SELECT Campaign_Status_Preview__c, Campaign_Batch_Preview__c FROM Calling_List__c WHERE Id = :previewId];
        System.assertEquals('Campaign Initiated', previewRecord.Campaign_Status_Preview__c);
        System.assertEquals('batch-2', previewRecord.Campaign_Batch_Preview__c);

        Calling_List__c aiRecord = [SELECT AI_Campaign_Status_Robo__c, AI_Campaign_Batch_Robo__c FROM Calling_List__c WHERE Id = :aiId];
        System.assertEquals('Campaign Initiated', aiRecord.AI_Campaign_Status_Robo__c);
        System.assertEquals('batch-3', aiRecord.AI_Campaign_Batch_Robo__c);
    }

    @IsTest
    static void testSendStartAICampaignCalloutSuccessAndFailure() {
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new SamanaAISuccessMock(TEST_AI_ROBO_CAMPAIGN_NAME));
        CampaignCallService.CampaignStartResponse successResult = CampaignCallService.sendStartAICampaignCallout(
            TEST_AI_ROBO_CAMPAIGN_NAME, null, null
        );

        Test.setMock(HttpCalloutMock.class, new SamanaAIFailureMock());
        CampaignCallService.CampaignStartResponse failureResult = CampaignCallService.sendStartAICampaignCallout(
            TEST_AI_ROBO_CAMPAIGN_NAME, null, null
        );
        Test.stopTest();

        System.assertEquals(true, successResult.success);
        System.assertEquals(false, failureResult.success);
        System.assert(!failureResult.logRecords.isEmpty());
    }

    @IsTest
    static void testResolveCampaignNameForManualRun_OverdueAndCurrentDue() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Completion__c = 25.0
        );
        insert testProject;

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Name = 'Test Unit',
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            status__c = 'Active'
        );
        insert testUnit;

        Calling_List__c cl = new Calling_List__c(
            RecordTypeId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Collection_List' AND SObjectType = 'Calling_List__c' LIMIT 1].id,
            Customer_Unit__c = testUnit.Id,
            Account__c = testAccount.Id,
            Current_Month_Due__c = 20,
            Balance_Due_Collection_Property__c = 20
        );
        insert cl;

        Test.startTest();
        CampaignCallStatusBatch batch = new CampaignCallStatusBatch();
        String campaignName = batch.resolveCampaignNameForManualRun(cl);
        Test.stopTest();

        System.assertEquals(
            CampaignCallService.CAMPAIGN_NAME_OVERDUE_CURRENT_DUE,
            campaignName,
            'Should return OVERDUE_CURRENT_DUE campaign name'
        );
    }

    // ==================== SHARED TEST DATA HELPERS ====================

    private static void insertCampaignDetail(String campaignName, String contactListId, String campaignId) {
        Schema.SObjectType campaignDetailsType = Schema.getGlobalDescribe().get(CAMPAIGN_DETAILS_OBJECT_API);
        Map<String, Schema.SObjectField> fieldMap = campaignDetailsType.getDescribe().fields.getMap();

        SObject campaignDetail = campaignDetailsType.newSObject();
        campaignDetail.put('Name', 'TestCampaign' + campaignName.hashCode() + System.currentTimeMillis());
        campaignDetail.put(CAMPAIGN_NAME_FIELD_API, campaignName);
        campaignDetail.put(CONTACT_LIST_ID_FIELD_API, contactListId);

        if (fieldMap.containsKey(CAMPAIGN_ID_FIELD_API)) {
            campaignDetail.put(CAMPAIGN_ID_FIELD_API, campaignId);
        }

        if (fieldMap.containsKey('SetupOwnerId') && fieldMap.get('SetupOwnerId').getDescribe().isCreateable()) {
            campaignDetail.put('SetupOwnerId', UserInfo.getOrganizationId());
        }

        insert campaignDetail;
    }

    private static Id createCollectionCallingList(String callOutcome, String roboCallOutcome, String overdueBucket) {
        return createCollectionCallingList(callOutcome, roboCallOutcome, overdueBucket, null, null);
    }

    private static Id createCollectionCallingList(
        String callOutcome, String roboCallOutcome, String overdueBucket, Decimal currentMonthDue, Decimal balanceDue
    ) {
        Account testAccount = new Account(Name = 'Test Campaign Account ' + System.currentTimeMillis() + Math.random());
        insert testAccount;

        Id recordTypeId = Schema.SObjectType.Calling_List__c
            .getRecordTypeInfosByDeveloperName()
            .get('Collection_List')
            .getRecordTypeId();

        Calling_List__c callingList = new Calling_List__c(
            RecordTypeId = recordTypeId,
            Account__c = testAccount.Id
        );

        if (String.isNotBlank(callOutcome)) {
            callingList.Call_Outcome__c = callOutcome;
        }

        if (String.isNotBlank(roboCallOutcome)) {
            callingList.Robo_Call_Outcome__c = roboCallOutcome;
        }

        if (String.isNotBlank(overdueBucket)) {
            callingList.put('Overdue_Bucket_Due_Days__c', overdueBucket);
        }

        if (currentMonthDue != null) {
            callingList.put('Current_Month_Due__c', currentMonthDue);
        }

        if (balanceDue != null) {
            callingList.put('Balance_Due_Collection_Property__c', balanceDue);
        }

        insert callingList;
        return callingList.Id;
    }

    private static void assertStartCampaignRequest(HttpRequest request, String expectedOptype) {
        System.assertEquals('POST', request.getMethod());
        System.assertEquals(
            'callout:Boomi_SB/ws/rest/GenesysAPI/StartCampagin/',
            request.getEndpoint()
        );

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(request.getBody());
        System.assertEquals(expectedOptype, (String) body.get('optype'));
        System.assertNotEquals(null, body.get('callQueueId'));
    }

    private static void assertSamanaAIRequest(HttpRequest request, String expectedCallType) {
        System.assertEquals('POST', request.getMethod());
        System.assert(request.getEndpoint().contains('Samana_AI_Webhook'));

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(request.getBody());
        System.assertEquals(expectedCallType, (String) body.get('callType'));
        // Ensures ONLY callType is sent - no callQueueId/campaignId key in the body
        System.assertEquals(1, body.keySet().size());
    }

    // ==================== HTTP MOCKS ====================

    private class StartCampaignSuccessMock implements HttpCalloutMock {
        private String expectedOptype;

        StartCampaignSuccessMock(String expectedOptype) {
            this.expectedOptype = expectedOptype;
        }

        public HttpResponse respond(HttpRequest request) {
            assertStartCampaignRequest(request, expectedOptype);

            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"status":"Success"}');
            return response;
        }
    }

    private class GenericSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"status":"Success"}');
            return response;
        }
    }

    private class StartCampaignFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            assertStartCampaignRequest(request, TEST_ROBO_CAMPAIGN_NAME);

            HttpResponse response = new HttpResponse();
            response.setStatusCode(500);
            response.setBody('{"status":"Error"}');
            return response;
        }
    }

    private class SamanaAISuccessMock implements HttpCalloutMock {
        private String expectedCallType;

        SamanaAISuccessMock(String expectedCallType) {
            this.expectedCallType = expectedCallType;
        }

        public HttpResponse respond(HttpRequest request) {
            assertSamanaAIRequest(request, expectedCallType);

            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"status":"ok"}');
            return response;
        }
    }

    private class SamanaAIFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(500);
            response.setBody('{"status":"error"}');
            return response;
        }
    }
}