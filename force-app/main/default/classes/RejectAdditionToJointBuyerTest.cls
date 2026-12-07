@isTest
public class RejectAdditionToJointBuyerTest {
    
    @testSetup
    static void setup() {

        RecordType additionRecordType = [SELECT Id, DeveloperName FROM RecordType WHERE DeveloperName = 'Addition_of_Joint_Buyer' LIMIT 1];
     
        RecordType deletionRecordType = [SELECT Id, DeveloperName FROM RecordType WHERE DeveloperName = 'Deletion_of_Joint_Buyer' LIMIT 1];
     

        Sales_Booking__c booking = new Sales_Booking__c();
        
        Case testCase = new Case(
            Status = 'New',
            RecordTypeId = additionRecordType.Id,
            Sales_Booking__c = booking.Id
        );
        insert testCase;

        Buyer__c buyer1 = new Buyer__c(
            Case__c = testCase.Id,
            Status__C = 'Active',
            Sales_Booking__c = booking.Id,
            Ownership_Percentage__c = 20
        );
        insert buyer1;
        
        Buyer__c buyer2 = new Buyer__c(
            Case__c = testCase.Id,
            Status__C = 'Active',
            Sales_Booking__c = booking.Id,
            Ownership_Percentage__c = 30
        );
        insert buyer2;
       
        Joint_Buyer__c jointBuyer1 = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = buyer1.Id,
            Action_Type__c = 'Added',
            Old_Ownership_Percentage__c = 20
        );
        
        Joint_Buyer__c jointBuyer2 = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = buyer2.Id,
            Action_Type__c = 'Retained',
            Old_Ownership_Percentage__c = 30
        );
        insert new List<Joint_Buyer__c>{ jointBuyer1, jointBuyer2 };
    }

    @isTest
    static void testRejectAdditionOfJointBuyer() {

        Case testCase = [SELECT Id FROM Case WHERE Status = 'New' LIMIT 1];

        Test.startTest();
        RejectAdditionToJointBuyer.rejectedToAdd(new List<Id>{ testCase.Id });
        Test.stopTest();

        Buyer__c updatedBuyer1 = [SELECT Status__C, Ownership_Percentage__c FROM Buyer__c LIMIT 1];
        
        System.assertEquals('Inactive', updatedBuyer1.Status__C, 'Buyer should be marked as Inactive');
        System.assertEquals(20, updatedBuyer1.Ownership_Percentage__c, 'Ownership Percentage should be the same as the old percentage');

        Case updatedCase = [SELECT Status FROM Case ];
        System.assertEquals('Cancelled', updatedCase.Status, 'The case status should be cancelled after processing');
    }
    
    @isTest
    static void testRejectDeletionOfJointBuyer() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        // Create a Case with the 'Deletion_of_Joint_Buyer' record type
        RecordType deletionRecordType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Deletion_of_Joint_Buyer' LIMIT 1];
        Case deletionCase = new Case(
            Status = 'New',
            RecordTypeId = deletionRecordType.Id,
            Sales_Booking__c = sb.id
        );
        insert deletionCase;

        // Create Buyer records for the deletion test case
        Buyer__c deletionBuyer = new Buyer__c(
            Status__C = 'Active',
            Sales_Booking__c = sb.id,
            Ownership_Percentage__c = 50
        );
        insert deletionBuyer;

        // Create Joint_Buyer records for 'Deletion' action type
        Joint_Buyer__c deletionJointBuyer = new Joint_Buyer__c(
            Case__c = deletionCase.Id,
            Buyer__c = deletionBuyer.Id,
            Action_Type__c = 'Deletion',
            Old_Ownership_Percentage__c = 50
        );
        insert deletionJointBuyer;


        Test.startTest();
        RejectAdditionToJointBuyer.rejectedToAdd(new List<Id>{ deletionCase.Id });
        Test.stopTest();

        Buyer__c updatedDeletionBuyer = [SELECT Status__C FROM Buyer__c LIMIT 1];
        System.assertEquals('Active', updatedDeletionBuyer.Status__C, 'Buyer should remain active for deletion action');

        Case updatedDeletionCase = [SELECT Status FROM Case limit 1];
    //    System.assertEquals('Cancelled', updatedDeletionCase.Status, 'The case status should be cancelled after processing');
    }
}