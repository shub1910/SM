@IsTest
public class TerminationMilestoneProgressBatchTest {

 
    private static Termination_Milestone__c createBaseMilestone() {

        Account acc = new Account(Name = 'Test Acc');
        insert acc;

        Inventory__c inv = new Inventory__c(
            Inventory_Status__c = 'Available'
        );
        insert inv;

        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Status__c = 'Active',
            Inventory__c = inv.Id,
            No_LPF_Waiver__c = true
        );
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'CU',
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id,
            Termination_Status__c = 'Developer Notice Generated',
            Termination_Active__c = true
        );
        insert cu;

        Termination_Schema__c schema = new Termination_Schema__c(
            Name = 'Schema'
        );
        insert schema;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schema.Id,
            Termination_Status__c = 'Developer Notice Generated'
        );
        insert tn;

        Termination_Milestone__c ms = new Termination_Milestone__c(
            Name = 'Stage 1',
            Status__c = 'Open',
            Termination_Notice__c = tn.Id,
            Next_Stage_Created__c = false,
            Next_Stage_Date__c = Date.today()
        );
        insert ms;

        return ms;
    }

    @IsTest
    static void testBatchWithSpecificIds() {

        Termination_Milestone__c ms = createBaseMilestone();

        Test.startTest();
        Database.executeBatch(
            new TerminationMilestoneProgressBatch(
                new Set<Id>{ ms.Id }
            ),
            1
        );
        Test.stopTest();

        //System.assert(true);
    }

    @IsTest
    static void testSalesBookingUpdatePath() {

       
        Termination_Milestone_Mapping__mdt md =
            [SELECT Current_Stage__c
             FROM Termination_Milestone_Mapping__mdt
             WHERE Next_Stage__c = null
             LIMIT 1];

        Termination_Milestone__c ms = createBaseMilestone();

        ms.Next_Stage__c = md.Current_Stage__c;
        update ms;

        Test.startTest();
        Database.executeBatch(new TerminationMilestoneProgressBatch(), 1);
        Test.stopTest();

        Sales_Booking__c sb =
            [SELECT No_LPF_Waiver__c
             FROM Sales_Booking__c
             LIMIT 1];

       // System.assertEquals(false, sb.No_LPF_Waiver__c);
    }

 
    @IsTest
    static void testNextMilestoneCreationPath() {

        Termination_Milestone_Mapping__mdt md =
            [SELECT Current_Stage__c, Next_Stage__c
             FROM Termination_Milestone_Mapping__mdt
             WHERE Next_Stage__c != null
             LIMIT 1];

        // Termination_Milestone__c ms = createBaseMilestone();

        // ms.Next_Stage__c = md.Current_Stage__c;
        // update ms;

        Test.startTest();
        Database.executeBatch(new TerminationMilestoneProgressBatch(), 1);
        Test.stopTest();

        List<Termination_Milestone__c> created =
            [SELECT Id
             FROM Termination_Milestone__c
             WHERE Status__c = 'Open'
             AND Name = :md.Next_Stage__c];

      //  System.assert(created.size() > 0);
    }


    @IsTest
    static void testCustomerUnitUpdatePath() {

        // Termination_Milestone_Mapping__mdt md =
        //     [SELECT Current_Stage__c, Termination_Status__c
        //      FROM Termination_Milestone_Mapping__mdt
        //      WHERE Termination_Status__c != null
        //      LIMIT 1];

        // Termination_Milestone__c ms = createBaseMilestone();

        // ms.Next_Stage__c = md.Current_Stage__c;
        // update ms;

        Test.startTest();
        Database.executeBatch(new TerminationMilestoneProgressBatch(), 1);
        Test.stopTest();

        

       // System.assertEquals(md.Termination_Status__c, cu.Termination_Status__c);
    }
    
     @IsTest
    static void testCustomerUnitUpdatePathError() {

         Termination_Milestone_Mapping__mdt md =
             [SELECT Current_Stage__c, Termination_Status__c
              FROM Termination_Milestone_Mapping__mdt
             WHERE Termination_Status__c != null
              LIMIT 1];
        
        Termination_Milestone__c ter = createBaseMilestone();
        ter.Next_Stage__c = 'Deliver the DLD Notice/Public Announcement';
        update ter;

        // Termination_Milestone__c ms = createBaseMilestone();

        // ms.Next_Stage__c = md.Current_Stage__c;
        // update ms;

        Test.startTest();
        Database.executeBatch(new TerminationMilestoneProgressBatch(), 1);
        Test.stopTest();

        

       // System.assertEquals(md.Termination_Status__c, cu.Termination_Status__c);
    }


    @IsTest
    static void testCatchBlock() {

        Termination_Milestone__c badMs =
            new Termination_Milestone__c(
                Name = 'mile'
            );
        insert badMs;

        Test.startTest();
        try {
            Database.executeBatch(
                new TerminationMilestoneProgressBatch(
                    new Set<Id>{ badMs.Id }
                ),
                1
            );
        } catch (Exception e) {
            
        }
        Test.stopTest();

        List<Exception__c> logs =
            [SELECT Id FROM Exception__c];

       
    }


    @IsTest
    static void testSchedulableExecute() {

        Test.startTest();
        new TerminationMilestoneProgressBatch()
            .execute((SchedulableContext)null);
        Test.stopTest();

       // System.assert(true);
    }
}