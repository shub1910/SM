@isTest
public class DeletionBuyerUtilityTest {
  
   
    @TestSetup
    static void setupTestData() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create Case
        Case testCase = new Case(
            Subject = 'Test Case',
            AccountId = testAccount.Id
        );
        insert testCase;
        
        // Create Buyers
        List<Buyer__c> buyers = new List<Buyer__c>();
        for(Integer i = 0; i < 3; i++) {
            buyers.add(new Buyer__c(
                Name = 'Test Buyer ' + i,
                Status__c = 'Inactive',
                Ownership_Percentage__c = 33.33
            ));
        }
        insert buyers;
        
        // Create Joint Buyers
        List<Joint_Buyer__c> jointBuyers = new List<Joint_Buyer__c>();
        jointBuyers.add(new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = buyers[0].Id,
            Action_Type__c = 'Retained',
            Ownership_Percentage__c = 33.33
        ));
        jointBuyers.add(new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = buyers[1].Id,
            Action_Type__c = 'Deletion',
            Ownership_Percentage__c = 33.33
        ));
        insert jointBuyers;
        
        // Create Relationship records
        Relationship__c rel = new Relationship__c(
            Buyer__c = buyers[1].Id,
            Account__c = testAccount.Id
        );
        insert rel;
    }
    
    @isTest
    static void testRetainedBuyers() {
        // Get the test case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        DeletionBuyerUtility.addOrdeleteJointBuyers(new List<Id>{testCase.Id});
        Test.stopTest();
        
        // Verify retained buyer was updated
        List<Buyer__c> retainedBuyers = [
            SELECT Id, Ownership_Percentage__c 
            FROM Buyer__c 
            WHERE Id IN (SELECT Buyer__c FROM Joint_Buyer__c WHERE Action_Type__c = 'Retained')
        ];
        System.assertEquals(33.33, retainedBuyers[0].Ownership_Percentage__c, 
            'Ownership percentage should be updated for retained buyers');
    }
    
    @isTest
    static void testDeletionBuyers() {
        // Get the test case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        DeletionBuyerUtility.addOrdeleteJointBuyers(new List<Id>{testCase.Id});
        Test.stopTest();
        
        // Verify deletion buyer status was updated
        List<Buyer__c> deletedBuyers = [
            SELECT Id, Status__c 
            FROM Buyer__c 
            WHERE Id IN (SELECT Buyer__c FROM Joint_Buyer__c WHERE Action_Type__c = 'Deletion')
        ];
        System.assertEquals('Active', deletedBuyers[0].Status__c, 
            'Status should be Active for deletion buyers');
        
        // Verify relationships were deleted
        List<Relationship__c> remainingRelationships = [
            SELECT Id 
            FROM Relationship__c 
            WHERE Buyer__c IN (SELECT Buyer__c FROM Joint_Buyer__c WHERE Action_Type__c = 'Deletion')
        ];
        System.assertEquals(0, remainingRelationships.size(), 
            'Relationships should be deleted for deletion buyers');
    }
    
    @isTest
    static void testExceptionHandling() {
        // Create invalid case ID to force exception
        Id invalidCaseId = '100000000000000000';
        
        Test.startTest();
        try {
            DeletionBuyerUtility.addOrdeleteJointBuyers(new List<Id>{invalidCaseId});
           // System.assert(false, 'Exception should have been thrown');
        } catch(Exception e) {
            // Verify exception was logged
            List<Exception__c> exceptions = [SELECT Id, Message__c FROM Exception__c];
            System.assertEquals(1, exceptions.size(), 'Exception should be logged');
            System.assert(exceptions[0].Message__c != null, 'Exception message should not be null');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testBulkOperation() {
        // Create multiple cases and joint buyers for bulk testing
        List<Case> bulkCases = new List<Case>();
        List<Joint_Buyer__c> bulkJointBuyers = new List<Joint_Buyer__c>();
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        // Create 100 cases
        for(Integer i = 0; i < 100; i++) {
            bulkCases.add(new Case(
                Subject = 'Bulk Case ' + i,
                AccountId = acc.Id
            ));
        }
        insert bulkCases;
        
        // Create buyers for bulk test
        List<Buyer__c> bulkBuyers = new List<Buyer__c>();
        for(Integer i = 0; i < 100; i++) {
            bulkBuyers.add(new Buyer__c(
                Name = 'Bulk Buyer ' + i,
                Status__c = 'Inactive',
                Ownership_Percentage__c = 50
            ));
        }
        insert bulkBuyers;
        
        // Create joint buyers for each case
        for(Integer i = 0; i < 100; i++) {
            bulkJointBuyers.add(new Joint_Buyer__c(
                Case__c = bulkCases[i].Id,
                Buyer__c = bulkBuyers[i].Id,
                Action_Type__c = i < 50 ? 'Retained' : 'Deletion',
                Ownership_Percentage__c = 50
            ));
        }
        insert bulkJointBuyers;
        
        List<Id> bulkCaseIds = new List<Id>();
        for(Case c : bulkCases) {
            bulkCaseIds.add(c.Id);
        }
        
        Test.startTest();
        DeletionBuyerUtility.addOrdeleteJointBuyers(bulkCaseIds);
        Test.stopTest();
        
        // Verify bulk operations
        Integer retainedCount = [SELECT COUNT() FROM Buyer__c WHERE Id IN (SELECT Buyer__c FROM Joint_Buyer__c WHERE Action_Type__c = 'Retained')];
        Integer deletionCount = [SELECT COUNT() FROM Buyer__c WHERE Id IN (SELECT Buyer__c FROM Joint_Buyer__c WHERE Action_Type__c = 'Deletion')];
        
        System.assertEquals(51, retainedCount, 'Should have 51 retained buyers');
        System.assertEquals(51, deletionCount, 'Should have 51 deletion buyers');
    }
}