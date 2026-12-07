@IsTest
public class TerminationNoticeManagerQueueableTest {

    @IsTest
    static void testQueueableWithAllEmptyInputs() {

        Test.startTest();
        System.enqueueJob(
            new TerminationNoticeManagerQueueable(
                new Set<Id>(),
                new Map<Id, Termination_Notices__c>(),
                new Set<Id>()
            )
        );
        Test.stopTest();

        
    }

    @IsTest
    static void testQueueableWithNonEmptyInputs() {

        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id
        );
        insert cu;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id
        );
        insert tn;


        Set<Id> catAIds = new Set<Id>{ cu.Id };

        Map<Id, Termination_Notices__c> terBMap =
            new Map<Id, Termination_Notices__c>{
                cu.Id => tn
            };

        Set<Id> catCIds = new Set<Id>{ cu.Id };

        Test.startTest();
        System.enqueueJob(
            new TerminationNoticeManagerQueueable(
                catAIds,
                terBMap,
                catCIds
            )
        );
        Test.stopTest();

       
    }
}