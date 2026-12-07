@IsTest
public class LeadQueryUtilDirectSalesTest {

    @TestSetup
    static void setupData() {
        // Create Record Types
        RecordType personLeadRT = [SELECT Id FROM RecordType WHERE DeveloperName = 'Person_Lead' AND SObjectType = 'Lead' LIMIT 1];
        RecordType businessLeadRT = [SELECT Id FROM RecordType WHERE DeveloperName = 'Business_Lead' AND SObjectType = 'Lead' LIMIT 1];
        RecordType defaultRT = [SELECT Id FROM RecordType WHERE DeveloperName NOT IN ('Person_Lead','Business_Lead') AND SObjectType = 'Lead' LIMIT 1];

        // Lead that should match query
        Lead lead1 = new Lead(
            FirstName = 'John',
            LastName = 'Doe',
            Company = 'Test Company',
            MobilePhone = '1234567890',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Email = 'john.doe@test.com',
            Status = 'New',
            RecordTypeId = defaultRT.Id,
            Duplicate_Lead__c = false
        );

        // Lead that should be excluded due to Record Type
        Lead lead2 = new Lead(
            FirstName = 'Jane',
            LastName = 'Smith',
            Company = 'Test Company',
            MobilePhone = '9876543210',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Email = 'jane.smith@test.com',
            Status = 'New',
            RecordTypeId = personLeadRT.Id,
            Duplicate_Lead__c = false
        );

        // Lead that should be excluded due to Duplicate_Lead__c = true
        Lead lead3 = new Lead(
            FirstName = 'Bob',
            LastName = 'Brown',
            Company = 'Test Company',
            MobilePhone = '5555555555',
            Mobile_Country_Code__c = 'Afghanistan: 93',

            Email = 'bob.brown@test.com',
            Status = 'New',
            RecordTypeId = defaultRT.Id,
            Duplicate_Lead__c = true
        );

        insert new List<Lead>{lead1, lead2, lead3};
    }

  

    @IsTest
    static void testGetExistingLeadsEmptySets() {
        // Test with empty phone and email sets
        Set<String> phoneList = new Set<String>();
        Set<String> countryCodeList = new Set<String>{'91'};
        Set<String> emailList = new Set<String>();

        Test.startTest();
        List<Lead> result = LeadQueryUtilDirectSales.getExistingLeads(phoneList, countryCodeList, emailList);
        Test.stopTest();

       
    }
}