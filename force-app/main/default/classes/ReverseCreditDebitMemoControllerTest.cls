@isTest
public class ReverseCreditDebitMemoControllerTest {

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
            String result = ReverseCreditDebitMemoController.reverseMemo(inputIds);
        Test.stopTest();
    }

    @isTest static void testReverseMemo_withSingleDebitMemo() {
        // Create a standalone Debit Memo
        Debit_Memo__c debitMemo = new Debit_Memo__c(
            Debit_Memo_Category__c = 'Proforma',
            cancelled__c = false
        );
        insert debitMemo;

        List<Id> inputIds = new List<Id>{ debitMemo.Id };

        Test.startTest();
            String result = ReverseCreditDebitMemoController.reverseMemo(inputIds);
        Test.stopTest();

        System.assertEquals('Reversal done successfully', result);

        Debit_Memo__c updatedDM = [SELECT cancelled__c, Cancellation_GL_Date__c FROM Debit_Memo__c WHERE Id = :debitMemo.Id];
        System.assertEquals(true, updatedDM.cancelled__c);
        System.assertEquals(System.today(), updatedDM.Cancellation_GL_Date__c);
    }

    @isTest static void testReverseMemo_withCreditMemoOnly() {
        // Create a standalone Credit Memo
        Credit_Memo__c creditMemo = new Credit_Memo__c(cancelled__c = false);
        insert creditMemo;

        List<Id> inputIds = new List<Id>{ creditMemo.Id };

        Test.startTest();
            String result = ReverseCreditDebitMemoController.reverseMemo(inputIds);
        Test.stopTest();

        System.assertEquals('Reversal done successfully', result);

        Credit_Memo__c updatedCM = [SELECT cancelled__c, Cancellation_GL_Date__c FROM Credit_Memo__c WHERE Id = :creditMemo.Id];
        System.assertEquals(true, updatedCM.cancelled__c);
        System.assertEquals(System.today(), updatedCM.Cancellation_GL_Date__c);
    }

    @isTest static void testReverseMemo_invalidIdType() {
        // Pass in an invalid ID to simulate unexpected object
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        List<Id> inputIds = new List<Id>{ acc.Id };

        Test.startTest();
            String result = ReverseCreditDebitMemoController.reverseMemo(inputIds);
        Test.stopTest();

        System.assertEquals('Reversal done successfully', result, 'Should still succeed gracefully with unknown object types');
    }
}