@isTest
public class GenerateHandoverChargesDocBatchTest {

    @isTest
    static void testBatchExecutionWithCUIds() {
        // Create Account
        Account acc = new Account(
            FirstName = 'Test',
            LastName = 'User'
        );
        insert acc;

        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Service_Charges__c = 500.0
        );
        insert project;

        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            //Name = 'SB001',
            Account__c = acc.Id,
            Project__c = project.Id
        );
        insert salesBooking;

        // Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit A',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert cu;

        // Create related Cases using correct lookup: Existing_Customer_Unit__c
        Case case1 = new Case(
            Subject = 'Case 1',
            Existing_Customer_Unit__c = cu.Id
        );
        insert case1;

        Case case2 = new Case(
            Subject = 'Case 2',
            Existing_Customer_Unit__c = cu.Id
        );
        insert case2;

        // Run the batch
        Test.startTest();
        GenerateHandoverChargesDocBatch batch = new GenerateHandoverChargesDocBatch(null, new List<String>{cu.Id});
        Database.executeBatch(batch, 1);
        Test.stopTest();
    }
   
    @isTest
    static void testBatchExecutionWithCaseIdsConstructor() {
    
        // Account
        Account acc = new Account(
            FirstName = 'Test',
            LastName = 'User'
        );
        insert acc;
    
        // Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Service_Charges__c = 500
        );
        insert project;
    
        // Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Account__c = acc.Id,
            Project__c = project.Id
        );
        insert salesBooking;
    
        // Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit A',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert cu;
    
        // Case linked via Existing_Customer_Unit__c
        Case handoverCase = new Case(
            Subject = 'SR - Handover',
            Existing_Customer_Unit__c = cu.Id
        );
        insert handoverCase;
    
        // Prepare Case Id Set (THIS is key)
        Set<Id> caseIds = new Set<Id>{ handoverCase.Id };
    
        // Execute batch using new constructor
        Test.startTest();
        Database.executeBatch(
            new GenerateHandoverChargesDocBatch(caseIds),
            1
        );
        Test.stopTest();
    
        // Optional assertion: ContentVersion created
        List<ContentVersion> cvs = [
            SELECT Id, Document_Type__c
            FROM ContentVersion
            WHERE Document_Type__c = 'Handover Notice'
        ];
        System.assert(!cvs.isEmpty(), 'Handover Notice PDF should be generated');
    }

}