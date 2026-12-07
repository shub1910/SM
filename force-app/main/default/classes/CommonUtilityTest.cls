@isTest
public class CommonUtilityTest {
    @isTest
    static void testConvertAmountIntoWords() {
        Country_Currency_Mapping__c countryCurrency = new Country_Currency_Mapping__c(
            Country__c = 'Afghanistan',
            Currency__c = 'AED',
            Primary_Unit__c = 'Dollars',
            Secondary_Unit__c = 'Cents'
        );
        insert countryCurrency; 
        
        Decimal testAmount1 = 123.45;
        String result1 = CommonUtility.convertAmountIntoWords(testAmount1, 'USD');

        Decimal testAmount2 = 456;
        String result2 = CommonUtility.convertAmountIntoWords(testAmount2, 'USD');

        Decimal testAmount3 = 0;
        String result3 = CommonUtility.convertAmountIntoWords(testAmount3, 'USD');
    }
    @isTest
    static void testEnglishNumber() {
        Long value = 123456;
        String result = CommonUtility.english_number(value);

        System.assertEquals('one hundred twenty three thousand four hundred fifty six', result, 'English representation should match.');
    }
    @isTest
    static void testGetPicklistLabel() {
         Schema.SObjectType mockType = Schema.Account.SObjectType;
        String mockField = 'Industry';

        // Test getPicklistLabelsAndValues
        Map<String, String> picklistValues = CommonUtility.getPicklistLabelsAndValues(mockType, mockField);
        System.assertNotEquals(0, picklistValues.size(), 'Picklist values should not be empty.');

        // Test getPicklistLabel
        String mockValue = picklistValues.keySet().iterator().next();
        String label = CommonUtility.getPicklistLabel(mockType, mockField, mockValue);
        System.assertNotEquals('', label, 'Picklist label should not be empty.');
    }
    @isTest
    static void testFetchCountryCodeValueStandard() {
        String result = CommonUtility.fetchCountryCodeValueStandard(
            'US',
            'Account',
            'Industry'
        );
    }
}