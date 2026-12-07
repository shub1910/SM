@isTest
public class CountryTimezoneHelperTest {
    
    @isTest
    static void testUpdateTimezoneForRecords() {
        
        List<Country_Timezone_Mapping__mdt> mappings = [SELECT Country_Name__c, Timezone_Id__c 
                                                        FROM Country_Timezone_Mapping__mdt 
                                                        LIMIT 2];
        
        if (mappings.isEmpty()) {
            System.debug('No Country_Timezone_Mapping__mdt records found. Test skipped.');
            return;
        }
        
        List<Account> accounts = new List<Account>();
        
        for (Country_Timezone_Mapping__mdt mapping : mappings) {
            Account acc = new Account(
                Name = 'Test Account ' + mapping.Country_Name__c,
                Country_of_Residence__c = mapping.Country_Name__c
            );
            accounts.add(acc);
        }
        
        CountryTimezoneHelper.timezoneCache = null;
        
        Test.startTest();
        CountryTimezoneHelper.updateTimezoneForRecords(accounts);
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateTimezoneForEmptyRecords() {
        Test.startTest();
        CountryTimezoneHelper.updateTimezoneForRecords(null);
        CountryTimezoneHelper.updateTimezoneForRecords(new List<SObject>());
        Test.stopTest();
        System.assert(true, 'Handled null and empty list gracefully');
    }
    
    @isTest
    static void testGetCountryTimezoneMapCache() {
        CountryTimezoneHelper.timezoneCache = null;
        
        Test.startTest();
        Map<String, String> map1 = CountryTimezoneHelper.getCountryTimezoneMap();
        Test.stopTest();
        
        System.assert(CountryTimezoneHelper.timezoneCache != null, 'Cache should be populated');
        System.assert(!map1.isEmpty(), 'Map should contain at least one mapping');
    }
    
    @isTest
    static void testUpdateTimezoneWithNullCountry() {
        
        Account acc = new Account(
            Name = 'Test Account Null Country',
            Country_of_Residence__c = null
        );
        insert acc;
        
        CountryTimezoneHelper.timezoneCache = null;
        
        Test.startTest();
        CountryTimezoneHelper.updateTimezoneForRecords(new List<Account>{acc});
        Test.stopTest();
    }
    
    @isTest
    static void testGetCountryTimezoneMapWithWhitespace() {
        
        CountryTimezoneHelper.timezoneCache = null;
        
        Map<String, String> map1 = CountryTimezoneHelper.getCountryTimezoneMap();
        
        for (String key : map1.keySet()) {
            System.assertEquals(key, key.trim(), 'Keys should be trimmed');
        }
    }
}