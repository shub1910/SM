@isTest

public class eoiRefundControllerTest {
  @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create test EOI record
        EOI__c testEOI = new EOI__c(
            Account__c = testAccount.Id,
            Status__c = 'Allocated',
            Deposit_Amount__c = 1000
        );
        insert testEOI;
        
        // Create test Receipt records
        Receipt__c testReceipt = new Receipt__c(
            EOI__c = testEOI.Id,
            Receipt_Amount_Number__c = 1000,
            Applied_Amount_Number__c = 800
         );
        insert testReceipt;
        
        // Create test Case
        Case testCase = new Case(
            Subject = 'Test Case'
        );
        insert testCase;
        
        // Create test Document
        Document__c testDoc = new Document__c();
        insert testDoc;
    }
    
    @isTest
    static void testGetEOIDetails() {
        // Get test account
        Account testAcc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        
        Test.startTest();
        eoiRefundController.eoiWrapper result = eoiRefundController.getEOIDetails(testAcc.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals(0, result.eoiList.size(), 'EOI list should not be empty');
        System.assertNotEquals(0, result.docList.size(), 'Document list should not be empty');
        
        // Verify EOI details
        EOI__c resultEOI = result.eoiList[0];
        System.assertEquals('Allocated', resultEOI.Status__c, 'Status should match');
        System.assertEquals(1000, resultEOI.Deposit_Amount__c, 'Deposit amount should match');
    }
    
    @isTest
    static void testGetReceiptDetails() {
        // Get test EOI
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        Test.startTest();
        eoiRefundController.receiptWrapper result = eoiRefundController.getReceiptDetails(testEOI.Id);
        Test.stopTest();
        
        // Verify results
        System.assert(result.isSuccess, 'Receipt retrieval should be successful');
        System.assertNotEquals(0, result.receiptDetails.size(), 'Receipt list should not be empty');
        
        // Verify Receipt details
        Receipt__c resultReceipt = result.receiptDetails[0];
        System.assertEquals(1000, resultReceipt.Receipt_Amount_Number__c, 'Receipt amount should match');
        System.assertEquals(800, resultReceipt.Applied_Amount_Number__c, 'Applied amount should match');
    //    System.assertEquals(200, resultReceipt.Unapplied_Amount__c, 'Unapplied amount should match');
    }
    
    @isTest
    static void testUpdateDocumentsWithCase_Success() {
        // Get test Case and Document
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Document__c testDoc = [SELECT Id FROM Document__c LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = eoiRefundController.updateDocumentsWithCase(
            new List<String>{testDoc.Id}, 
            testCase.Id
        );
        Test.stopTest();
        
        // Verify results
        System.assertEquals('success', result.get('status'), 'Update should be successful');
        System.assertEquals('Documents successfully attached to Case.', result.get('payload'), 'Success message should match');
        
        // Verify Document update
        Document__c updatedDoc = [SELECT Id, Case__c FROM Document__c WHERE Id = :testDoc.Id];
        System.assertEquals(testCase.Id, updatedDoc.Case__c, 'Document should be linked to Case');
    }
    
    @isTest
    static void testUpdateDocumentsWithCase_Error_EmptyDocs() {
        // Get test Case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = eoiRefundController.updateDocumentsWithCase(
            new List<String>(), 
            testCase.Id
        );
        Test.stopTest();
        
        // Verify error results
        System.assertEquals('error', result.get('status'), 'Should return error status');
        System.assertEquals('No Documents found.', result.get('payload'), 'Error message should match');
    }
    
    @isTest
    static void testUpdateDocumentsWithCase_Error_NullCase() {
        // Get test Document
        Document__c testDoc = [SELECT Id FROM Document__c LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = eoiRefundController.updateDocumentsWithCase(
            new List<String>{testDoc.Id}, 
            null
        );
        Test.stopTest();
        
        // Verify error results
        System.assertEquals('error', result.get('status'), 'Should return error status');
        System.assertEquals('Case Id cannot be blank', result.get('payload'), 'Error message should match');
    }
}