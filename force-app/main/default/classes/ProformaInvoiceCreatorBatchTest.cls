@isTest
public class ProformaInvoiceCreatorBatchTest {
    
    @testSetup
    static void setup() {
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        projList[0].Allow_Auto_Invoice_Generation__c = true;
        update projList[0];
        
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        
        Lead lead = TestDataFactoryClass.getLead();
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        
        sbList[0].Token_Acknowledgement__c = true;
        sbList[0].Deal_Status__c = 'Sold';
        update sbList;
        
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        csuList[0].Status__c = 'Sold';
        update csuList;

        Payment_Plan__c testPlan = new Payment_Plan__c(Name = 'Test Plan');
        insert testPlan;

        Selected_Payment_Plan__c testSelectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c = testPlan.Id,
            Customer_Unit__c = csuList[0].Id,
            Sales_Booking__c = sbList[0].Id,
            Is_Active__c = true,
            Version__c = 1
        );
        insert testSelectedPlan;
        
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Payment_Date__c = System.today(), // Due today
            Installment__c = 'I001',
            Invoice_Generated__c = false,
            Percent__c=2,
            isProformaInvoiceGenerated__c = false,
            Selected_Payment_Plan__c = testSelectedPlan.id
        );
        
        Payment_Line_Item__c pli2 = new Payment_Line_Item__c(
            Payment_Date__c = System.today().addDays(1), // Due within 30 days
            Installment__c = 'I002',
            Invoice_Generated__c = false,
            Percent__c=2,
            isProformaInvoiceGenerated__c = false,
            Selected_Payment_Plan__c = testSelectedPlan.id
        );
        
        Payment_Line_Item__c pli3 = new Payment_Line_Item__c(
            Payment_Date__c = System.today().addDays(60), // Not due yet
            Installment__c = 'I003',
            Percent__c=2,
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false,
            Selected_Payment_Plan__c = testSelectedPlan.id
        );
        insert new List<Payment_Line_Item__c>{pli1, pli2, pli3};
    }
        
    @isTest
    static void testBatchWithParameterizedQuery() {
        Payment_Line_Item__c pli = [SELECT Id, isProformaInvoiceGenerated__c FROM Payment_Line_Item__c WHERE Installment__c = 'I002'];
        Test.startTest();
            String customQuery = 'SELECT Id, Final_Amount__c, Balance_to_Pay__c, isProformaInvoiceGenerated__c, Invoice_Generated__c, Selected_Payment_Plan__c, ' +
                                '    (SELECT Id, Due_Amount_Inclusive_VAT__c FROM Invoices__r WHERE Invoice_Category__c != \'Proforma\')' +
                                ' FROM Payment_Line_Item__c WHERE Id = \'' + pli.Id + '\'';
            ProformaInvoiceCreatorBatch batch = new ProformaInvoiceCreatorBatch(customQuery);
            Id batchId = Database.executeBatch(batch, 1);
        Test.stopTest();
    }

    @isTest
    static void testProformaInvoiceScheduler() {
        String cronExpression = '0 0 1 * * ?'; 
        Test.startTest();
            ProformaInvoiceScheduler.BATCH_SIZE = 10;
            String jobId = System.schedule('Test Proforma Invoice Schedule', cronExpression, new ProformaInvoiceScheduler());
        Test.stopTest();
    }

    @isTest
    static void testProformaInvoice() {
        Customer_Unit__c cuUnit = [SELECT Id, Name FROM Customer_Unit__c LIMIT 1];
        Payment_Line_Item__c paymentTerm = [SELECT Id FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__r.Customer_Unit__c = :cuUnit.Id LIMIT 1    ];
        Invoice__c regularInvoice = new Invoice__c(
            Invoice_Category__c = 'Actual',
            Validated__c = false,
            Sync_Invoice_to_Oracle__c = false,
            Customer_Unit__c = cuUnit.id,
            Payment_Term__c = paymentTerm.Id
        );
        Insert regularInvoice;


        Invoice_Item__c invItem = new Invoice_Item__c();
        invItem.Invoice__c = regularInvoice.Id;
        invItem.Due_Amount_Number__c = 1000;
        invItem.Item_Type__c = 'Payment plan Invoices';
        invItem.Description__c = '1 Month from Booking Date';
        Insert invItem;

        Test.startTest();
            ProformaInvoiceCreatorBatch batch = new ProformaInvoiceCreatorBatch();
            Id batchId = Database.executeBatch(batch);
        Test.stopTest();
    }

}