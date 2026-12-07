@isTest
public class CustomDataServiceHelper_Test {
    
    @testSetup
    static void setupTestData() {
        Agency__c agencyRecord = new Agency__c(Name = 'Test Agency');
        insert agencyRecord;
        
        Agency_Employee__c empOwner = new Agency_Employee__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Signatory_Email__c = 'owner@test.com',
            Role__c = 'Owner',
            Agent__c = agencyRecord.Id
        );
        insert empOwner;
        
        Agency_Employee__c empAgent = new Agency_Employee__c(
            First_Name__c = 'Jane',
            Last_Name__c = 'Smith',
            Signatory_Email__c = 'agent@test.com',
            Role__c = 'Agent',
            Agent__c = agencyRecord.Id
        );
        insert empAgent;
        
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        RecordType rt = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Lead' LIMIT 1];
        
        Lead lead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Co',
            Email = 'lead@test.com',
            MobilePhone = '9999999999',
            LeadSource = 'Web',
            Interested_Project__c = proj.Id,
            RecordTypeId = rt.Id,
            Created_By_Email_BA__c = 'owner@test.com',
            Country = 'UAE',
            Status = 'Open - Not Contacted'
        );
        insert lead;
    }
    
    @isTest
    static void test_getLeadRecords() {
        Lead testLead = [SELECT Id,FirstName,MiddleName,LastName,Email,Company,MobilePhone,
                         Phone,LeadSource,Interested_Project__c,Interested_Project__r.Name,Created_By_Email_BA__c,
                         Country,Country_of_Residence__c,Mobile_Country_Code__c,Budget__c,Comments__c,
                         Preferred_Language__c,Interested_Property_Type__c,Email_Address_Masked__c,
                         Lead_Sub_Status__c,Mobile_Number_Masked__c,RecordType.Name,
                         Campaign_Name__c,Agency__c,Agency__r.Name,UAE_Resident__c,GenderIdentity,
                         Company_Registration_Place__c,Company_Registration_Date__c,Trade_License_Number__c,
                         Trade_License_Expiry_Date__c,Arabic_Company_Name__c,Authorized_Person_Name__c,
                         Authorized_Person_Designation__c,Country_of_Registration__c,Status,CreatedDate,Lead_Id__c FROM Lead LIMIT 1];
        List<Lead> leads = new List<Lead>{ testLead };
            
            Test.startTest();
        List<LeadAPI.leadInfoWrapper> result = CustomDataServiceHelper.getLeadRecords(leads);
        Test.stopTest();
        
        System.assertNotEquals(0, result.size(), 'Expected wrapper data');
        System.assertNotEquals(null, result[0].lead_Id, 'Lead info should populate');
    }
    
    @isTest
    static void test_getAgentRolesAndEmails_owner() {
        Test.startTest();
        List<CustomDataServiceHelper.RoleEmailInfo> infoList = 
            CustomDataServiceHelper.getAgentRolesAndEmails('owner@test.com', 'Owner');
        Test.stopTest();
        
        System.assert(!infoList.isEmpty(), 'Should return at least one record for Owner');
    }
    
    @isTest
    static void test_getAgentRolesAndEmails_admin_noMatch() {
        Test.startTest();
        List<CustomDataServiceHelper.RoleEmailInfo> result =
            CustomDataServiceHelper.getAgentRolesAndEmails('unknown@test.com', 'Owner');
        Test.stopTest();
        
        System.assertEquals(true, result.isEmpty(), 'Expected empty list for unmatched email');
    }
    
    @isTest
    static void test_getAgentRolesAndEmails_brokerAdmin() {
        Agency_Employee__c emp = [SELECT Signatory_Email__c FROM Agency_Employee__c LIMIT 1];
        emp.Role__c = 'Broker Admin';
        update emp;
        
        Test.startTest();
        List<CustomDataServiceHelper.RoleEmailInfo> listResult = 
            CustomDataServiceHelper.getAgentRolesAndEmails(emp.Signatory_Email__c, 'Broker Admin');
        Test.stopTest();
        
        System.assertNotEquals(null, listResult, 'Expected valid list');
    }
    @isTest
    static void test_getAgentRolesAndEmails_otherRole() {
        Test.startTest();
        List<CustomDataServiceHelper.RoleEmailInfo> result =
            CustomDataServiceHelper.getAgentRolesAndEmails('owner@test.com', 'Agent'); 
        Test.stopTest();
        
        System.assertEquals(true, result.isEmpty(), 'Expected empty result for unsupported role');
    }
    
}