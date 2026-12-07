global without sharing class CustomCTIExtensionController implements purecloud.CTIExtension.ClickToDial,purecloud.CTIExtension.ScreenPop{
    //Current Logged In User Details
    private static final List<User> userList = [Select Id,Genesys_Queue_Id__c from User Where Id=:UserInfo.getUserId() limit 1]; 
    
    /*public String onSaveLog(String data) {
        String logId= 'Default';
        Map<String, Object> saveLogData = (Map<String, Object>) JSON.deserializeUntyped(data);
        Map<String, Object> interaction = ( Map<String, Object>) saveLogData.get('interaction');
        Map<String, Object> callLog = ( Map<String, Object>) saveLogData.get('callLog');
        system.debug('saveLogData>>'+saveLogData );
        system.debug('interaction >>'+interaction );
        system.debug('callLog >>'+callLog );
        return data;
    }*/
    
    public String onClickToDial(String data) {
        // Example: Specify On Behalf of Queue, Caller ID, Utilization Label, and Name for click-to-dial.
        Map<String, Object> clickToDialData = (Map<String, Object>) JSON.deserializeUntyped(data);
        Map<String,Object> callAttributes = new Map<String, Object>();
        clickToDialData.put('queueId', userList[0].Genesys_Queue_Id__c); // Genesys Queue Id on User
        callAttributes.put('SFDailingObjectName',(String)clickToDialData.get('objectName')); // Name of the Object
        callAttributes.put('SF_ObjType',(String)clickToDialData.get('object')); // Name of the Object Type => e.g. CallingList
        callAttributes.put('SF_ObjId',(String)clickToDialData.get('objectId')); // RecordId of the Object => e.g. CallingListObjectId
        callAttributes.put('Source','Genesys'); // RecordId of the Object => e.g. CallingListObjectId
        String customerName = getCustomerName((String)clickToDialData.get('objectId'));
        callAttributes.put('CustomerName',customerName );
        clickToDialData.put('attributes',callAttributes); 
        return JSON.serialize(clickToDialData);
    } 
    
    public static String getCustomerName(String objectId) {
        if (String.isBlank(objectId)) return null;
        
        // Normalize to 15-char to reliably read the prefix
        Id sfId;
        try {
            sfId = (Id) objectId;
        } catch (Exception e) {
            throw new IllegalArgumentException('Invalid Salesforce ID: ' + objectId);
        }
        
        String objType = sfId.getSObjectType().getDescribe().getName();
        
        if (objType == 'Calling_List__c') {
            Calling_List__c rec = [SELECT Account__r.Name FROM Calling_List__c WHERE Id = :sfId LIMIT 1];
            return rec.Account__r.Name;
            
        } else if (objType == 'Account') {
            Account rec = [SELECT Name FROM Account WHERE Id = :sfId LIMIT 1];
            return rec.Name;
            
        } else if (objType == 'Lead') {
            Lead rec = [SELECT Name FROM Lead WHERE Id = :sfId LIMIT 1];
            return rec.Name;
            
        } else {
            throw new IllegalArgumentException('Unsupported object type: ' + objType);
        }
    }   
    
    public String onScreenPop(String data) {

        Map<String, Object> screenPopData = (Map<String, Object>) JSON.deserializeUntyped(data);
        Map<String, Object> dataToReturn = new Map<String, Object>();
        Map<String, Object> interaction = ( Map<String, Object>) screenPopData.get('interaction');
        Map<String,Object> attributes= (Map<String,Object>)interaction.get('attributes');
        system.debug('attributes>>'+attributes);
        system.debug('data>>'+data);
        if (attributes.containsKey('sf_urlpop')) {
            dataToReturn.put('url',attributes.get('sf_urlpop')); 
            if(attributes != null && attributes.containskey('Participant.LeadId') && attributes.get('Participant.LeadId') != null) {
                Id leadId = (Id) attributes.get('Participant.LeadId');
                system.debug('leadId>>'+data);
                if (String.isNotBlank(leadId) && leadId.getSObjectType() == Lead.getSObjectType()) {
                    handleLeadAssignment(leadId);
                }
            }
             return JSON.serialize(dataToReturn);
        }
        else {
            return data;
        }
    }
    
    public void handleLeadAssignment(String leadId) {
        try {
            Lead leadRecord = [SELECT Id, Status, OwnerId FROM Lead WHERE Id = :leadId LIMIT 1];
            String currentStatus = leadRecord.Status;
            Id currentUserId = UserInfo.getUserId();
            if(currentUserId != leadRecord.OwnerId) {
                if (shouldShareLead(currentStatus)) {
                createLeadSharingRecord(leadId, currentUserId);
                }else if (shouldUpdateLeadOwner(currentStatus)) {
                    updateLeadOwner(leadId, currentUserId);
                }
            }
            
        } catch (Exception e) {
            System.debug('Error in handleLeadAssignment: ' + e.getMessage());
        }
    }
    
    private Boolean shouldShareLead(String status) {
        if (String.isBlank(status)) return false;
        
        List<AppSetting__mdt> sharingStatuses = [SELECT DeveloperName, Long_Text_Area_Value__c 
                                                 FROM AppSetting__mdt 
                                                 WHERE DeveloperName = 'CTI_Lead_Sharing_Status' 
                                                 LIMIT 1];
        
        if (sharingStatuses.isEmpty()) return false;
        
        String statusValues = sharingStatuses[0].Long_Text_Area_Value__c;
        if (String.isBlank(statusValues)) return false;
        
        List<String> statusList = statusValues.split(',');
        system.debug('statusList::: '+statusList);
        for (String validStatus : statusList) {
            if (validStatus.trim() == status) {
                return true;
            }
        }
        return false;
    }
    
    private Boolean shouldUpdateLeadOwner(String status) {
        if (String.isBlank(status)) return false;
        
        List<AppSetting__mdt> ownerUpdateStatuses = [SELECT DeveloperName, Long_Text_Area_Value__c 
                                                     FROM AppSetting__mdt 
                                                     WHERE DeveloperName = 'CTI_Lead_Owner_Update_Status' 
                                                     LIMIT 1];
        
        if (ownerUpdateStatuses.isEmpty()) return false;
        
        String statusValues = ownerUpdateStatuses[0].Long_Text_Area_Value__c;
        if (String.isBlank(statusValues)) return false;
        
        List<String> statusList = statusValues.split(',');
        for (String validStatus : statusList) {
            if (validStatus.trim() == status) {
                return true;
            }
        }
        return false;
    }
    
    private void createLeadSharingRecord(String leadId, Id userId) {
        List<LeadShare> existingShares = [SELECT Id FROM LeadShare 
                                          WHERE LeadId = :leadId 
                                          AND UserOrGroupId = :userId 
                                          LIMIT 1];
        
        if (existingShares.isEmpty()) {
            LeadShare leadShare = new LeadShare();
            leadShare.LeadId = leadId;
            leadShare.UserOrGroupId = userId;
            leadShare.LeadAccessLevel = 'Read';
            leadShare.RowCause = Schema.LeadShare.RowCause.Manual;
            Insert leadShare;
        }
    }
    
    private void updateLeadOwner(String leadId, Id userId) {
        Lead leadToUpdate = new Lead(Id = leadId,OwnerId = userId);
        update leadToUpdate;
    }
}