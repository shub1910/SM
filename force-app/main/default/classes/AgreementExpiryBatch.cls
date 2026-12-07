public class AgreementExpiryBatch implements Database.Batchable<sObject>, Database.Stateful {
    
    private Integer daysBefore;
    private ExpiryNotificationConfig cfg; 
    
    public AgreementExpiryBatch(Integer daysBefore) {
        this.daysBefore = daysBefore;
        this.cfg = new ExpiryNotificationConfig();
    }
    
    public Database.QueryLocator start(Database.BatchableContext bc) {

        Date targetExpiryDate   = Date.today().addDays(daysBefore);
        Date registrationTarget = targetExpiryDate.addYears(-1);
       
        return Database.getQueryLocator([
            SELECT Id, Name, Email__c, Agency_Registration_Date__c,Agency_Registration_Date_Formula__c
            FROM Agency__c
            WHERE Agency_Registration_Date_Formula__c = :registrationTarget
            AND Agency_Registration_Date__c != NULL
            AND Email__c != NULL
        ]);
    }

    
    public void execute(Database.BatchableContext bc, List<sObject> scope) {
        if (cfg.agreementTemplateId == null) {
            return;
        }

        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        
        for (Agency__c a : (List<Agency__c>)scope) {
            if (String.isBlank(a.Email__c)) {
                continue;
            }
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { a.Email__c });
            mail.setTemplateId(cfg.agreementTemplateId);
            mail.setTargetObjectId(UserInfo.getUserId());
            mail.setTreatTargetObjectAsRecipient(false);
            mail.setSaveAsActivity(true);
            mail.setUseSignature(false);
            
            if (cfg.orgWideEmailId != null) {
                mail.setOrgWideEmailAddressId(cfg.orgWideEmailId);
            } else {
                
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