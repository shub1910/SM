@isTest
public class PrintPDCsControllerTest {

    @testSetup
    static void setupTestData() {
        // Create Account
        Account acc = new Account(Name = 'Test Customer', Mobile_Number__c = '1234567890');
        insert acc;

        // Create Project
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(Project__c = proj.Id);
        insert booking;

        // Create Customer Unit
        Customer_Unit__c unit = new Customer_Unit__c(Name = 'Unit-101', Account__c = acc.Id, Sales_Booking__c = booking.Id);
        insert unit;
        BatchCounterSettings__c  batch = new BatchCounterSettings__c ();
        batch.Name = 'PDC';
        batch.Batch_Number__c= 8;
        insert batch;
        // Create Receipt
        Receipt__c receipt = new Receipt__c(Customer_Unit__c = unit.Id, Sales_Booking__c = booking.Id);
        insert receipt;

        // Create PDC records
        List<PDC__c> pdcList = new List<PDC__c>();
        for (Integer i = 1; i <= 3; i++) {
            PDC__c pdc = new PDC__c(
                Customer_Bank_Name__c = 'DIB',
                Cheque__c = 'CHQ000' + i,
                Cheque_Date__c = Date.today().addDays(i),
                Cheque_Amount__c = 1000 * i,
                Bank_Name__c = 'Bank ' + i,
                Customer_Unit__c = unit.Id,
                Receipt__c = receipt.Id
            );
            pdcList.add(pdc);
        }
        insert pdcList;

        // Store Ids in Custom Setting or Static Resource if needed
    }

    @isTest
    static void testController() {
        // Fetch the test PDC records
        List<PDC__c> pdcs = [SELECT Id FROM PDC__c];
        List<Id> pdcIds = new List<Id>();
        for (PDC__c p : pdcs) {
            pdcIds.add(p.Id);
        }

        // Simulate setting the recordIds URL parameter
        Test.startTest();
        ApexPages.currentPage().getParameters().put('recordIds', JSON.serialize(pdcIds));
        PrintPDCsController controller = new PrintPDCsController();
        String totalAmount = controller.getTotalAmount();
        Test.stopTest();
    }
}