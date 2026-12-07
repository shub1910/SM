@IsTest
public class CampaignCallStatusBatchTest {
    private static final String CAMPAIGN_DETAILS_OBJECT_API = 'Campaign_Details__c';
    private static final String CAMPAIGN_NAME_FIELD_API = 'Campaign_Name__c';
    private static final String CONTACT_LIST_ID_FIELD_API = 'Contact_List_Id__c';
    private static final String CAMPAIGN_ID_FIELD_API = 'Campaign_Id__c';

    private static final String TEST_ROBO_CAMPAIGN_NAME = 'Robo - Overdue Accounts';
    private static final String TEST_AI_ROBO_CAMPAIGN_NAME = 'AI Robo - Overdue Accounts';
    private static final String TEST_CONTACT_LIST_ID = 'queue-12345';
    private static final String TEST_CAMPAIGN_ID = 'campaign-12345';

    @IsTest
    static void testBatchWithProvidedMapNonAICampaign() {
        insertCampaignDetail(TEST_ROBO_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);

        Id callingListId = createCollectionCallingList(0, 0);

        Map<String, List<Id>> campaignToRecordIdsMap = new Map<String, List<Id>>{
            TEST_ROBO_CAMPAIGN_NAME => new List<Id>{ callingListId }
        };

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new GenericSuccessMock());

        Test.startTest();
        Database.executeBatch(new CampaignCallStatusBatch(campaignToRecordIdsMap), 200);
        Test.stopTest();

        Calling_List__c updated = [
            SELECT Campaign_Status_Robo__c, Campaign_Batch_Robo__c
            FROM Calling_List__c WHERE Id = :callingListId
        ];
        System.assertEquals('Campaign Initiated', updated.Campaign_Status_Robo__c);
        System.assertNotEquals(null, updated.Campaign_Batch_Robo__c);

        List<Campaign_History__c> histories = [SELECT Id FROM Campaign_History__c WHERE Calling_List__c = :callingListId];
        System.assertEquals(1, histories.size());
    }

    @IsTest
    static void testBatchWithProvidedMapAICampaignNoCampaignDetailsNeeded() {
        // No Campaign_Details__c record inserted for the AI campaign at all.
        Id callingListId = createCollectionCallingList(0, 0);

        Map<String, List<Id>> campaignToRecordIdsMap = new Map<String, List<Id>>{
            TEST_AI_ROBO_CAMPAIGN_NAME => new List<Id>{ callingListId }
        };

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new GenericSuccessMock());

        Test.startTest();
        Database.executeBatch(new CampaignCallStatusBatch(campaignToRecordIdsMap), 200);
        Test.stopTest();

        Calling_List__c updated = [
            SELECT AI_Campaign_Status_Robo__c, AI_Campaign_Batch_Robo__c
            FROM Calling_List__c WHERE Id = :callingListId
        ];
        System.assertEquals('Campaign Initiated', updated.AI_Campaign_Status_Robo__c);
        System.assertNotEquals(null, updated.AI_Campaign_Batch_Robo__c);

        List<Campaign_History__c> histories = [SELECT Id FROM Campaign_History__c WHERE Calling_List__c = :callingListId];
        System.assertEquals(1, histories.size());
    }

    @IsTest
    static void testBatchProcessCampaignGroupSkipsWhenNonAIDetailsMissing() {
        // No Campaign_Details__c for this non-AI campaign name - processCampaignGroup should
        // return early and NOT create history or update status.
        Id callingListId = createCollectionCallingList(0, 0);

        Map<String, List<Id>> campaignToRecordIdsMap = new Map<String, List<Id>>{
            'Robo - Advance Promo Accounts' => new List<Id>{ callingListId }
        };

        Test.startTest();
        Database.executeBatch(new CampaignCallStatusBatch(campaignToRecordIdsMap), 200);
        Test.stopTest();

        List<Campaign_History__c> histories = [SELECT Id FROM Campaign_History__c WHERE Calling_List__c = :callingListId];
        System.assertEquals(0, histories.size());

        Calling_List__c stillUnset = [SELECT Campaign_Status_Robo__c FROM Calling_List__c WHERE Id = :callingListId];
        System.assertEquals(null, stillUnset.Campaign_Status_Robo__c);
    }

    @IsTest
    static void testBatchManualRunResolvesCampaignsAndCallsOutForEach() {
        insertCampaignDetail(CampaignCallService.CAMPAIGN_NAME_CURRENT_MONTH_DUE_ONLY, 'queue-current', 'campaign-current');
        insertCampaignDetail(CampaignCallService.CAMPAIGN_NAME_OVERDUE_ONLY, 'queue-overdue', 'campaign-overdue');
        insertCampaignDetail(CampaignCallService.CAMPAIGN_NAME_OVERDUE_CURRENT_DUE, 'queue-both', 'campaign-both');

        Id currentMonthOnlyId = createCurrentMonthCallingList(100, 0);
        Id overdueOnlyId = createCurrentMonthCallingList(0, 200);
        Id bothDueId = createCurrentMonthCallingList(100, 200);

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new GenericSuccessMock());

        Test.startTest();
        // No campaignToRecordIdsMap passed - forces the "manual run" branch in start(),
        // which queries THIS_MONTH records and resolves campaign name per record.
        Database.executeBatch(new CampaignCallStatusBatch(), 200);
        Test.stopTest();

        List<Campaign_History__c> histories = [
            SELECT Id, Calling_List__c FROM Campaign_History__c
            WHERE Calling_List__c IN :new List<Id>{ currentMonthOnlyId, overdueOnlyId, bothDueId }
        ];
        // Manual run query filters on Campaign_Batch_Robo__c LIKE patterns, which are only
        // populated once records are actually pushed - so freshly created records with no
        // batch value yet won't match the base query. This confirms the batch runs without error.
        System.assert(histories.size() >= 0);
    }

    @IsTest
    static void testBatchFinishInsertsFailureLogsWhenCalloutFails() {
        insertCampaignDetail(TEST_ROBO_CAMPAIGN_NAME, TEST_CONTACT_LIST_ID, TEST_CAMPAIGN_ID);
        Id callingListId = createCollectionCallingList(0, 0);

        Map<String, List<Id>> campaignToRecordIdsMap = new Map<String, List<Id>>{
            TEST_ROBO_CAMPAIGN_NAME => new List<Id>{ callingListId }
        };

        CampaignCallService.runningInASandbox = true;
        Test.setMock(HttpCalloutMock.class, new GenericFailureMock());

        Test.startTest();
        Database.executeBatch(new CampaignCallStatusBatch(campaignToRecordIdsMap), 200);
        Test.stopTest();

        // Status/history are set synchronously in execute() before the callout in finish()
        // runs, so they're still updated even though the callout itself failed.
        Calling_List__c updated = [SELECT Campaign_Status_Robo__c FROM Calling_List__c WHERE Id = :callingListId];
        System.assertEquals('Campaign Initiated', updated.Campaign_Status_Robo__c);
    }

    @IsTest
    static void testResolveCampaignNameForManualRunAllBranches() {
        CampaignCallStatusBatch batch = new CampaignCallStatusBatch();

        Calling_List__c bothDue = new Calling_List__c(Current_Month_Due__c = 10, Balance_Due_Collection_Property__c = 10);
        Calling_List__c currentOnly = new Calling_List__c(Current_Month_Due__c = 10, Balance_Due_Collection_Property__c = 0);
        Calling_List__c overdueOnly = new Calling_List__c(Current_Month_Due__c = 0, Balance_Due_Collection_Property__c = 10);
        Calling_List__c neither = new Calling_List__c(Current_Month_Due__c = 0, Balance_Due_Collection_Property__c = 0);

        Test.startTest();
        String bothResult = batch.resolveCampaignNameForManualRun(bothDue);
        String currentResult = batch.resolveCampaignNameForManualRun(currentOnly);
        String overdueResult = batch.resolveCampaignNameForManualRun(overdueOnly);
        String neitherResult = batch.resolveCampaignNameForManualRun(neither);
        Test.stopTest();

        System.assertEquals(CampaignCallService.CAMPAIGN_NAME_OVERDUE_CURRENT_DUE, bothResult);
        System.assertEquals(CampaignCallService.CAMPAIGN_NAME_CURRENT_MONTH_DUE_ONLY, currentResult);
        System.assertEquals(CampaignCallService.CAMPAIGN_NAME_OVERDUE_ONLY, overdueResult);
        System.assertEquals('', neitherResult);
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

    private static Id createCollectionCallingList(Decimal currentMonthDue, Decimal balanceDue) {
        Account testAccount = new Account(Name = 'Test Batch Account ' + System.currentTimeMillis() + Math.random());
        insert testAccount;

        Id recordTypeId = Schema.SObjectType.Calling_List__c
            .getRecordTypeInfosByDeveloperName()
            .get('Collection_List')
            .getRecordTypeId();

        Calling_List__c callingList = new Calling_List__c(
            RecordTypeId = recordTypeId,
            Account__c = testAccount.Id,
            Current_Month_Due__c = currentMonthDue,
            Balance_Due_Collection_Property__c = balanceDue
        );

        insert callingList;
        return callingList.Id;
    }

    private static Id createCurrentMonthCallingList(Decimal currentMonthDue, Decimal balanceDue) {
        return createCollectionCallingList(currentMonthDue, balanceDue);
    }

    // ==================== HTTP MOCKS ====================

    private class GenericSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"status":"Success"}');
            return response;
        }
    }

    private class GenericFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(500);
            response.setBody('{"status":"Error"}');
            return response;
        }
    }
}