@isTest
public class Batch_UpdateLeadSalesRMOwnerTest {
    
    private static void createConfig(Boolean bypass, String query, String params) {
        Dynamic_SOQL_config__mdt config = new Dynamic_SOQL_config__mdt(
            DeveloperName = 'Batch_UpdateLeadTSAOwnerData',
            Used_for__c = 'Lead Batch',
            Query__c = query,
            Additional_ParamValues__c = params,
            Bypass_process__c = bypass
        );
        //insert config;
    }

    @isTest
    static void testBypassTrue() {
        createConfig(true, 'SELECT Id FROM Lead WHERE Last_activity_date_time__c<=Hours', 'Hours=>0');
        
        Test.startTest();
        Database.executeBatch(new Batch_UpdateLeadSalesRMOwner());
        Test.stopTest();
    }

    @isTest
    static void testBypassFalseWithLeads() {
        
        Id recordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Lead' AND DeveloperName = 'Person_Lead' LIMIT 1].Id;
        User userRec = [SELECT Id, Profile.Name FROM USER WHERE profile.name = 'Property Consultant' and IsActive = true limit 1];
        
        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 5; i++) {
            leads.add(new Lead(RecordTypeId = recordTypeId, LastName = 'Test' + i, Company = 'Company' + i, MobilePhone = '902834659', email='test@mail.com', Status = 'New', Last_activity_date_time__c = system.today().adddays(-30), OwnerId =userRec.Id ));
        }
        insert leads;
        
        system.debug('***leads RecordType.Name : ' +leads[0].RecordType.Name);
        system.debug('***leads Owner.profile.name : ' +leads[0].Owner.profile.name);
        system.debug('***leads Status : ' +leads[0].Status);
        system.debug('***leads Last_activity_date_time : ' +leads[0].Last_activity_date_time__c);
        
        createConfig(false, 'SELECT Id, LastName, Company FROM Lead WHERE CreatedDate <= :Hours', 'Hours=>0');
        
        Test.startTest();
        Database.executeBatch(new Batch_UpdateLeadSalesRMOwner(), 200);
        Test.stopTest();
        
    }
}