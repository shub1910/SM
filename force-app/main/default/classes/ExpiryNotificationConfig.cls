public class ExpiryNotificationConfig {
    public Id agreementTemplateId { get; private set; }
    public Id documentTemplateId { get; private set; }
    public Id orgWideEmailId { get; private set; }

    public ExpiryNotificationConfig() {
        Expiry_Notification_Config__mdt cfg = Expiry_Notification_Config__mdt.getInstance('Default');
        
        if (cfg == null) return;

        if (cfg.Agreement_Template_DeveloperName__c != null) {
            List<EmailTemplate> at = [SELECT Id FROM EmailTemplate WHERE DeveloperName = :cfg.Agreement_Template_DeveloperName__c];
            if (!at.isEmpty()) agreementTemplateId = at[0].Id;
        }
        if (cfg.Document_Template_DeveloperName__c != null) {
            List<EmailTemplate> dt = [SELECT Id FROM EmailTemplate WHERE DeveloperName = :cfg.Document_Template_DeveloperName__c];
            if (!dt.isEmpty()) documentTemplateId = dt[0].Id;
        }

        if (cfg.Org_Wide_Email_Address__c != null) {
            List<OrgWideEmailAddress> ow = [SELECT Id FROM OrgWideEmailAddress WHERE Address = :cfg.Org_Wide_Email_Address__c];
            if (!ow.isEmpty()) orgWideEmailId = ow[0].Id;
        }
        if (orgWideEmailId == null) {
            List<OrgWideEmailAddress> anyOw = [SELECT Id FROM OrgWideEmailAddress];
            if (!anyOw.isEmpty()) orgWideEmailId = anyOw[0].Id;
        }
    }
}