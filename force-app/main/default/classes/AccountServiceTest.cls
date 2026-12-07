@isTest
public class AccountServiceTest {
	 @TestSetup
    static void setupTestData(){
        
        RecordType rt =[Select id from RecordType where DeveloperName = 'Business_Account'];
        Account account1 = new Account(
            Name = 'John',
            //LastName = 'Doe',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Mobile_Number__c = '1234567890',
            Email_Address__c = 'john.doe@example.com',
            RecordTypeId = rt.id
        );
        
        Account account2 = new Account(
            Name = 'Jane',
            //LastName = 'Smith',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Mobile_Number__c = '1234567890', // Duplicate mobile number
            Email_Address__c = 'jane.smith@example.com',
             RecordTypeId = rt.id
        );

        Account account3 = new Account(
            Name = 'Alice',
           // LastName = 'Johnson',
            Mobile_Country_Code__c = 'Germany: 49',
            Mobile_Number__c = '9876543210',
            Email_Address__c = 'alice.johnson@example.com',
             RecordTypeId = rt.id
        );

        insert new List<Account>{account1, account2, account3};
    }
    @IsTest
    static void testCheckForDuplicates(){
        Set<String> phoneMobileSet = new Set<String>{ '1234567890', '9876543210' };

        Test.startTest();
        List<AccountService.DuplicateAccountWrapper> duplicateWrapperList = AccountService.checkForDuplicates(phoneMobileSet);
        Test.stopTest();

        System.assertNotEquals(null, duplicateWrapperList, 'Duplicate wrapper list should not be null');
        System.assertEquals(1, duplicateWrapperList.size(), 'There should be one DuplicateAccountWrapper');

        AccountService.DuplicateAccountWrapper duplicateWrapper = duplicateWrapperList[0];
        System.assertEquals('Mobile', duplicateWrapper.attributeType, 'Attribute type should be Mobile');

        Map<String, List<Account>> matchedAccountsMap = duplicateWrapper.matchedAccountsMap;
    }
    @IsTest
    static void testFetchExistingAccounts(){
        Set<String> phoneMobileSet = new Set<String>{ '1234567890', '9876543210' };

        Test.startTest();
        Map<Id, Account> existingAccounts = AccountService.fetchExistingAccounts(phoneMobileSet);
        Test.stopTest();

        for (Account acc : existingAccounts.values()) {
            System.assert(phoneMobileSet.contains(acc.Mobile_Number__c), 'Fetched account should have a mobile number in the specified set');
        }
    }
}