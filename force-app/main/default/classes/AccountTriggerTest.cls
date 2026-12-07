@IsTest
public class AccountTriggerTest {
    
    @isTest
    static void testAccountTriggerAfterInsert() {
        Account acc = new Account(
            Name = 'Trigger Test Account',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '501497898',
            Alternate_Mobile_Country_Code__c = 'India: 91',
            Alternate_Mobile_Number__c = '9876543210'
        );
        
        Test.startTest();
        insert acc;
        Test.stopTest();
        
        Account insertedAccount = [SELECT Id, Name, Mobile_Number_Masked__c, Alternate_Mobile_Number_Masked__c 
                                  FROM Account WHERE Id = :acc.Id];
        
        System.assertEquals('Trigger Test Account', insertedAccount.Name);
        System.debug('Mobile Masked: ' + insertedAccount.Mobile_Number_Masked__c);
        System.debug('Alternate Masked: ' + insertedAccount.Alternate_Mobile_Number_Masked__c);
    }
    @isTest
    static void testAccountTriggerAfterUpdate() {
        Account acc = new Account(
            Name = 'Trigger Test Account',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Mobile_Number__c = '501497898',
            Alternate_Mobile_Country_Code__c = 'India: 91',
            Alternate_Mobile_Number__c = '9876543210'
        );
        insert acc;
        Test.startTest();
        
        
        Account insertedAccount = [SELECT Id, Name, Mobile_Number_Masked__c, Alternate_Mobile_Number_Masked__c 
                                  FROM Account WHERE Id = :acc.Id];
        
        insertedAccount.Alternate_Mobile_Number__c = '9876543211';
        Update insertedAccount;
        Test.stopTest();
    }
}