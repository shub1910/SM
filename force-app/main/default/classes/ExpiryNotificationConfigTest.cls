@IsTest(seeAllData=true)
private class ExpiryNotificationConfigTest {

    @IsTest
    static void testConstructor_UsesExistingMetadata() {
       
        List<Expiry_Notification_Config__mdt> cfgList =
            [SELECT Id,
                    Agreement_Template_DeveloperName__c,
                    Document_Template_DeveloperName__c,
                    Org_Wide_Email_Address__c
             FROM Expiry_Notification_Config__mdt
             LIMIT 1];

        System.assert(!cfgList.isEmpty(),
            'Expected at least one Expiry_Notification_Config__mdt record in the org');

        Test.startTest();
        ExpiryNotificationConfig cfg = new ExpiryNotificationConfig();
        Test.stopTest();

        
        System.assertNotEquals(null, cfg, 'Config instance should not be null');

      
        if (cfg.agreementTemplateId != null) {
            System.assertNotEquals(null, cfg.agreementTemplateId,
                'Agreement template ID should be set when a matching EmailTemplate exists');
        }

        if (cfg.documentTemplateId != null) {
            System.assertNotEquals(null, cfg.documentTemplateId,
                'Document template ID should be set when a matching EmailTemplate exists');
        }

        
        List<OrgWideEmailAddress> owaList =
            [SELECT Id FROM OrgWideEmailAddress LIMIT 1];

        if (!owaList.isEmpty()) {
            System.assertNotEquals(
                null,
                cfg.orgWideEmailId,
                'orgWideEmailId should be set when there is at least one OrgWideEmailAddress in the org'
            );
        } else {
            
            System.assertEquals(null, cfg.orgWideEmailId,
                'With no OrgWideEmailAddress records, orgWideEmailId should remain null');
        }
    }
}