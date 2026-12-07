@isTest
public class ReverseFundTransferControllerTest {

    @isTest static void testReverseMemo_withFundTransferCase() {
        
        RecordType fundTransferRT = [SELECT Id 
                                        FROM RecordType 
                                        WHERE SObjectType = 'Case' 
                                        AND DeveloperName = 'Fund_Transfer' 
                                        LIMIT 1
                                    ];       
        // Create a Fund Transfer Case
        Case fundTransferCase = new Case(
            RecordTypeId = fundTransferRT .Id,
            Status = 'Closed',
            Subject = 'Test Fund Transfer Case'
        );
        insert fundTransferCase;

        // Create related Debit Memo
        Debit_Memo__c debitMemo = new Debit_Memo__c(
            Debit_Memo_Category__c = 'Proforma',
            cancelled__c = false,
            Case__c = fundTransferCase.Id
        );
        insert debitMemo;

        // Create related Credit Memo
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            cancelled__c = false,
            Case__c = fundTransferCase.Id
        );
        insert creditMemo;

        // Re-query case to populate child relationships
        fundTransferCase = [SELECT Id FROM Case WHERE Id = :fundTransferCase.Id];

        // Prepare input record IDs
        List<Id> inputIds = new List<Id>{ fundTransferCase.Id };

        Test.startTest();
            // Invoke the method under test
            String result = ReverseFundTransferController.reverseFundTransfer(fundTransferCase.Id,'Test');
        Test.stopTest();

        // Assert success message
        System.assertEquals('Reversal done successfully', result);

        // Assert changes
        Credit_Memo__c updatedCM = [SELECT cancelled__c, Sync_Cancellation_To_Oracle__c, Cancellation_GL_Date__c FROM Credit_Memo__c WHERE Id = :creditMemo.Id];
        System.assertEquals(true, updatedCM.cancelled__c);
        System.assertEquals(true, updatedCM.Sync_Cancellation_To_Oracle__c);
        System.assertEquals(System.today(), updatedCM.Cancellation_GL_Date__c);

        Debit_Memo__c updatedDM = [SELECT cancelled__c, Sync_Cancellation_To_Oracle__c, Cancellation_GL_Date__c FROM Debit_Memo__c WHERE Id = :debitMemo.Id];
        System.assertEquals(true, updatedDM.cancelled__c);
        System.assertEquals(System.today(), updatedDM.Cancellation_GL_Date__c);

        Case updatedCase = [SELECT Status, Is_FT_Cancelled__c FROM Case WHERE Id = :fundTransferCase.Id];
        System.assertEquals('Reversed', updatedCase.Status);
        System.assertEquals(true, updatedCase.Is_FT_Cancelled__c);
    }
}