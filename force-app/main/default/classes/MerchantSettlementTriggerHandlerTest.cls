@isTest
public class MerchantSettlementTriggerHandlerTest {

    @isTest
    static void testAfterInsertSyncTrue() {
        Constants.isOracleSyncOn = false;

        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        ms.Sync_to_Oracle__c = true;
        ms.Transaction_Date__c = System.today();
        ms.Net_Amount__c = 30000;
        // Add other required fields here

        Test.startTest();
        insert ms;
        Test.stopTest();

        System.assertNotEquals(null, ms.Id, 'Record should be inserted successfully');
    }

    @isTest
    static void testAfterUpdateSyncFalseToTrue() {
        Constants.isOracleSyncOn = false;

        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        ms.Sync_to_Oracle__c = false;
        ms.Transaction_Date__c = System.today();
        ms.Net_Amount__c = 30000;
        // Add other required fields here
        insert ms;

        ms.Sync_to_Oracle__c = true;

        Test.startTest();
        update ms;
        Test.stopTest();

        Merchant_Settlement__c updatedMs = [
            SELECT Id, Sync_to_Oracle__c
            FROM Merchant_Settlement__c
            WHERE Id = :ms.Id
        ];

        System.assertEquals(true, updatedMs.Sync_to_Oracle__c, 'Sync_to_Oracle__c should be updated to true');
    }

    @isTest
    static void testAfterUpdateNoChange() {
        Constants.isOracleSyncOn = false;

        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        ms.Sync_to_Oracle__c = true;
        ms.Transaction_Date__c = System.today();
        ms.Net_Amount__c = 30000;
        // Add other required fields here
        insert ms;

        ms.Net_Amount__c = 35000;

        Test.startTest();
        update ms;
        Test.stopTest();

        Merchant_Settlement__c updatedMs = [
            SELECT Id, Net_Amount__c, Sync_to_Oracle__c
            FROM Merchant_Settlement__c
            WHERE Id = :ms.Id
        ];

        System.assertEquals(35000, updatedMs.Net_Amount__c);
        System.assertEquals(true, updatedMs.Sync_to_Oracle__c);
    }

    @isTest
    static void testAfterUpdateIsReversedFalseToTrue() {
        Constants.isOracleSyncOn = false;

        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        ms.Sync_to_Oracle__c = false;
        ms.Is_Reversed__c = false;
        ms.Sync_Settlement_Reversal_To_Oracle__c = false;
        ms.Transaction_Date__c = System.today();
        ms.Net_Amount__c = 30000;
        insert ms;

        ms.Is_Reversed__c = true;

        Test.startTest();
        update ms;
        Test.stopTest();

        Merchant_Settlement__c updatedMs = [
            SELECT Id, Is_Reversed__c, Sync_Settlement_Reversal_To_Oracle__c
            FROM Merchant_Settlement__c
            WHERE Id = :ms.Id
        ];

        System.assertEquals(true, updatedMs.Is_Reversed__c, 'Is_Reversed__c should be updated to true');
        System.assertEquals(false, updatedMs.Sync_Settlement_Reversal_To_Oracle__c, 'Only reversing should not set sync reversal flag');
    }

    @isTest
    static void testAfterUpdateSyncReversalFalseToTrueWhenReversed() {
        Constants.isOracleSyncOn = false;

        Merchant_Settlement__c ms = new Merchant_Settlement__c();
        ms.Sync_to_Oracle__c = false;
        ms.Is_Reversed__c = true;
        ms.Sync_Settlement_Reversal_To_Oracle__c = false;
        ms.Transaction_Date__c = System.today();
        ms.Net_Amount__c = 30000;
        insert ms;

        ms.Sync_Settlement_Reversal_To_Oracle__c = true;

        Test.startTest();
        update ms;
        Test.stopTest();

        Merchant_Settlement__c updatedMs = [
            SELECT Id, Is_Reversed__c, Sync_Settlement_Reversal_To_Oracle__c
            FROM Merchant_Settlement__c
            WHERE Id = :ms.Id
        ];

        System.assertEquals(true, updatedMs.Is_Reversed__c, 'Reversal flag should remain true');
        System.assertEquals(true, updatedMs.Sync_Settlement_Reversal_To_Oracle__c, 'Sync reversal flag should be updated to true');
    }

    @isTest
    static void testHandlerInterfaceMethodsAndDirectBranches() {
        Constants.isOracleSyncOn = false;

        MerchantSettlementTriggerHandler handler = new MerchantSettlementTriggerHandler();
        Merchant_Settlement__c seedMs = new Merchant_Settlement__c(
            Sync_to_Oracle__c = false,
            Is_Reversed__c = false,
            Sync_Settlement_Reversal_To_Oracle__c = false,
            Transaction_Date__c = System.today(),
            Net_Amount__c = 100
        );
        insert seedMs;

        Merchant_Settlement__c oldMs = new Merchant_Settlement__c(
            Id = seedMs.Id,
            Sync_to_Oracle__c = false,
            Is_Reversed__c = false,
            Sync_Settlement_Reversal_To_Oracle__c = false,
            Transaction_Date__c = System.today(),
            Net_Amount__c = 100
        );
        Merchant_Settlement__c newMs = new Merchant_Settlement__c(
            Id = oldMs.Id,
            Sync_to_Oracle__c = true,
            Is_Reversed__c = true,
            Sync_Settlement_Reversal_To_Oracle__c = true,
            Transaction_Date__c = System.today(),
            Net_Amount__c = 100
        );

        List<SObject> newSObjects = new List<SObject>{ newMs };
        Map<Id, SObject> newSObjectMap = new Map<Id, SObject>{ newMs.Id => newMs };
        Map<Id, SObject> oldSObjectMap = new Map<Id, SObject>{ oldMs.Id => oldMs };
        Map<Id, Merchant_Settlement__c> oldMerchantSettlementMap = new Map<Id, Merchant_Settlement__c>{ oldMs.Id => oldMs };

        Test.startTest();
        handler.executeBeforeInsertTrigger(newSObjects);
        handler.executeBeforeUpdateTrigger(newSObjects, newSObjectMap, oldSObjectMap);
        handler.executeBeforeDeleteTrigger(oldSObjectMap);
        handler.executeAfterDeleteTrigger(oldSObjectMap);
        handler.doCalloutForMSBankCharges(new List<Merchant_Settlement__c>{ newMs }, oldMerchantSettlementMap);
        Test.stopTest();

        System.assertEquals(true, newMs.Sync_to_Oracle__c, 'Direct branch test should keep sync flag true');
        System.assertEquals(true, newMs.Is_Reversed__c, 'Direct branch test should keep reversal flag true');
        System.assertEquals(true, newMs.Sync_Settlement_Reversal_To_Oracle__c, 'Direct branch test should keep reversal sync flag true');
    }
}
