@IsTest
private class SoleProprietorTriggerHandlerTest {

    @IsTest
    static void testInsertNonOverlappingRecords() {

        Id paRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
    
    	Account acc = new Account(RecordTypeId = paRtId, FirstName = 'Test', LastName = 'Account');
    	insert acc;

        Sole_Proprietor__c sp1 = new Sole_Proprietor__c(
            Name = 'SP1',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 1, 1),
            Effective_To_Date__c = Date.newInstance(2025, 1, 31)
        );
        insert sp1;

        Sole_Proprietor__c sp2 = new Sole_Proprietor__c(
            Name = 'SP2',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 2, 1),
            Effective_To_Date__c = Date.newInstance(2025, 2, 28)
        );

        Test.startTest();
        insert sp2;
        Test.stopTest();

        System.assertNotEquals(null, sp2.Id);
    }

    @IsTest
    static void testInsertOverlappingRecords() {

        Id paRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
    
    	Account acc = new Account(RecordTypeId = paRtId, FirstName = 'Test', LastName = 'Account');
    	insert acc;

        Sole_Proprietor__c sp1 = new Sole_Proprietor__c(
            Name = 'SP1',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 1, 1),
            Effective_To_Date__c = Date.newInstance(2025, 1, 31)
        );
        insert sp1;

        Sole_Proprietor__c sp2 = new Sole_Proprietor__c(
            Name = 'SP2',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 1, 15),
            Effective_To_Date__c = Date.newInstance(2025, 2, 15)
        );

        Test.startTest();
        Database.SaveResult sr = Database.insert(sp2, false);
        Test.stopTest();

        System.assertEquals(false, sr.isSuccess());
        System.assert(
            sr.getErrors()[0].getMessage().contains(
                'An active Sole Proprietor record already exists for this date range'
            )
        );
    }

    @IsTest
    static void testUpdateToOverlappingDates() {

        Id paRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
    
    	Account acc = new Account(RecordTypeId = paRtId, FirstName = 'Test', LastName = 'Account');
    	insert acc;

        Sole_Proprietor__c sp1 = new Sole_Proprietor__c(
            Name = 'SP1',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 1, 1),
            Effective_To_Date__c = Date.newInstance(2025, 1, 31)
        );

        Sole_Proprietor__c sp2 = new Sole_Proprietor__c(
            Name = 'SP2',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 2, 1),
            Effective_To_Date__c = Date.newInstance(2025, 2, 28)
        );

        insert new List<Sole_Proprietor__c>{sp1, sp2};

        sp2.Effective_From_Date__c = Date.newInstance(2025, 1, 15);

        Test.startTest();
        Database.SaveResult sr = Database.update(sp2, false);
        Test.stopTest();

        System.assertEquals(false, sr.isSuccess());
        System.assert(
            sr.getErrors()[0].getMessage().contains(
                'An active Sole Proprietor record already exists for this date range'
            )
        );
    }

    @IsTest
    static void testInactiveRecordIgnored() {

        Id paRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
    
    	Account acc = new Account(RecordTypeId = paRtId, FirstName = 'Test', LastName = 'Account');
    	insert acc;

        Sole_Proprietor__c sp1 = new Sole_Proprietor__c(
            Name = 'SP1',
            Account__c = acc.Id,
            Is_Active__c = true,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 1, 1),
            Effective_To_Date__c = Date.newInstance(2025, 1, 31)
        );
        insert sp1;

        Sole_Proprietor__c sp2 = new Sole_Proprietor__c(
            Name = 'SP2',
            Account__c = acc.Id,
            Is_Active__c = false,
            TRN_Number__c = '123456789012345',
            Effective_From_Date__c = Date.newInstance(2025, 1, 15),
            Effective_To_Date__c = Date.newInstance(2025, 2, 15)
        );

        Test.startTest();
        insert sp2;
        Test.stopTest();

        System.assertNotEquals(null, sp2.Id);
    }
}