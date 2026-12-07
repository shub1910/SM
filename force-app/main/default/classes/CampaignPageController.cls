public without sharing class CampaignPageController {

    @AuraEnabled
    public static Id createRoadShowCampaign(String jsonPayload) {
        if (String.isBlank(jsonPayload)) {throw new AuraHandledException('Payload empty.');}
        CampaignRequestWrapper request = (CampaignRequestWrapper) JSON.deserialize(jsonPayload, CampaignRequestWrapper.class);
        request.campaign.RecordTypeId = Schema.SObjectType.Campaign__c.getRecordTypeInfosByDeveloperName().get('Roadshow_Campaign').getRecordTypeId();
        request.campaign.Type__c = 'Roadshow';
        request.campaign.Active__c = true;
        request.campaign.Status__c = 'Approved';

        insert request.campaign;

        List<ContentDocumentLink> allLinks = collectFiles(request.campaign.Id, request.campaignFiles);

        if (request.marketingMaterials != null) {
            List<Marketing_Material__c> mmList = new List<Marketing_Material__c>();
            for (MarketingMaterialWrapper wrap : request.marketingMaterials) {
                wrap.record.Campaign__c = request.campaign.Id;
                mmList.add(wrap.record);
            }
            
            insert mmList;

            for (Integer i=0;i<mmList.size();i++) allLinks.addAll(collectFiles(mmList[i].Id, request.marketingMaterials[i].files));
        }

        if (request.agencyCampaigns != null) {
            List<Agency_Campaign__c> acList = new List<Agency_Campaign__c>();
            for (AgencyCampaignWrapper wrap : request.agencyCampaigns) {
                wrap.record.Campaign__c = request.campaign.Id;
                acList.add(wrap.record);
            }

            insert acList;

            for (Integer i=0;i<acList.size();i++) allLinks.addAll(collectFiles(acList[i].Id, request.agencyCampaigns[i].files));
        }

        if (!allLinks.isEmpty()) insert allLinks;

        return request.campaign.Id;
    }

    private static List<ContentDocumentLink> collectFiles(Id parentId, List<FileWrapper> wrappers) {
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        if (wrappers == null) return links;
        for (FileWrapper w : wrappers) {
            if (w.files == null) continue;
            for (FileDetail f : w.files) {
                if (f.contentDocumentId != null) links.add(new ContentDocumentLink(ContentDocumentId=f.contentDocumentId, LinkedEntityId=parentId, ShareType='V', Visibility='AllUsers'));
            }
        }
        return links;
    }
    
    @AuraEnabled(cacheable=true)
    public static String getCampaignFormJson() {
        Constants__mdt config = [
            SELECT JSON__c,Number__c FROM Constants__mdt WHERE Type__c='Roadshow' LIMIT 1
        ];
        return config.JSON__c;
    }

    @AuraEnabled
    public static List<Campaign__c> getAvailableCampaigns(Id userId, String filter) {

        Date today = Date.today();
        List<Campaign__c> campaigns = new List<Campaign__c>();
        String profileName = [SELECT Profile.Name FROM User WHERE Id = :userId].Profile.Name;
    
        Constants__mdt config = [SELECT Number__c ,Text__c FROM Constants__mdt WHERE Type__c='Roadshow' LIMIT 1];

        List<String> notType = parseListString(config.Text__c);
        

        List<String> statusList = new List<String>{'Approved'};
    
        if(profileName == 'Promotion Venue') {
            campaigns = [
                SELECT Id, Name, Start_Date__c, End_Date__c, Type__c  FROM Campaign__c
                WHERE Type__c = 'Promotion Venue'
                  AND Status__c IN :statusList
                  AND Active__c = true
                ORDER BY Start_Date__c DESC
            ];
            return campaigns;
        }
    
        campaigns = [
            SELECT Id, Name, Start_Date__c, End_Date__c, RecordType.DeveloperName, Type__c
            FROM Campaign__c
            WHERE Status__c IN :statusList
              AND Active__c = true
              AND Type__c NOT IN : notType
              AND RecordType.DeveloperName != 'Roadshow_Campaign'
            ORDER BY Start_Date__c DESC
        ];
    

        if(filter == 'All' || filter == 'Roadshow') {
            Integer days = (config?.Number__c != null) ? Integer.valueOf(config.Number__c) : 0;
            
            campaigns.addAll([
                SELECT Id, Name, Start_Date__c,Type__c, End_Date__c, RecordType.DeveloperName
                FROM Campaign__c
                WHERE Id IN (SELECT Campaign__c FROM Campaign_Member__c WHERE Campaign_Member__c=:userId AND Active__c = TRUE)
                  AND RecordType.DeveloperName='Roadshow_Campaign'
                  AND Status__c IN :statusList
                  AND Active__c = true
                  AND Start_Date__c <= :today
                  AND End_Date__c >= :today.addDays(-days)
                ORDER BY Start_Date__c DESC
            ]);
        }
    
        return campaigns;
    }


    @AuraEnabled(cacheable=true)
    public static Campaign__c getCampaignById(Id recordId) {

        if (recordId == null) return null;

        Id campaignId;
        Schema.SObjectType objType = recordId.getSObjectType();

        if (objType == Lead.SObjectType) {
            Lead l = [SELECT Campaign__c FROM Lead WHERE Id = :recordId LIMIT 1];
            campaignId = l.Campaign__c;

        } else if (objType == EOI__c.SObjectType) {
            EOI__c eoi = [SELECT Campaign__c FROM EOI__c WHERE Id = :recordId LIMIT 1];
            campaignId = eoi.Campaign__c;

        } else if (objType == Deal_Exception_Request__c.SObjectType) {
            Deal_Exception_Request__c der = [  SELECT Campaign__c  FROM Deal_Exception_Request__c WHERE Id = :recordId  LIMIT 1  ];
            campaignId = der.Campaign__c;
        } else if (objType == Campaign__c.SObjectType) {
            campaignId = recordId;
        }

        if (campaignId == null) return null;

        return [
            SELECT Id, Name, Start_Date__c, End_Date__c, Type__c
            FROM Campaign__c
            WHERE Id = :campaignId
            LIMIT 1
        ];
    }
    
    private static List<String> parseListString(String jsonValue) {
        if (String.isEmpty(jsonValue)) {
            return new List<String>();
        }
        return (List<String>) JSON.deserialize(jsonValue, List<String>.class);
    }
    
    public class CampaignRequestWrapper {
        public Campaign__c campaign;
        public List<FileWrapper> campaignFiles;
        public List<MarketingMaterialWrapper> marketingMaterials;
        public List<AgencyCampaignWrapper> agencyCampaigns;
    }

    
    public class MarketingMaterialWrapper {
        public Marketing_Material__c record;
        public List<FileWrapper> files;
    }

    public class AgencyCampaignWrapper {
        public Agency_Campaign__c record;
        public List<FileWrapper> files;
    }

    public class FileWrapper {
        public String label;
        public List<FileDetail> files;
    }

    public class FileDetail {
        public String contentDocumentId;
    }
}