public class DocumentExpiryBatch implements Database.Batchable<SObject>, Database.Stateful {
    
    private Integer daysBefore;
    private ExpiryNotificationConfig cfg;
    private static id corporateRtId;
    private static id individualRtId;

    public DocumentExpiryBatch(Integer daysBefore) {
        this.daysBefore = daysBefore;
        this.cfg = new ExpiryNotificationConfig();
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date targetDate = Date.today().addDays(daysBefore);

        Set<String> uaeSubTypes = new Set<String>{
            'INDIVIDUAL UAE (NATIONAL OR RESIDENT)'   
        };

        Set<String> nonUaeSubTypes = new Set<String>{
            'INDIVIDUAL INTERNATIONAL'
        };

        Map<String, Id> rtNameToId = new Map<String, Id>();
        for (RecordType rt : [ SELECT Id, Name FROM RecordType WHERE SObjectType = 'Agency__c'AND Name IN ('Corporate', 'Individual')]) {
			if(rt.Name == 'Corporate') corporateRtId = rt.Id;
            if(rt.Name == 'Individual') individualRtId = rt.Id;
        }
        
        return Database.getQueryLocator([
            SELECT Id,
                   Name,
                   Email__c,
                   Trade_License_Expiry__c,
                   Passport_Expiry_Date__c,
                   Emirates_Expiry_Date__c,
                   RecordTypeId,
                   RecordType.DeveloperName,
                   Agency_SubType__c
            FROM Agency__c
            WHERE Email__c != NULL
            AND (
                    (RecordTypeId = :corporateRtId 
                     AND Trade_License_Expiry__c = :targetDate)

                 OR 

                    (RecordTypeId = :individualRtId
                     AND Agency_SubType__c IN :nonUaeSubTypes
                     AND Passport_Expiry_Date__c = :targetDate)

                 OR

                   
                    (RecordTypeId = :individualRtId
                     AND Agency_SubType__c IN :uaeSubTypes
                     AND Emirates_Expiry_Date__c = :targetDate)
                )
        ]);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
       
        if (cfg.documentTemplateId == null ) {
            return;
        }

        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        for (Agency__c a : (List<Agency__c>)scope) {
            if (String.isBlank(a.Email__c)) {
                continue;
            }
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { a.Email__c });
            mail.setTemplateId(cfg.documentTemplateId);
            mail.setTargetObjectId(UserInfo.getUserId()); 
            mail.setTreatTargetObjectAsRecipient(false);
            mail.setSaveAsActivity(true); 
            mail.setUseSignature(false);
            
            if (cfg.orgWideEmailId != null) {
                mail.setOrgWideEmailAddressId(cfg.orgWideEmailId);
            }
            mails.add(mail);
        }
        
        if (!mails.isEmpty()) {
            Messaging.sendEmail(mails, false);
        }
    }

    public void finish(Database.BatchableContext bc) {
    }
}