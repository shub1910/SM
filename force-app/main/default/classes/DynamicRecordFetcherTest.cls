@isTest
private class DynamicRecordFetcherTest {
    
    @TestSetup
    static void setupTestData() {
        
        Account testAccount = new Account(
            Name = 'Test Account',
            Phone = '123-456-7890',
            Website = 'www.test.com',
            AnnualRevenue = 1000000,
            Type = 'Customer'
        );
        insert testAccount;
        
        Contact testContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@test.com',
            Phone = '098-765-4321',
            AccountId = testAccount.Id,
            MailingStreet = '123 Test St',
            MailingCity = 'Test City',
            MailingState = 'TS',
            MailingPostalCode = '12345',
            MailingCountry = 'Test Country'
        );
        insert testContact;
    }
    
    @isTest
    static void testGetFieldValues_SimpleFields() {
        Account testAccount = [SELECT Id, Name, Phone, Website FROM Account LIMIT 1];
        
        Set<String> fieldNames = new Set<String>{'Name', 'Phone', 'Website'};
        
        Test.startTest();
        List<DynamicRecordFetcher.FieldData> results = 
            DynamicRecordFetcher.getFieldValues(testAccount.Id, fieldNames);
        Test.stopTest();
        
        System.assertEquals(3, results.size(), 'Should return 3 field values');
        
        for (DynamicRecordFetcher.FieldData fieldData : results) {
            if (fieldData.fieldName == 'Name') {
                System.assertEquals('Test Account', fieldData.fieldValue);
            } else if (fieldData.fieldName == 'Phone') {
                System.assertEquals('123-456-7890', fieldData.fieldValue);
            } else if (fieldData.fieldName == 'Website') {
                System.assertEquals('www.test.com', fieldData.fieldValue);
            }
        }
    }
    
    @isTest
    static void testGetFieldValues_WithRelationshipFields() {
        
        Contact testContact = [SELECT Id, FirstName, LastName, AccountId FROM Contact WHERE LastName = 'Doe' LIMIT 1];
        
        Set<String> fieldNames = new Set<String>{
            'FirstName', 
            'LastName', 
            'Account.Name', 
            'Account.Phone'
        };
        
        Test.startTest();
        List<DynamicRecordFetcher.FieldData> results = 
            DynamicRecordFetcher.getFieldValues(testContact.Id, fieldNames);
        Test.stopTest();
        
        System.assertEquals(4, results.size(), 'Should return 4 field values');
        
        Map<String, String> fieldMap = new Map<String, String>();
        for (DynamicRecordFetcher.FieldData fd : results) {
            fieldMap.put(fd.fieldName, fd.fieldValue);
        }
        
        System.assertEquals('John', fieldMap.get('FirstName'));
        System.assertEquals('Doe', fieldMap.get('LastName'));
        System.assertEquals('Test Account', fieldMap.get('Account.Name'));
        System.assertEquals('123-456-7890', fieldMap.get('Account.Phone'));
    }
    
    @isTest
    static void testGetFieldValues_WithNullRelationship() {
        
        Contact orphanContact = new Contact(
            FirstName = 'Orphan',
            LastName = 'Contact',
            Email = 'orphan@test.com'
        );
        insert orphanContact;
        
        Set<String> fieldNames = new Set<String>{
            'FirstName',
            'LastName',
            'Account.Name',
            'Account.Phone'
        };
        
        Test.startTest();
        List<DynamicRecordFetcher.FieldData> results = 
            DynamicRecordFetcher.getFieldValues(orphanContact.Id, fieldNames);
        Test.stopTest();
        
        System.assertEquals(4, results.size(), 'Should return 4 field values');
        
        Map<String, String> fieldMap = new Map<String, String>();
        for (DynamicRecordFetcher.FieldData fd : results) {
            fieldMap.put(fd.fieldName, fd.fieldValue);
        }
        
        System.assertEquals('Orphan', fieldMap.get('FirstName'));
        System.assertEquals('Contact', fieldMap.get('LastName'));
        System.assertEquals('', fieldMap.get('Account.Name'), 'Should be empty for null relationship');
        System.assertEquals('', fieldMap.get('Account.Phone'), 'Should be empty for null relationship');
    }
    
    @isTest
    static void testGetFieldValues_WithNullRecordId() {
        Set<String> fieldNames = new Set<String>{'Name'};
        
        Test.startTest();
        try {
            List<DynamicRecordFetcher.FieldData> results = DynamicRecordFetcher.getFieldValues(null, fieldNames);
            System.assert(false, 'Should have thrown exception');
        } catch (IllegalArgumentException e) {
            System.assertEquals('Record ID is required', e.getMessage());
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetFieldValues_WithNonExistentRecord() {
        
        Id fakeId = '001' + '0'.repeat(15);
        
        Set<String> fieldNames = new Set<String>{'Name'};
        
        Test.startTest();
        try {
            List<DynamicRecordFetcher.FieldData> results = DynamicRecordFetcher.getFieldValues(fakeId, fieldNames);
            System.assert(false, 'Should have thrown exception');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('Error fetching record'), 'Exception message should indicate record not found');
        }
        Test.stopTest();
    }
}