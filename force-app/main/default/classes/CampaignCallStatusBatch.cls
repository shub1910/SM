public class CampaignCallStatusBatch implements Database.Batchable<SObject>, Database.Stateful, Database.AllowsCallouts {
    
    private final Map<String, List<Id>> campaignToRecordIdsMap;
    private Map<String, List<Id>> processedRecordIdsByCampaign = new Map<String, List<Id>>();
    private Map<Id, String> campaignNameByRecordId = new Map<Id, String>();
    
    public CampaignCallStatusBatch(Map<String, List<Id>> campaignToRecordIdsMap) {
        this.campaignToRecordIdsMap = campaignToRecordIdsMap;
        
        if (campaignToRecordIdsMap != null) {
            for (String campaignName : campaignToRecordIdsMap.keySet()) {
                List<Id> ids = campaignToRecordIdsMap.get(campaignName);
                
                for (Id recordId : ids) {
                    campaignNameByRecordId.put(recordId, campaignName);
                }
            }
        }
    }
    
    public CampaignCallStatusBatch() {
        this.campaignToRecordIdsMap = null;
    }
    
    public Database.QueryLocator start(Database.BatchableContext context) {
        String query;
        
        if (campaignToRecordIdsMap != null && !campaignToRecordIdsMap.isEmpty()) {
            Set<Id> allRecordIds = new Set<Id>(campaignNameByRecordId.keySet());
            
            query = 'SELECT Id, Name FROM Calling_List__c WHERE Id IN :allRecordIds';
            
        } else {
            query = 'SELECT Id, Name, Current_Month_Due__c, Balance_Due_Collection_Property__c, ' +
                'Campaign_Status_Robo__c, Campaign_Batch_Robo__c, ' +
                'Campaign_Status_Preview__c, Campaign_Batch_Preview__c ' +
                'FROM Calling_List__c ' +
                'WHERE CreatedDate = THIS_MONTH ' +
                'AND RecordType.DeveloperName = \'Collection_List\' ' +
                'AND Campaign_Status_Robo__c != \'Campaign Completed\' ' +
                'AND Campaign_Status_Robo__c != \'\' ' +
                'AND (' +
                'Campaign_Batch_Robo__c LIKE \'Robo - Current month upcoming due Acc%\' ' +
                'OR Campaign_Batch_Robo__c LIKE \'Robocall Overdue + Current Due%\' ' +
                'OR Campaign_Batch_Robo__c LIKE \'Robo - Overdue Accounts%\'' +
                ')';
        }
        
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext context, List<Calling_List__c> scope) {
        Map<String, List<Id>> recordsByCampaignForThisChunk = new Map<String, List<Id>>();
        
        for (Calling_List__c callingList : scope) {
            String campaignName;
            
            if (campaignToRecordIdsMap != null && !campaignToRecordIdsMap.isEmpty()) {
                campaignName = campaignNameByRecordId.get(callingList.Id);
            } else {
                campaignName = resolveCampaignNameForManualRun(callingList);
            }
            
            if (String.isBlank(campaignName)) {
                continue;
            }
            
            if (!recordsByCampaignForThisChunk.containsKey(campaignName)) {
                recordsByCampaignForThisChunk.put(campaignName, new List<Id>());
            }
            recordsByCampaignForThisChunk.get(campaignName).add(callingList.Id);
        }
        
        for (String campaignName : recordsByCampaignForThisChunk.keySet()) {
            List<Id> callingListIds = recordsByCampaignForThisChunk.get(campaignName);
            
            try {
                processCampaignGroup(campaignName, callingListIds);
            } catch (Exception e) {
                System.debug('failed processing campaign "' + campaignName + '" - ' + e.getMessage());
            }
        }
    }
    
    private void processCampaignGroup(String campaignName, List<Id> callingListIds) {
        
        // AI campaigns don't need Campaign_Details__c lookup - the Samana webhook only
        // requires the campaign name. Build an empty details object so downstream calls
        // (createCampaignHistoryRecordsBulk, updateCallingListsStatus) still work fine
        // with a null callQueueId.
        CampaignCallService.CampaignDetailsInfo campaignDetails;
        
        if (CampaignCallService.isAICampaign(campaignName)) {
            campaignDetails = new CampaignCallService.CampaignDetailsInfo(null, null);
        } else {
            campaignDetails = CampaignCallService.getCampaignDetailsByCampaignName(campaignName);
            
            if (campaignDetails == null || String.isBlank(campaignDetails.callQueueId)) {
                System.debug('no Contact List Id configured for ' + campaignName);
                return;
            }
        }
        
        String callType = CampaignCallService.getCampaignCallType(campaignName);
        
        Date currentDate = Date.today();
        String batchName = campaignName + ' ' + currentDate.day() + '/' + currentDate.month() + '/' + currentDate.year();
        
        List<SObject> callingListsForHistory = new List<SObject>();
        for (Id recordId : callingListIds) {
            callingListsForHistory.add(new Calling_List__c(Id = recordId));
        }
        
        CampaignCallService.createCampaignHistoryRecordsBulk(
            callingListsForHistory,
            callType,
            campaignName,
            campaignDetails.callQueueId
        );
        
        CampaignCallService.updateCallingListsStatus(
            callingListIds,
            callType,
            batchName,
            campaignName
        );
        
        if (!processedRecordIdsByCampaign.containsKey(campaignName)) {
            processedRecordIdsByCampaign.put(campaignName, new List<Id>());
        }
        processedRecordIdsByCampaign.get(campaignName).addAll(callingListIds);
    }
    
    public void finish(Database.BatchableContext context) {
        if (processedRecordIdsByCampaign.isEmpty()) {
            return;
        }
        
        List<Exception__c> allLogs = new List<Exception__c>();
        
        for (String campaignName : processedRecordIdsByCampaign.keySet()) {
            List<Id> callingListIds = processedRecordIdsByCampaign.get(campaignName);
            
            if (callingListIds == null || callingListIds.isEmpty()) {
                continue;
            }
            
            try {
                
                // AI campaigns don't need Campaign_Details__c lookup - the callout
                // only needs the campaign name in its request body.
                CampaignCallService.CampaignDetailsInfo campaignDetails;
                
                if (CampaignCallService.isAICampaign(campaignName)) {
                    campaignDetails = new CampaignCallService.CampaignDetailsInfo(null, null);
                } else {
                    campaignDetails = CampaignCallService.getCampaignDetailsByCampaignName(campaignName);
                    
                    if (campaignDetails == null || String.isBlank(campaignDetails.callQueueId)) {
                        continue;
                    }
                }
                
                CampaignCallService.CampaignStartResponse calloutResponse;
                
                if (CampaignCallService.isAICampaign(campaignName)) {
                    calloutResponse = CampaignCallService.sendStartAICampaignCallout(
                        campaignName,
                        campaignDetails.callQueueId,
                        campaignDetails.campaignId
                    );
                } else {
                    calloutResponse = CampaignCallService.sendStartCampaignCallout(
                        campaignName,
                        campaignDetails.callQueueId,
                        campaignDetails.campaignId
                    );
                }
                
                if (calloutResponse != null && calloutResponse.logRecords != null) {
                    allLogs.addAll(calloutResponse.logRecords);
                }
                
            } catch (Exception e) {
                allLogs.add(Logger.createIntegrationExceptionLog(
                    'Exception',
                    e,
                    'CampaignName: ' + campaignName,
                    null,
                    null,
                    null
                ));
            }
        }
        
        if (!allLogs.isEmpty()) {
            insert allLogs;
        }
    }
    
    
    public String resolveCampaignNameForManualRun(Calling_List__c callingList) {
        Boolean hasCurrentMonthDue = callingList.Current_Month_Due__c != null && callingList.Current_Month_Due__c > 0;
        Boolean hasBalanceDue = callingList.Balance_Due_Collection_Property__c != null && callingList.Balance_Due_Collection_Property__c > 0;
        
        if (hasCurrentMonthDue && hasBalanceDue) {
            return CampaignCallService.CAMPAIGN_NAME_OVERDUE_CURRENT_DUE;
        }
        
        if (hasCurrentMonthDue) {
            return CampaignCallService.CAMPAIGN_NAME_CURRENT_MONTH_DUE_ONLY;
        }
        
        if (hasBalanceDue) {
            return CampaignCallService.CAMPAIGN_NAME_OVERDUE_ONLY;
        }
        return '';
    }
}