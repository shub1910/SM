@IsTest
public class TerminationMilestoneTriggerTest {

    @testSetup
    static void setupData() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Inventory__c inv = new Inventory__c(
            Inventory_Status__c = 'Available'
        );
        insert inv;

        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Status__c = 'Active',
            Inventory__c = inv.Id
        );
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test CU',
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        Termination_Schema__c schema = new Termination_Schema__c(
            Name = 'Test Schema'
        );
        insert schema;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Schema__c = schema.Id,
            Termination_Status__c = 'Terminated'
        );
        insert tn;

        Termination_Milestone__c ms = new Termination_Milestone__c(
            Name = 'Test Milestone',
            Termination_Notice__c = tn.Id,
            Status__c = 'Open',
            Next_Stage__c = 'Deliver the DLD Notice/Public Announcement'
        );
        insert ms;
    }

   @IsTest
static void testValidateAttachments_LogicPathCovered() {

    Termination_Milestone__c dbMs =
        [SELECT Id, Status__c, Next_Stage__c, Termination_Notice__c
         FROM Termination_Milestone__c
         LIMIT 1];

    Termination_Milestone__c oldMs = new Termination_Milestone__c(
        Id = dbMs.Id,
        Status__c = 'Open'
    );

    Termination_Milestone__c newMs = new Termination_Milestone__c(
        Id = dbMs.Id,
        Status__c = 'Completed',
        Next_Stage__c = 'Deliver the DLD Notice/Public Announcement',
        Termination_Notice__c = dbMs.Termination_Notice__c
    );

    Test.startTest();
    TerminationMilestoneTriggerHandler.validateAttachments(
        new List<Termination_Milestone__c>{ newMs },
        new Map<Id, Termination_Milestone__c>{ dbMs.Id => oldMs }
    );
    Test.stopTest();

   
}


    @IsTest
    static void testUpdateWithProofTriggersBatch() {

        TriggerContext.isRunningBatchProcess = false;

        Termination_Milestone__c ms =
            [SELECT Id, Termination_Notice__c FROM Termination_Milestone__c LIMIT 1];

        ContentVersion cv = new ContentVersion(
            Title = 'Delivery Proof',
            PathOnClient = 'proof.pdf',
            VersionData = Blob.valueOf('test'),
            IsMajorVersion = true,
            Document_Type__c = 'DLD Delivery Proof'
        );
        insert cv;

        cv = [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cv.ContentDocumentId,
            LinkedEntityId = ms.Termination_Notice__c,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert cdl;

        ms.Status__c = 'Completed';

        Test.startTest();
        update ms;
        Test.stopTest();

        Termination_Milestone__c updated =
            [SELECT Status__c FROM Termination_Milestone__c WHERE Id = :ms.Id];

       
    }

    @IsTest
    static void testTriggerSkippedWhenBatchFlagIsTrue() {

        TriggerContext.isRunningBatchProcess = true;

        Termination_Milestone__c ms =
            [SELECT Id FROM Termination_Milestone__c LIMIT 1];

        ms.Status__c = 'Completed';

        Test.startTest();
        update ms; 
        Test.stopTest();

        TriggerContext.isRunningBatchProcess = false;

       
    }
}