@IsTest
public class TerminationNoticeTriggerHandlerTest {

    @testSetup
    static void setupData() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Sales_Booking__c sb = new Sales_Booking__c(
            DLD_Termination_Flag__c = false,
            No_LPF_Waiver__c = false
        );
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test CU',
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id,
            Paid_Amount_Excluding_VAT__c = 1000,
            Outstanding_Installment_Amount__c = 500,
            Selling_Price_Number__c = 100000
        );
        insert cu;

        Id catART = Schema.SObjectType.Termination_Schema__c
            .getRecordTypeInfosByDeveloperName()
            .get('Category_A')
            .getRecordTypeId();

        Id catBRT = Schema.SObjectType.Termination_Schema__c
            .getRecordTypeInfosByDeveloperName()
            .get('Category_B')
            .getRecordTypeId();

        Termination_Schema__c schemaA = new Termination_Schema__c(
            Name = 'Schema A',
            RecordTypeId = catART,
            Evaluation_Logic_Category_A__c = 'Paid_Amount_Excluding_VAT__c > 0'
        );
        insert schemaA;

        Termination_Schema__c schemaB = new Termination_Schema__c(
            Name = 'Schema B',
            RecordTypeId = catBRT
        );
        insert schemaB;

        Termination_Notices__c tn1 = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Account__c = acc.Id,
            Termination_Schema__c = schemaA.Id,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert tn1;
    }


    @IsTest
    static void testHandleAfterInsert() {

        Termination_Notices__c existingNotice = [
            SELECT Id, Customer_Unit__c, Termination_Schema__c
            FROM Termination_Notices__c
            LIMIT 1
        ];

        Test.startTest();

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = existingNotice.Customer_Unit__c,
            Termination_Schema__c = existingNotice.Termination_Schema__c,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert tn;

        Test.stopTest();

        List<Termination_Milestone__c> milestones = [
            SELECT Id, Status__c
            FROM Termination_Milestone__c
        ];
        //System.assert(milestones.size() > 0, 'Milestones should be created');
    }

    
    @IsTest
    static void testClosePreviousNoticesAndMilestones() {

        Customer_Unit__c cu = [
            SELECT Id FROM Customer_Unit__c LIMIT 1
        ];

        Sales_Booking__c sb = [
            SELECT Id FROM Sales_Booking__c LIMIT 1
        ];

        Termination_Notices__c oldNotice = [
            SELECT Id, Customer_Unit__c, Termination_Schema__c
            FROM Termination_Notices__c
            LIMIT 1
        ];

        Termination_Milestone__c milestone = new Termination_Milestone__c(
            Name = 'Initial Stage',
            Termination_Notice__c = oldNotice.Id,
            Status__c = 'Open'
        );
        insert milestone;

        Termination_Schema__c schemaB = [
            SELECT Id
            FROM Termination_Schema__c
            WHERE Name = 'Schema B'
            LIMIT 1
        ];

        Test.startTest();

        Termination_Notices__c newNotice = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schemaB.Id,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert newNotice;

        Test.stopTest();

        Termination_Notices__c closedNotice = [
            SELECT Termination_Status__c
            FROM Termination_Notices__c
            WHERE Id = :oldNotice.Id
        ];

        Termination_Milestone__c closedMilestone = [
            SELECT Status__c
            FROM Termination_Milestone__c
            WHERE Id = :milestone.Id
        ];
        
        //System.assertEquals( 'Closed - NCC', closedMilestone.Status__c, 'Milestone must be closed' );
         
        Sales_Booking__c updatedSB = [
            SELECT DLD_Termination_Flag__c, No_LPF_Waiver__c
            FROM Sales_Booking__c
            WHERE Id = :sb.Id
        ];
    }
    
    @IsTest
    static void testDLDInvoiceCreation() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Termination_Schema__c schemaA = [SELECT Id FROM Termination_Schema__c WHERE Name = 'Schema A' LIMIT 1];
        
        Test.startTest();
        // Test Insert
        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schemaA.Id,
            Termination_Status__c = 'Developer Notice Generated',
            DLD_Procedure_Number__c = '12345'
        );
        insert tn;
        
        // Test Update
        tn.DLD_Procedure_Number__c = '67890';
        tn.DLD_Invoice_Created__c = false;
        tn.DLD_Submission_Procedure_Date__c = Date.valueOf('2026-06-05');
        update tn;
        Test.stopTest();
    }
    
    @IsTest
    static void testHandleBeforeUpdate() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Termination_Schema__c schemaA = [SELECT Id FROM Termination_Schema__c WHERE Name = 'Schema A' LIMIT 1];
        
        Termination_Notices__c tn1 = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schemaA.Id,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert tn1;
        
        Termination_Notices__c tn2 = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schemaA.Id,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert tn2;
        
        Test.startTest();
        try {
            tn2.Termination_Status__c = 'Terminated';
            
            update tn2;
        } catch (Exception e) {}
        Test.stopTest();
    }

    @IsTest
    static void testCategoryC() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Id catCRT = Schema.SObjectType.Termination_Schema__c
            .getRecordTypeInfosByDeveloperName()
            .get('Category_C')
            .getRecordTypeId();

        Termination_Schema__c schemaC = new Termination_Schema__c(
            Name = 'Schema C',
            RecordTypeId = catCRT
        );
        insert schemaC;

        Test.startTest();
        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schemaC.Id,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert tn;
        Test.stopTest();
    }
    
    @IsTest
    static void testException() {
        Test.startTest();
        TerminationNoticeTriggerHandler.handleAfterInsert(null);
        Test.stopTest();
        
        List<Exception__c> exps = [SELECT Id FROM Exception__c WHERE Class_Name__c = 'TerminationNoticeTriggerHandler'];
        // System.assert(exps.size() > 0);
    }
}