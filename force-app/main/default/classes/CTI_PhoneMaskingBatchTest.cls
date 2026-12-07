@isTest
public class CTI_PhoneMaskingBatchTest {
    
    @testSetup
    static void setupTestData() {
        
        Lead lead1 = new Lead(
            LastName = 'Test Lead 1',
            Company = 'Test Company',
            Email = 'test@gmail.com',
            MobilePhone = '1234567890',
            Mobile_Country_Code__c = 'India: 91',
            Primary_Mobile_Number_Masked__c = null
        );
        Insert lead1;
        
        Account acc1 = new Account(
            Name = 'Test Account 1',
            Mobile_Number__c = '9999999999',
            Mobile_Country_Code__c = 'India: 91',
            Masked_Mobile_Phone__c = null
        );
        Insert acc1;
    }
    
    @isTest
    static void testBatchForLead() {
        List<Lead> leadsBefore = [SELECT Id, MobilePhone, Primary_Mobile_Number_Masked__c,
                                  Alternate_Mobile_Number__c, Alternate_Mobile_1_Masked__c
                                  FROM Lead];
        
        System.debug('Leads before batch: ' + leadsBefore.size());
        
        Test.startTest();
        CTI_PhoneMaskingBatch batch = new CTI_PhoneMaskingBatch('Lead', 10);
        Database.executeBatch(batch, 200);
        Test.stopTest();
    }
    
    @isTest
    static void testBatchForAccount() {
        List<Account> accountsBefore = [SELECT Id, Mobile_Number__c, Masked_Mobile_Phone__c 
                                        FROM Account];
        
        Test.startTest();
        CTI_PhoneMaskingBatch batch = new CTI_PhoneMaskingBatch('Account', 10);
        Database.executeBatch(batch, 200);
        Test.stopTest();
    }
}