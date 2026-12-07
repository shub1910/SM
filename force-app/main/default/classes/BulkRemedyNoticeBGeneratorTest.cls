@IsTest
public class BulkRemedyNoticeBGeneratorTest {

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
        
                // Insert Buyer (so email logic is triggered)
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Status__c = 'Active',
            Email__c = 'buyer@example.com'
        );
        insert buyer;
        
          // 8. Create Receipt (Latest)
        Receipt__c rec = new Receipt__c(
            Customer_Unit__c = cu.Id,
            Receipt_Date__c = System.today(),
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert rec;

        // 9. Create Overdue Invoice
        Invoice__c invc = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Due_Date__c = System.today().addDays(-40) // Over 30 days
           
        );
        insert invc;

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
        Map<Id, Termination_Notices__c> unitToTer = new Map<Id, Termination_Notices__c>();
        unitToTer.put(cu.id,tn);

    }
    
    
    @IsTest
    static void testGenerateDocsWithNullMap() {

        Test.startTest();
        BulkRemedyNoticeBGenerator.generateDocs(null);
        Test.stopTest();

       
    }

    @IsTest
    static void testGenerateDocsWithEmptyMap() {

          Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Termination_Notices__c tn = [SELECT Id FROM Termination_Notices__c WHERE Customer_Unit__c = :cu.Id LIMIT 1];
        
        Map<Id, Termination_Notices__c> unitToTer = new Map<Id, Termination_Notices__c>();
        unitToTer.put(cu.Id, tn);
        Map<Id, Termination_Notices__c> emptyMap =
            new Map<Id, Termination_Notices__c>();

        Test.startTest();
        BulkRemedyNoticeBGenerator.generateDocs(unitToTer);
        Test.stopTest();

       
    }

    @IsTest
    static void testQueueableExecutionWithEmptyMap() {

        Map<Id, Termination_Notices__c> emptyMap =
            new Map<Id, Termination_Notices__c>();

        Test.startTest();
        System.enqueueJob(
            new BulkRemedyNoticeBGenerator(emptyMap)
        );
        Test.stopTest();

       
    }
}