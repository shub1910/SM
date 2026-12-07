@isTest
public class AddReceiptOnPopControllerTest {
    
    @testSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Case caseRecord = new Case(
            Subject = 'Test Case',
            AccountId = acc.Id
        );
        insert caseRecord;

        List<Receipt__c> receipts = new List<Receipt__c>();
        
        receipts.add(new Receipt__c(
            Bank_Trxn__c = 'BTX-001',
            Receipt_Date__c = Date.today(),
            Unidentified__c = true,
            Transaction_Number__c = 'TRANS-001',
            Receipt_Amount_Number__c = 500.00,
            Charges_Born_By_Customer__c = 'No',
            Oracle_Receipt_Status__c = 'REMITTED' 
        ));
        
        receipts.add(new Receipt__c(
            Bank_Trxn__c = 'BTX-002',
            Receipt_Date__c = Date.today(),
            Unidentified__c = true,
            Transaction_Number__c = 'TRANS-002',
            Receipt_Amount_Number__c = 1000.00,
            Oracle_Receipt_Status__c = 'REMITTED'
        ));
        
        insert receipts;
    }

    @isTest
    static void testGetReceiptsSearchBranches() {
        Case c = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        AddReceiptOnPopController.getUnidentifiedReceipts('', '', '', c.Id);
        AddReceiptOnPopController.getUnidentifiedReceipts('TRANS', '', '', c.Id);
        
        AddReceiptOnPopController.getUnidentifiedReceipts('TRANS', '001', '', null);
        
        AddReceiptOnPopController.getUnidentifiedReceipts('', '001', '', null);
        
        AddReceiptOnPopController.getReceiptsForEOI('', '', '', null);
        AddReceiptOnPopController.getReceiptsForEOI('TRANS', '', '', null);
        AddReceiptOnPopController.getReceiptsForEOI('TRANS', '002', '', null);
        AddReceiptOnPopController.getReceiptsForEOI('', '002', '', null);
        Test.stopTest();
    }

    @isTest
    static void testCaseDetailsAndPolicyDateFallbacks() {
        Case c = [SELECT Id, Existing_Customer_Unit__c FROM Case LIMIT 1];

        Test.startTest();
        Case result = AddReceiptOnPopController.getCaseDetails(c.Id);
        Boolean withinPolicyDate = AddReceiptOnPopController.isWithinCCAutoPolicyDate(c.Id);
        Boolean missingCaseResult = AddReceiptOnPopController.isWithinCCAutoPolicyDate(null);
        Test.stopTest();

        System.assertEquals(c.Id, result.Id);
        System.assertEquals(null, result.Existing_Customer_Unit__c);
        System.assertEquals(false, withinPolicyDate);
        System.assertEquals(false, missingCaseResult);
    }

    @isTest
    static void testStoreReceiptOnCase_UpdateCharges() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c WHERE Transaction_Number__c = 'TRANS-001' LIMIT 1];

        Test.startTest();
        AddReceiptOnPopController.storeReceiptOnCase(testCase.Id, testReceipt.Id, 'Yes');
        Test.stopTest();

        Case updatedCase = [SELECT Receipt__c FROM Case WHERE Id = :testCase.Id];
        Receipt__c updatedRec = [SELECT Charges_Born_By_Customer__c FROM Receipt__c WHERE Id = :testReceipt.Id];
        
        System.assertEquals(testReceipt.Id, updatedCase.Receipt__c);
        System.assertEquals('Yes', updatedRec.Charges_Born_By_Customer__c);
    }

    @isTest
    static void testStoreReceiptOnCase_DoesNotOverwriteExistingCharges() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Receipt__c testReceipt = [SELECT Id, Charges_Born_By_Customer__c FROM Receipt__c WHERE Transaction_Number__c = 'TRANS-001' LIMIT 1];
        testReceipt.Charges_Born_By_Customer__c = 'Yes';
        update testReceipt;

        Test.startTest();
        AddReceiptOnPopController.storeReceiptOnCase(testCase.Id, testReceipt.Id, 'No');
        Test.stopTest();

        Receipt__c updatedRec = [SELECT Charges_Born_By_Customer__c FROM Receipt__c WHERE Id = :testReceipt.Id];
        System.assertEquals('Yes', updatedRec.Charges_Born_By_Customer__c);
    }

    @isTest
    static void testStoreReceiptOnCase_CreditCardServiceCharge() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Receipt__c creditCardReceipt = new Receipt__c(
            Bank_Trxn__c = 'BTX-CC',
            Receipt_Date__c = Date.today(),
            Unidentified__c = true,
            Transaction_Number__c = 'TRANS-CC',
            Receipt_Amount_Number__c = 1500.00,
            Charges_Born_By_Customer__c = 'No',
            Mode_of_Payment__c = 'Credit Card',
            Oracle_Receipt_Status__c = 'REMITTED'
        );
        insert creditCardReceipt;

        Test.startTest();
        AddReceiptOnPopController.storeReceiptOnCase(testCase.Id, creditCardReceipt.Id, 'Yes');
        Test.stopTest();

        Receipt__c updatedRec = [
            SELECT Charges_Born_By_Customer__c, Service_Charge_Percent__c
            FROM Receipt__c
            WHERE Id = :creditCardReceipt.Id
        ];
        System.assertEquals('Yes', updatedRec.Charges_Born_By_Customer__c);
        System.assertNotEquals(null, updatedRec.Service_Charge_Percent__c);
    }

    @isTest
    static void testStoreReceiptOnEOI() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c WHERE Transaction_Number__c = 'TRANS-002' LIMIT 1];

        Test.startTest();
        AddReceiptOnPopController.storeReceiptOnEOI(testCase.Id, testReceipt.Id);
        Test.stopTest();
        
        Receipt__c updatedRec = [SELECT EOI__c FROM Receipt__c WHERE Id = :testReceipt.Id];
        System.assertEquals(null, updatedRec.EOI__c);
    }

    @isTest
    static void testAuraExceptions() {
        Test.startTest();
        try {
            AddReceiptOnPopController.storeReceiptOnCase(null, null, 'No');
        } catch (AuraHandledException e) {
            System.debug('Expected exception caught for Case');
        }
        
        try {
            AddReceiptOnPopController.storeReceiptOnEOI(null, null);
        } catch (AuraHandledException e) {
            System.debug('Expected exception caught for EOI');
        }
        Test.stopTest();
    }
}
