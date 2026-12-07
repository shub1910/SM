public class CampaignCallService {
    private static final String CAMPAIGN_DETAILS_OBJECT_API = 'Campaign_Details__c';
    private static final String CAMPAIGN_NAME_FIELD_API = 'Campaign_Name__c';
    private static final String CONTACT_LIST_ID_FIELD_API = 'Contact_List_Id__c';
    private static final String CAMPAIGN_ID_FIELD_API = 'Campaign_Id__c';
    private static final String CALLING_LIST_OBJECT_API = 'Calling_List__c';
    private static final String PREVIEW_CAMPAIGN_COUNTER_FIELD_API = 'Preview_Campaign_Counter__c';
    private static final String ROBO_CAMPAIGN_COUNTER_FIELD_API = 'Robo_Campaign_Counter__c';
    private static final String CAMPAIGN_STATUS_ROBO_FIELD_API = 'Campaign_Status_Robo__c';
    private static final String CAMPAIGN_STATUS_PREVIEW_FIELD_API = 'Campaign_Status_Preview__c';
    private static final String CAMPAIGN_BATCH_PREVIEW_FIELD_API = 'Campaign_Batch_Preview__c';
    private static final String CAMPAIGN_BATCH_ROBO_FIELD_API = 'Campaign_Batch_Robo__c';
    private static final String HISTORY_CAMPAIGN_NAME_FIELD_API = 'Campaign_Name__c';
    private static final String HISTORY_CALLING_LIST_QUEUE_ID_FIELD_API = 'Calling_List_Queue_Id__c';
    private static final String IMPORTANT_NOTES_APP_SETTING = 'ImportantNotes';
    private static final String CAMPAIGN_INITIATED_STATUS = 'Campaign Initiated';
    private static final String PREVIEW_CALL_TYPE = 'Preview';
    private static final String ROBO_CALL_TYPE = 'Robo';
    private static final String START_CAMPAIGN_PATH = '/ws/rest/GenesysAPI/StartCampagin/';
    private static final Integer BATCH_CHUNK_SIZE = 200;
    
    public static final String CAMPAIGN_NAME_OVERDUE_CURRENT_DUE = 'Robocall Overdue + Current Due';
    public static final String CAMPAIGN_NAME_CURRENT_MONTH_DUE_ONLY = 'Robo - Current month upcoming due Acc';
    public static final String CAMPAIGN_NAME_OVERDUE_ONLY = 'Robo - Overdue Accounts';
    public static final String CAMPAIGN_NAME_PREVIEW = 'Preview - Campaign';
    public static final String CAMPAIGN_NAME_ADVANCE_PROMO = 'Robo - Advance Promo Accounts';
    public static final String CAMPAIGN_NAME_AI_ADVANCE_PROMO = 'AI Robo - Advance Promo Accounts';
    public static final String CAMPAIGN_NAME_AI_OVERDUE_CURRENT_DUE = 'AI Robocall Overdue + Current Due';
    public static final String CAMPAIGN_NAME_AI_CURRENT_MONTH_DUE_ONLY = 'AI Robo - Current month upcoming due Acc';
    public static final String CAMPAIGN_NAME_AI_OVERDUE_ONLY = 'AI Robo - Overdue Accounts';
    public static final String CAMPAIGN_NAME_FRESH = 'Fresh';
    public static final String CAMPAIGN_NAME_INTERMEDIATE = 'Intermediate';
    public static final String CAMPAIGN_NAME_CHURN = 'Churn';
    public static final String CAMPAIGN_NAME_UNREACHABLE = 'Unreachable';
    
    public static final String STATUS_CAMPAIGN_INITIATED = CAMPAIGN_INITIATED_STATUS;
    
    private static final String CURRENT_MONTH_DUE_FIELD_API = 'Current_Month_Due__c';
    private static final String BALANCE_DUE_FIELD_API = 'Balance_Due_Collection_Property__c';
    private static final String SELECTABLE_COMPLETED_STATUS = 'Campaign Completed';
    private static final String REPUSH_CAMPAIGN_FIELD_API = 'Repush_Campaign__c';
    
    //===== Samana AI Campaign webhook config =====//
    private static final String SAMANA_NAMED_CREDENTIAL = 'Samana_AI_Webhook';
    private static final String SAMANA_WEBHOOK_PATH = '/webhook/samana/col-assemble-campaign';
    private static final String AI_CAMPAIGN_STATUS_ROBO_FIELD_API = 'AI_Campaign_Status_Robo__c';
    private static final String AI_CAMPAIGN_BATCH_ROBO_FIELD_API = 'AI_Campaign_Batch_Robo__c';
    
    private static final Set<String> REPUSH_CAMPAIGN_TYPES = new Set<String>{
        CAMPAIGN_NAME_FRESH, CAMPAIGN_NAME_INTERMEDIATE, CAMPAIGN_NAME_CHURN, CAMPAIGN_NAME_UNREACHABLE
            };
    
    public class CampaignOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        
        public CampaignOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
    
    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        
        public PicklistOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
    
    public class CampaignStartResponse {
        @AuraEnabled public Boolean success;
        @AuraEnabled public Integer statusCode;
        @AuraEnabled public String message;
        @AuraEnabled public Integer processedRecordCount;
        public List<Exception__c> logRecords;
        
        public CampaignStartResponse(Boolean success, Integer statusCode, String message) {
            this(success, statusCode, message, 0);
        }
        
        public CampaignStartResponse(Boolean success, Integer statusCode, String message, Integer processedRecordCount) {
            this.success = success;
            this.statusCode = statusCode;
            this.message = message;
            this.processedRecordCount = processedRecordCount;
            this.logRecords = new List<Exception__c>();
        }
    }
    
    public class PaginatedResponse {
        @AuraEnabled public List<Calling_List__c> records;
        @AuraEnabled public Integer totalCount;
        
        public PaginatedResponse(List<Calling_List__c> records, Integer totalCount) {
            this.records = records;
            this.totalCount = totalCount;
        }
    }
    
    private class StartCampaignRequest {
        public String optype;
        public String callQueueId;
        public String campaignId;
        
        public StartCampaignRequest(String optype, String callQueueId, String campaignId) {
            this.optype = optype;
            this.callQueueId = callQueueId;
            this.campaignId = campaignId;
        }
    }
    
    private class SamanaAICampaignRequest {
        public String callType;
        
        public SamanaAICampaignRequest(String callType) {
            this.callType = callType;
        }
    }
    
    public class CampaignHistoryResult {
        public List<Id> callingListIds;
        public String batchName;
        
        public CampaignHistoryResult(List<Id> callingListIds, String batchName) {
            this.callingListIds = callingListIds;
            this.batchName = batchName;
        }
    }
    
    public class RoutedGroup {
        @AuraEnabled public String campaignName;
        @AuraEnabled public String callQueueId;
        @AuraEnabled public String campaignId;
        @AuraEnabled public List<Id> callingListIds = new List<Id>();
        
        public RoutedGroup(String campaignName, String callQueueId, String campaignId) {
            this.campaignName = campaignName;
            this.callQueueId = callQueueId;
            this.campaignId = campaignId;
        }
    }
    
    public class CampaignDetailsInfo {
        public String callQueueId;
        public String campaignId;
        
        public CampaignDetailsInfo(String callQueueId, String campaignId) {
            this.callQueueId = callQueueId;
            this.campaignId = campaignId;
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static String getImportantNotes() {
        List<AppSetting__mdt> settings = [SELECT Long_Text_Area_Value__c
                                          FROM AppSetting__mdt
                                          WHERE DeveloperName = :IMPORTANT_NOTES_APP_SETTING
                                          LIMIT 1
                                         ];
        
        if (settings.isEmpty() || String.isBlank(settings[0].Long_Text_Area_Value__c)) {
            return '';
        }
        
        return settings[0].Long_Text_Area_Value__c;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getCallOutcomePicklistValues() {
        List<PicklistOption> options = new List<PicklistOption>();
        
        for (Schema.PicklistEntry entry : Calling_List__c.Call_Outcome__c.getDescribe().getPicklistValues()) {
            if (entry.isActive()) {
                options.add(new PicklistOption(entry.getLabel(), entry.getValue()));
            }
        }
        
        return options;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getOverdueBucketValues() {
        List<PicklistOption> options = new List<PicklistOption>();
        
        for (AggregateResult result : [SELECT Overdue_Bucket_Due_Days__c bucketValue
                                       FROM Calling_List__c
                                       WHERE CreatedDate = THIS_MONTH
                                       AND Overdue_Bucket_Due_Days__c != null
                                       AND RecordType.DeveloperName = 'Collection_List'
                                       GROUP BY Overdue_Bucket_Due_Days__c
                                       ORDER BY Overdue_Bucket_Due_Days__c]) 
        {
            Object rawValue = result.get('bucketValue');
            
            if (rawValue != null) {
                String value = String.valueOf(rawValue);
                options.add(new PicklistOption(value, value));
            }
        }
        
        return options;
    }
    
    @AuraEnabled(cacheable=true)
    public static PaginatedResponse getCallingRecordsPaginated(
        String campaignType,
        Integer offset,
        Integer limitValue,
        String searchTerm,
        String customerNameFilter,
        String customerUnitFilter,
        String projectFilter,
        String collectionManagerFilter,
        String callOutcomeFilter,
        String overdueBucketFilter,
        List<String> specificNames,
        String overdueOperator,
        String overdueAmount
        
    ) {
        if (String.isBlank(campaignType)) {
            return new PaginatedResponse(new List<Calling_List__c>(), 0);
        }
        
        if (offset == null) offset = 0;
        if (limitValue == null || limitValue > 2000) limitValue = 50;
        if (searchTerm == null) searchTerm = '';
        if (customerNameFilter == null) customerNameFilter = '';
        if (customerUnitFilter == null) customerUnitFilter = '';
        if (projectFilter == null) projectFilter = '';
        if (collectionManagerFilter == null) collectionManagerFilter = '';
        if (callOutcomeFilter == null) callOutcomeFilter = '';
        if (overdueBucketFilter == null) overdueBucketFilter = '';
        if (overdueOperator == null) overdueOperator = '';
        if (overdueAmount == null) overdueAmount = '';
        
        Schema.SObjectType callingListType = Schema.getGlobalDescribe().get(CALLING_LIST_OBJECT_API);
        
        if (callingListType == null) {
            return new PaginatedResponse(new List<Calling_List__c>(), 0);
        }
        
        String callType;
        
        try {
            callType = getCampaignCallType(campaignType);
        } catch (Exception e) {
            if (!isRepushCampaignType(campaignType)) {
                return new PaginatedResponse(new List<Calling_List__c>(), 0);
            }
        }
        
        List<String> whereConditions = buildWhereConditions(
            searchTerm,
            customerNameFilter,
            customerUnitFilter,
            projectFilter,
            collectionManagerFilter,
            callOutcomeFilter,
            overdueBucketFilter,
            specificNames,
            overdueOperator,
            overdueAmount
        );
        
        String whereClause = String.join(whereConditions, ' AND ');
        Integer totalCount = Database.countQuery('SELECT COUNT() FROM Calling_List__c WHERE ' + whereClause);
        
        Map<String, Schema.SObjectField> fieldMap = callingListType.getDescribe().fields.getMap();
        
        List<String> selectedFields = new List<String>{
            'Id',
                'Name',
                'Account__c',
                'Account__r.Name',
                'Customer_Unit__c',
                'Customer_Unit__r.Name',
                'Balance_Due_Collection_Property__c',
                'Project__c',
                'Project__r.Name',
                'Customer_Unit__r.Project__r.Name',
                'Collection_Agent_Manager__c',
                'Collection_Agent_Manager__r.Name',
                'OwnerId',
                'Owner.Name',
                'Call_Outcome__c',
                'Robo_Call_Outcome__c',
                'Overdue_Bucket_Due_Days__c',
                'Customer_Unit__r.DNC__c'
                };
                    
                    addSelectableField(fieldMap, selectedFields, CAMPAIGN_STATUS_ROBO_FIELD_API);
        addSelectableField(fieldMap, selectedFields, CAMPAIGN_STATUS_PREVIEW_FIELD_API);
        addSelectableField(fieldMap, selectedFields, CAMPAIGN_BATCH_PREVIEW_FIELD_API);
        addSelectableField(fieldMap, selectedFields, CAMPAIGN_BATCH_ROBO_FIELD_API);
        addSelectableField(fieldMap, selectedFields, PREVIEW_CAMPAIGN_COUNTER_FIELD_API);
        addSelectableField(fieldMap, selectedFields, ROBO_CAMPAIGN_COUNTER_FIELD_API);
        addSelectableField(fieldMap, selectedFields, AI_CAMPAIGN_STATUS_ROBO_FIELD_API);
        addSelectableField(fieldMap, selectedFields, AI_CAMPAIGN_BATCH_ROBO_FIELD_API);
        
        String mainQuery =
            'SELECT ' + String.join(selectedFields, ', ') +
            ' FROM Calling_List__c WHERE ' + whereClause +
            ' ORDER BY Name LIMIT :limitValue OFFSET :offset';
        
        List<Calling_List__c> records = Database.query(mainQuery);
        
        return new PaginatedResponse(records, totalCount);
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Id> getAllSelectableRecordIds(
        String campaignType,
        String searchTerm,
        String customerNameFilter,
        String customerUnitFilter,
        String projectFilter,
        String collectionManagerFilter,
        String callOutcomeFilter,
        String overdueBucketFilter,
        List<String> specificNames,
        String overdueOperator,
        String overdueAmount
    ) {
        if (String.isBlank(campaignType)) {
            return new List<Id>();
        }
        
        String callType;
        try {
            callType = getCampaignCallType(campaignType);
        } catch (Exception e) {
            if (!isRepushCampaignType(campaignType)) {
                return new List<Id>();
            }
        }
        
        String statusField;
        
        if (isRepushCampaignType(campaignType)) {
            statusField = REPUSH_CAMPAIGN_FIELD_API;
        } else if (isAICampaign(campaignType)) {
            statusField = AI_CAMPAIGN_STATUS_ROBO_FIELD_API;
        } else {
            statusField = callType == ROBO_CALL_TYPE 
                ? CAMPAIGN_STATUS_ROBO_FIELD_API 
                : CAMPAIGN_STATUS_PREVIEW_FIELD_API;
        }
        
        List<String> whereConditions = buildWhereConditions(
            searchTerm,
            customerNameFilter,
            customerUnitFilter,
            projectFilter,
            collectionManagerFilter,
            callOutcomeFilter,
            overdueBucketFilter,
            specificNames,
            overdueOperator,
            overdueAmount
        );
        
        whereConditions.add(
            '(' + statusField + ' = null OR ' + statusField + ' = \'\' OR ' + statusField + ' = \'Campaign Completed\')'
        );
        
        String whereClause = String.join(whereConditions, ' AND ');
        
        String query = 'SELECT Id FROM Calling_List__c WHERE ' + whereClause + ' ORDER BY Name';
        List<Calling_List__c> records = Database.query(query);
        
        List<Id> recordIds = new List<Id>();
        for (Calling_List__c record : records) {
            recordIds.add(record.Id);
        }
        
        return recordIds;
    }
    
    private static List<String> buildWhereConditions(
        String searchTerm,
        String customerNameFilter,
        String customerUnitFilter,
        String projectFilter,
        String collectionManagerFilter,
        String callOutcomeFilter,
        String overdueBucketFilter,
        List<String> specificNames,
        String overdueOperator,
        String overdueAmount
    ) {
        List<String> whereConditions = new List<String>{
            'CreatedDate = THIS_MONTH',
                'RecordType.DeveloperName = \'Collection_List\'',
                'Customer_Unit__r.DNC__c = false'
                };
                    
                    if (specificNames != null && !specificNames.isEmpty()) {
                        Set<String> selectedNames = normalizeNames(specificNames);
                        
                        if (!selectedNames.isEmpty()) {
                            List<String> nameConditions = new List<String>();
                            for (String name : selectedNames) {
                                nameConditions.add('\'' + String.escapeSingleQuotes(name) + '\'');
                            }
                            whereConditions.add('Name IN (' + String.join(nameConditions, ',') + ')');
                        }
                        return whereConditions;
                    }
        
        if (String.isNotBlank(searchTerm)) {
            whereConditions.add('Name LIKE \'%' + String.escapeSingleQuotes(searchTerm) + '%\'');
        }
        
        if (String.isNotBlank(customerNameFilter)) {
            whereConditions.add('Account__r.Name LIKE \'%' + String.escapeSingleQuotes(customerNameFilter) + '%\'');
        }
        
        if (String.isNotBlank(customerUnitFilter)) {
            whereConditions.add('Customer_Unit__r.Name LIKE \'%' + String.escapeSingleQuotes(customerUnitFilter) + '%\'');
        }
        
        if (String.isNotBlank(projectFilter)) {
            whereConditions.add('Customer_Unit__r.Project__r.Name LIKE \'%' + String.escapeSingleQuotes(projectFilter) + '%\'');
        }
        
        if (String.isNotBlank(collectionManagerFilter)) {
            String escapedValue = String.escapeSingleQuotes(collectionManagerFilter.trim());
            whereConditions.add(
                '(Collection_Agent_Manager__r.Name LIKE \'%' + escapedValue + '%\'' +
                ' OR Owner.Name LIKE \'%' + escapedValue + '%\')'
            );
        }
        
        if (String.isNotBlank(callOutcomeFilter)) {
            List<String> outcomeConditions = new List<String>();
            
            for (String outcome : callOutcomeFilter.split(',')) {
                if (String.isNotBlank(outcome)) {
                    outcomeConditions.add('Call_Outcome__c = \'' + String.escapeSingleQuotes(outcome.trim()) + '\'');
                }
            }
            
            if (!outcomeConditions.isEmpty()) {
                whereConditions.add('(' + String.join(outcomeConditions, ' OR ') + ')');
            }
        }
        
        if (String.isNotBlank(overdueBucketFilter)) {
            List<String> bucketConditions = new List<String>();
            
            for (String bucketValue : overdueBucketFilter.split(',')) {
                if (String.isNotBlank(bucketValue)) {
                    bucketConditions.add(
                        'Overdue_Bucket_Due_Days__c = \'' +
                        String.escapeSingleQuotes(bucketValue.trim()) +
                        '\''
                    );
                }
            }
            
            if (!bucketConditions.isEmpty()) {
                whereConditions.add('(' + String.join(bucketConditions, ' OR ') + ')');
            }
        }
        
        if (String.isNotBlank(overdueAmount) && String.isNotBlank(overdueOperator)) {
            Decimal amountValue;
            
            try {
                amountValue = Decimal.valueOf(overdueAmount);
            } catch (Exception e) {
                amountValue = null;
            }
            
            if (amountValue != null) {
                String operatorValue = '>=';
                
                if (overdueOperator == '>') {
                    operatorValue = '>';
                } else if (overdueOperator == '<=' || overdueOperator == '≤') {
                    operatorValue = '<=';
                } else if (overdueOperator == '=') {
                    operatorValue = '=';
                } else if (overdueOperator == '>=' || overdueOperator == '≥') {
                    operatorValue = '>=';
                }
                
                whereConditions.add(
                    'Balance_Due_Collection_Property__c' +
                    operatorValue + ' ' +
                    String.valueOf(amountValue)
                );
            }
        }
        
        return whereConditions;
    }
    
    @AuraEnabled
    public static CampaignStartResponse startCampaign(String optype, String callQueueId, List<Id> recordIds) {
        if (String.isBlank(optype)) {
            throw new AuraHandledException('Campaign name is required.');
        }
        
        List<Id> selectedRecordIds = normalizeIds(recordIds);
        
        if (selectedRecordIds.isEmpty()) {
            throw new AuraHandledException('Select at least one Calling List record.');
        }
        
        if (isRepushCampaignType(optype)) {
            return updateRepushCampaignStatus(optype, selectedRecordIds);
        }
        
        try {
            Map<String, List<Id>> campaignToRecordIdsMap = new Map<String, List<Id>>();
            Integer totalEligibleRecords = 0;
            
            if (optype == CAMPAIGN_NAME_OVERDUE_CURRENT_DUE || optype == CAMPAIGN_NAME_AI_OVERDUE_CURRENT_DUE) {
                
                List<RoutedGroup> routedGroups = (optype == CAMPAIGN_NAME_AI_OVERDUE_CURRENT_DUE)
                    ? routeAIOverdueCurrentDueRecords(selectedRecordIds)
                    : routeOverdueCurrentDueRecords(selectedRecordIds);
                system.debug('routedGroups '+routedGroups);
                for (RoutedGroup gr : routedGroups) {
                    String callType = getCampaignCallType(gr.campaignName);
                    system.debug('callType '+callType);
                    List<SObject> eligibleCallingLists = getEligibleCallingListsForCampaign(callType, gr.callingListIds, gr.campaignName);
                    
                    if (!eligibleCallingLists.isEmpty()) {
                        List<Id> eligibleIds = new List<Id>();
                        for (SObject obj : eligibleCallingLists) {
                            eligibleIds.add((Id) obj.get('Id'));
                        }
                        campaignToRecordIdsMap.put(gr.campaignName, eligibleIds);
                        totalEligibleRecords += eligibleIds.size();
                    }
                }
            } else {
                // Single campaign - all records go to one campaign
                String callType = getCampaignCallType(optype);
                List<SObject> eligibleCallingLists = getEligibleCallingListsForCampaign(callType, selectedRecordIds, optype);
                
                if (!eligibleCallingLists.isEmpty()) {
                    List<Id> eligibleIds = new List<Id>();
                    for (SObject obj : eligibleCallingLists) {
                        eligibleIds.add((Id) obj.get('Id'));
                    }
                    campaignToRecordIdsMap.put(optype, eligibleIds);
                    totalEligibleRecords += eligibleIds.size();
                }
            }
            
            if (campaignToRecordIdsMap.isEmpty()) {
                return new CampaignStartResponse(false, 0, 'No eligible records found.', 0);
            }
            
            CampaignCallStatusBatch batchJob = new CampaignCallStatusBatch(campaignToRecordIdsMap);
            Database.executeBatch(batchJob, BATCH_CHUNK_SIZE);
            
            return new CampaignStartResponse(
                true,
                202,
                'Campaign initiated. ' + totalEligibleRecords + 
                ' records queued for processing in batch across ' + campaignToRecordIdsMap.size() + ' campaign(s).',
                totalEligibleRecords
            );
            
        } catch (Exception e) {
            system.debug('Failed to initiate campaign: ' + e.getMessage());
            throw new AuraHandledException('Failed to initiate campaign: ' + e.getMessage());
        }
    }
    
    public static CampaignDetailsInfo getCampaignDetailsByCampaignName(String campaignName) {
        Schema.SObjectType campaignDetailsType = Schema.getGlobalDescribe().get(CAMPAIGN_DETAILS_OBJECT_API);
        
        if (campaignDetailsType == null || String.isBlank(campaignName)) {
            return null;
        }
        
        Map<String, Schema.SObjectField> fieldMap = campaignDetailsType.getDescribe().fields.getMap();
        
        if (!fieldMap.containsKey(CAMPAIGN_NAME_FIELD_API) || !fieldMap.containsKey(CONTACT_LIST_ID_FIELD_API)) {
            return null;
        }
        
        List<String> selectedFields = new List<String>{ CONTACT_LIST_ID_FIELD_API };
            addSelectableField(fieldMap, selectedFields, CAMPAIGN_ID_FIELD_API);
        
        String query =
            'SELECT ' + String.join(selectedFields, ', ') +
            ' FROM ' + CAMPAIGN_DETAILS_OBJECT_API +
            ' WHERE ' + CAMPAIGN_NAME_FIELD_API + ' = :campaignName' +
            ' LIMIT 1';
        
        List<SObject> results = Database.query(query);
        system.debug('results '+results);
        if (results.isEmpty()) {
            return null;
        }
        
        String resolvedCallQueueId = (String) results[0].get(CONTACT_LIST_ID_FIELD_API);
        String resolvedCampaignId = fieldMap.containsKey(CAMPAIGN_ID_FIELD_API)
            ? (String) results[0].get(CAMPAIGN_ID_FIELD_API)
            : null;
        
        return new CampaignDetailsInfo(resolvedCallQueueId, resolvedCampaignId);
    }
    
    public static Boolean isAICampaign(String campaignName) {
        return campaignName != null && campaignName.trim().toLowerCase().startsWith('ai ');
    }
    
    public static Boolean isRepushCampaignType(String campaignName) {
        return campaignName != null && REPUSH_CAMPAIGN_TYPES.contains(campaignName.trim());
    }
    
    public static CampaignStartResponse sendStartCampaignCallout(String optype, String callQueueId, String campaignId) {
        return sendStartCampaignCalloutInternal(optype, callQueueId, campaignId, START_CAMPAIGN_PATH);
    }
    
    public static CampaignStartResponse sendStartAICampaignCallout(String optype, String callQueueId, String campaignId) {
        system.debug('Inside AI Campaign Callout');
        List<Exception__c> logList = new List<Exception__c>();
        HttpRequest request = null;
        HttpResponse response = null;
        String requestBody = null;
        String responseBody = null;
        Integer statusCode = 0;
        CampaignStartResponse result;
        
        try {
            request = new HttpRequest();
            request.setEndpoint('callout:' + SAMANA_NAMED_CREDENTIAL + SAMANA_WEBHOOK_PATH);
            request.setMethod('POST');
            request.setHeader('Content-Type', 'application/json');
            request.setTimeout(30000);
            
            SamanaAICampaignRequest payload = new SamanaAICampaignRequest(optype);
            request.setBody(JSON.serialize(payload));
            requestBody = request.getBody();
            
            response = new Http().send(request);
            statusCode = response.getStatusCode();
            responseBody = response.getBody();
            
            logList.add(Logger.createIntegrationLog(
                'INTEGRATION',
                requestBody,
                responseBody,
                'AI Campaign: ' + optype,
                null,
                'CampaignCallService',
                'sendStartAICampaignCallout',
                statusCode == 200 ? 'Success - Status Code: ' + statusCode : 'Failure - Status Code: ' + statusCode,
                false
            ));
            
            if (statusCode != 200) {
                logList.add(Logger.createIntegrationExceptionLog(
                    'Exception',
                    new AuraHandledException('HTTP Status: ' + statusCode + ' - ' + responseBody),
                    'AI Campaign: ' + optype,
                    null,
                    requestBody,
                    responseBody
                ));
            }
            
            result = new CampaignStartResponse(statusCode == 200, statusCode, responseBody);
            
        } catch (Exception e) {
            
            logList.add(Logger.createIntegrationExceptionLog(
                'Exception',
                e,
                'AI Campaign: ' + optype,
                null,
                requestBody,
                responseBody
            ));
            
            result = new CampaignStartResponse(false, 0, 'Callout failed: ' + e.getMessage());
        }
        
        result.logRecords = logList;
        return result;
    }
    
    private static CampaignStartResponse sendStartCampaignCalloutInternal(String optype, String callQueueId, String campaignId, String path) {
        
        List<Exception__c> logList = new List<Exception__c>();
        String namedCredential = runningInASandbox ? 'Boomi_SB' : 'Boomi_Prod';
        HttpRequest request = null;
        HttpResponse response = null;
        String requestBody = null;
        String responseBody = null;
        Integer statusCode = 0;
        CampaignStartResponse result;
        
        try {
            request = new HttpRequest();
            request.setEndpoint('callout:' + namedCredential + path);
            request.setMethod('POST');
            request.setHeader('Content-Type', 'application/json');
            request.setHeader('Accept', 'application/json');
            request.setTimeout(30000);
            request.setBody(JSON.serialize(new StartCampaignRequest(optype, callQueueId, campaignId)));
            requestBody = request.getBody();
            
            response = new Http().send(request);
            statusCode = response.getStatusCode();
            responseBody = response.getBody();
            
            logList.add(Logger.createIntegrationLog(
                'INTEGRATION',
                requestBody,
                responseBody,
                optype + ' | CallQueueId: ' + callQueueId + ' | CampaignId: ' + campaignId,
                null,
                'CampaignCallService',
                'sendStartCampaignCallout',
                statusCode == 200 ? 'Success - Status Code: ' + statusCode : 'Failure - Status Code: ' + statusCode,
                true
            ));
            
            if (statusCode != 200) {
                logList.add(Logger.createIntegrationExceptionLog(
                    'Exception',
                    new AuraHandledException('HTTP Status: ' + statusCode + ' - ' + responseBody),
                    optype + ' | CallQueueId: ' + callQueueId + ' | CampaignId: ' + campaignId,
                    null,
                    requestBody,
                    responseBody
                ));
            }
            
            result = new CampaignStartResponse(statusCode == 200, statusCode, responseBody);
            
        } catch (Exception e) {
            
            logList.add(Logger.createIntegrationExceptionLog(
                'Exception',
                e,
                optype + ' | CallQueueId: ' + callQueueId + ' | CampaignId: ' + campaignId,
                null,
                requestBody,
                responseBody
            ));
            
            result = new CampaignStartResponse(false, 0, 'Callout failed: ' + e.getMessage());
        }
        
        result.logRecords = logList;
        return result;
    }
    
    public static String getCampaignCallType(String campaignName) {
        String normalizedCampaignName = campaignName == null ? '' : campaignName.trim().toLowerCase();
        
        if (normalizedCampaignName.startsWith('robo') || normalizedCampaignName.startsWith('ai robo')) {
            return ROBO_CALL_TYPE;
        }
        
        if (normalizedCampaignName.startsWith('preview')) {
            return PREVIEW_CALL_TYPE;
        }
        
        throw new AuraHandledException('Campaign name must start with Robo or Preview.');
    }
    
    public static List<SObject> getEligibleCallingListsForCampaign(String callType, List<Id> recordIds, String campaignName) {
        Schema.SObjectType callingListType = Schema.getGlobalDescribe().get(CALLING_LIST_OBJECT_API);
        
        if (callingListType == null || recordIds == null || recordIds.isEmpty()) {
            return new List<SObject>();
        }
        
        Map<String, Schema.SObjectField> fieldMap = callingListType.getDescribe().fields.getMap();
        List<String> selectedFields = new List<String>{ 'Id' };
            
        String counterField = callType == ROBO_CALL_TYPE ? ROBO_CAMPAIGN_COUNTER_FIELD_API : PREVIEW_CAMPAIGN_COUNTER_FIELD_API;
        
        String statusField;
        if (isAICampaign(campaignName)) {
            statusField = AI_CAMPAIGN_STATUS_ROBO_FIELD_API;
        } else {
            statusField = callType == ROBO_CALL_TYPE ? CAMPAIGN_STATUS_ROBO_FIELD_API : CAMPAIGN_STATUS_PREVIEW_FIELD_API;
        }
        
        addSelectableField(fieldMap, selectedFields, counterField);
        addSelectableField(fieldMap, selectedFields, statusField);
        
        List<String> whereConditions = new List<String>{
            'Id IN :recordIds',
                'RecordType.DeveloperName = \'Collection_List\'',
                '(' + statusField + ' = null OR ' + statusField + ' = \'\' OR ' + statusField + ' = \'Campaign Completed\')'
                };
                    
                    String query = 'SELECT ' + String.join(selectedFields, ', ') +
                    ' FROM Calling_List__c' +
                    ' WHERE ' + String.join(whereConditions, ' AND ');
        
        return Database.query(query);
    }
    
    public static void createCampaignHistoryRecordsBulk(List<SObject> callingLists, String callType, String campaignName, String callQueueId) 
    {
        List<Campaign_History__c> historyRecords = new List<Campaign_History__c>();
        Map<String, Schema.SObjectField> historyFieldMap = Schema.SObjectType.Campaign_History__c.fields.getMap();
        
        Boolean canSetCampaignName = historyFieldMap.containsKey(HISTORY_CAMPAIGN_NAME_FIELD_API)
            && historyFieldMap.get(HISTORY_CAMPAIGN_NAME_FIELD_API).getDescribe().isCreateable();
        
        Boolean canSetCallingListQueueId = historyFieldMap.containsKey(HISTORY_CALLING_LIST_QUEUE_ID_FIELD_API)
            && historyFieldMap.get(HISTORY_CALLING_LIST_QUEUE_ID_FIELD_API).getDescribe().isCreateable();
        
        Id currentUserId = UserInfo.getUserId();
        Date currentDate = Date.today();
        String batchName = campaignName + ' ' + currentDate.day() + '/' + currentDate.month() + '/' + currentDate.year();
        
        for (SObject callingList : callingLists) {
            Id callingListId = (Id) callingList.get('Id');
            
            Campaign_History__c history = new Campaign_History__c();
            history.Calling_List__c = callingListId;
            if(campaignName == 'Robo - Current month upcoming due Acc'){
                history.Call_Type__c = 'Robo - Current month upcoming due Accounts';
            }else if(campaignName == 'AI Robo - Current month upcoming due Acc'){
                history.Call_Type__c = 'AI Robo - Current month upcoming due Accounts';
            }else{
                history.Call_Type__c = campaignName;
            }
            
            history.Push_Date__c = currentDate;
            history.Pushed_By__c = currentUserId;
            history.Batch_Name__c = batchName;
            
            if (canSetCampaignName) {
                history.put(HISTORY_CAMPAIGN_NAME_FIELD_API, campaignName);
            }
            
            if (canSetCallingListQueueId) {
                history.put(HISTORY_CALLING_LIST_QUEUE_ID_FIELD_API, callQueueId);
            }
            
            historyRecords.add(history);
        }
        
        if (!historyRecords.isEmpty()) {
            insert historyRecords;
        }
    }
    
    public static void updateCallingListsStatus(List<Id> callingListIds, String callType, String batchName, String campaignName) {
        if (callingListIds == null || callingListIds.isEmpty()) {
            return;
        }
        
        Schema.SObjectType callingListType = Schema.getGlobalDescribe().get(CALLING_LIST_OBJECT_API);
        Map<String, Schema.SObjectField> fieldMap = callingListType.getDescribe().fields.getMap();
        
        String statusField;
        String batchField;
        
        if (isAICampaign(campaignName)) {
            statusField = AI_CAMPAIGN_STATUS_ROBO_FIELD_API;
        } else {
            statusField = callType == ROBO_CALL_TYPE ? CAMPAIGN_STATUS_ROBO_FIELD_API : CAMPAIGN_STATUS_PREVIEW_FIELD_API;
        }
        
        
        if (isAICampaign(campaignName)) {
            batchField = AI_CAMPAIGN_BATCH_ROBO_FIELD_API;
        }else{
            batchField = callType == ROBO_CALL_TYPE ? CAMPAIGN_BATCH_ROBO_FIELD_API : CAMPAIGN_BATCH_PREVIEW_FIELD_API;
        }
        
        
        if (!fieldMap.containsKey(statusField)) {
            System.debug('Status field ' + statusField + ' does not exist on Calling_List__c');
            return;
        }
        
        List<String> selectedFields = new List<String>();
        selectedFields.add('Id');
        selectedFields.add(statusField);     
        
        List<SObject> callingLists = Database.query('SELECT ' + String.join(selectedFields, ', ') +' FROM Calling_List__c WHERE Id IN :callingListIds');
        
        List<SObject> callingListsToUpdate = new List<SObject>();
        
        for (SObject callingList : callingLists) {
            SObject callingListToUpdate = callingListType.newSObject();
            callingListToUpdate.put('Id', callingList.get('Id'));
            callingListToUpdate.put(statusField, CAMPAIGN_INITIATED_STATUS);
            callingListToUpdate.put(batchField, batchName);
            callingListsToUpdate.add(callingListToUpdate);
        }
        
        if (!callingListsToUpdate.isEmpty()) {
            Database.SaveResult[] saveResults = Database.update(callingListsToUpdate, false);
        }
    }
    
    public static List<RoutedGroup> routeOverdueCurrentDueRecords(List<Id> recordIds) {
        return doRouteOverdueCurrentDueRecords(recordIds, false);
    }
    
    public static List<RoutedGroup> routeAIOverdueCurrentDueRecords(List<Id> recordIds) {
        return doRouteOverdueCurrentDueRecords(recordIds, true);
    }
    
    private static List<RoutedGroup> doRouteOverdueCurrentDueRecords(List<Id> recordIds, Boolean isAI) {
        Map<String, RoutedGroup> groupsByCampaignName = new Map<String, RoutedGroup>();
        
        Schema.SObjectType callingListType = Schema.getGlobalDescribe().get(CALLING_LIST_OBJECT_API);
        if (callingListType == null || recordIds == null || recordIds.isEmpty()) {
            return new List<RoutedGroup>();
        }
        
        Map<String, Schema.SObjectField> fieldMap = callingListType.getDescribe().fields.getMap();
        
        if (!fieldMap.containsKey(CURRENT_MONTH_DUE_FIELD_API) || !fieldMap.containsKey(BALANCE_DUE_FIELD_API)) {
            throw new AuraHandledException(
                'Required fields ' + CURRENT_MONTH_DUE_FIELD_API + ' / ' + BALANCE_DUE_FIELD_API +
                ' are not available on Calling_List__c.'
            );
        }
        
        List<SObject> records = Database.query(
            'SELECT Id, ' + CURRENT_MONTH_DUE_FIELD_API + ', ' + BALANCE_DUE_FIELD_API +
            ' FROM Calling_List__c WHERE Id IN :recordIds'
        );
        
        String combinedTarget = isAI ? CAMPAIGN_NAME_AI_OVERDUE_CURRENT_DUE : CAMPAIGN_NAME_OVERDUE_CURRENT_DUE;
        String currentMonthOnlyTarget = isAI ? CAMPAIGN_NAME_AI_CURRENT_MONTH_DUE_ONLY : CAMPAIGN_NAME_CURRENT_MONTH_DUE_ONLY;
        String overdueOnlyTarget = isAI ? CAMPAIGN_NAME_AI_OVERDUE_ONLY : CAMPAIGN_NAME_OVERDUE_ONLY;
        
        for (SObject record : records) {
            Decimal currentMonthDue = (Decimal) record.get(CURRENT_MONTH_DUE_FIELD_API);
            Decimal balanceDue = (Decimal) record.get(BALANCE_DUE_FIELD_API);
            
            Boolean hasCurrentMonthDue = currentMonthDue != null && currentMonthDue > 0;
            Boolean hasBalanceDue = balanceDue != null && balanceDue > 0;
            
            String targetCampaignName;
            
            if (hasCurrentMonthDue && hasBalanceDue) {
                targetCampaignName = combinedTarget;
            } else if (hasCurrentMonthDue) {
                targetCampaignName = currentMonthOnlyTarget;
            } else if (hasBalanceDue) {
                targetCampaignName = overdueOnlyTarget;
            } else {
                continue;
            }
            
            if (!groupsByCampaignName.containsKey(targetCampaignName)) {
                
                // AI campaigns don't need Campaign_Details__c - the Samana webhook
                // only requires the campaign name in the request body. Skip the lookup
                // entirely and build a RoutedGroup with null callQueueId/campaignId.
                CampaignDetailsInfo campaignDetails;
                
                if (isAI) {
                    campaignDetails = new CampaignDetailsInfo(null, null);
                } else {
                    campaignDetails = getCampaignDetailsByCampaignName(targetCampaignName);
                    
                    if (campaignDetails == null || String.isBlank(campaignDetails.callQueueId)) {
                        throw new AuraHandledException(
                            'No Calling List Id configured in Campaign_Details__c for "' + targetCampaignName + '".'
                        );
                    }
                }
                
                groupsByCampaignName.put(
                    targetCampaignName,
                    new RoutedGroup(targetCampaignName, campaignDetails.callQueueId, campaignDetails.campaignId)
                );
            }
            
            groupsByCampaignName.get(targetCampaignName).callingListIds.add((Id) record.get('Id'));
        }
        
        return groupsByCampaignName.values();
    }
    
    private static List<Id> normalizeIds(List<Id> recordIds) {
        List<Id> normalizedIds = new List<Id>();
        Set<Id> seenIds = new Set<Id>();
        
        if (recordIds == null) {
            return normalizedIds;
        }
        
        for (Id recordId : recordIds) {
            if (recordId != null && !seenIds.contains(recordId)) {
                seenIds.add(recordId);
                normalizedIds.add(recordId);
            }
        }
        
        return normalizedIds;
    }
    
    private static CampaignStartResponse updateRepushCampaignStatus(String optype, List<Id> selectedRecordIds) {
        Schema.SObjectType callingListType = Schema.getGlobalDescribe().get(CALLING_LIST_OBJECT_API);
        
        if (callingListType == null) {
            return new CampaignStartResponse(false, 0, 'Calling_List__c object not found.', 0);
        }
        
        Map<String, Schema.SObjectField> fieldMap = callingListType.getDescribe().fields.getMap();
        
        if (!fieldMap.containsKey(REPUSH_CAMPAIGN_FIELD_API)) {
            return new CampaignStartResponse(
                false, 0, 'Field ' + REPUSH_CAMPAIGN_FIELD_API + ' does not exist on Calling_List__c.', 0
            );
        }
        
        try {
            List<SObject> recordsToUpdate = new List<SObject>();
            
            for (Id recordId : selectedRecordIds) {
                SObject record = callingListType.newSObject();
                record.put('Id', recordId);
                record.put(REPUSH_CAMPAIGN_FIELD_API, optype);
                recordsToUpdate.add(record);
            }
            
            Database.SaveResult[] saveResults = Database.update(recordsToUpdate, false);
            
            Integer successCount = 0;
            for (Database.SaveResult sr : saveResults) {
                if (sr.isSuccess()) {
                    successCount++;
                }
            }
            
            return new CampaignStartResponse(
                true,
                202,
                successCount + ' record(s) updated with "' + CAMPAIGN_INITIATED_STATUS + '" for "' + optype + '".',
                successCount
            );
            
        } catch (Exception e) {
            throw new AuraHandledException('Failed to update campaign status: ' + e.getMessage());
        }
    }
    
    private static Set<String> normalizeNames(List<String> recordNames) {
        Set<String> normalizedNames = new Set<String>();
        
        if (recordNames == null) {
            return normalizedNames;
        }
        
        for (String recordName : recordNames) {
            if (String.isNotBlank(recordName)) {
                normalizedNames.add(recordName.trim());
            }
        }
        
        return normalizedNames;
    }
    
    private static void addSelectableField(
        Map<String, Schema.SObjectField> fieldMap,
        List<String> selectedFields,
        String fieldApiName
    ) {
        if (fieldMap.containsKey(fieldApiName) && !selectedFields.contains(fieldApiName)) {
            selectedFields.add(fieldApiName);
        }
    }
    
    @TestVisible
    private static Boolean runningInASandbox {
        get {
            if (runningInASandbox == null) {
                runningInASandbox = System.URL.getOrgDomainUrl().toExternalForm().containsIgnoreCase('.sandbox.');
            }
            return runningInASandbox;
        }
        set;
    }  
}