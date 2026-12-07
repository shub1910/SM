@IsTest
private class APCreditMemoTriggerHandlerTest {

    @IsTest
    static void testSyncToOracleOnInsert() {

        AP_Credit_Memo__c apcm = new AP_Credit_Memo__c(
            Sync_AP_Credit_Memo_to_Oracle__c = true
        );

        Test.startTest();
        insert apcm;
        Test.stopTest();

        System.assertNotEquals(null, apcm.Id);
    }

    @IsTest
    static void testSyncToOracleOnUpdate() {

        AP_Credit_Memo__c apcm = new AP_Credit_Memo__c( 
            Sync_AP_Credit_Memo_to_Oracle__c = false
        );
        insert apcm;

        apcm.Sync_AP_Credit_Memo_to_Oracle__c = true;

        Test.startTest();
        update apcm;
        Test.stopTest();

        AP_Credit_Memo__c updatedRec = [
            SELECT Id, Sync_AP_Credit_Memo_to_Oracle__c
            FROM AP_Credit_Memo__c
            WHERE Id = :apcm.Id
        ];

        System.assertEquals(true, updatedRec.Sync_AP_Credit_Memo_to_Oracle__c);
    }

    @IsTest
    static void testSyncToOracleNoUpdateWhenAlreadyTrue() {

        AP_Credit_Memo__c apcm = new AP_Credit_Memo__c(
            Sync_AP_Credit_Memo_to_Oracle__c = true
        );
        insert apcm;

        Test.startTest();
        update apcm;
        Test.stopTest();

        System.assertEquals(true, apcm.Sync_AP_Credit_Memo_to_Oracle__c);
        delete apCM;
    }
}