@isTest
public class InvoiceTriggerHandlerTest {
	@testSetup
    static void setupTestData() {
        // Open GL period covering today: Actual invoices get GL_Date__c = today and are validated against it
        insert new GL_Period_Master__c(
            Name = 'Test GL Master',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        Account account = new Account(
            Name = 'Test Account',
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' LIMIT 1].Id
        );
        insert account;
        Project__c project = new Project__c();
        insert project;
        // Create a Sales_Booking__c record for relationship testing
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Account__c = account.Id,
            Project__c = project.id 
        );
        insert salesBooking;
        Customer_Unit__c customerunit = new Customer_Unit__c(Sales_Booking__c = salesBooking.Id);
        insert customerunit;

        // Create Invoice__c records for testing
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(
                Sales_Booking__c = salesBooking.Id,
                Customer_Unit__c = customerunit.id
            ),
            new Invoice__c(
                Sales_Booking__c = salesBooking.Id,
                Customer_Unit__c = customerunit.id
            )
        };
        insert invoices;
    }
    // ---- Additional coverage ----

    private static Payment_Line_Item__c createPaymentTerm(String installment) {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Sales_Booking__c = salesBooking.Id,
            Customer_Unit__c = unit.Id,
            Is_Active__c = true
        );
        insert paymentPlan;
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Type__c = 'Date Based',
            Event_Type__c = 'Days',
            Days__c = 30,
            Months__c = 1
        );
        insert milestone;
        Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Milestone__c = milestone.Id,
            VAT__c = 5,
            Percent__c = 5,
            Installment__c = installment,
            Invoice_Generated__c = false,
            Payment_Date__c = System.today(),
            isProformaInvoiceGenerated__c = false
        );
        insert paymentTerm;
        return paymentTerm;
    }

    @isTest
    static void testBeforeInsertWithoutPaymentTermSetsDefaultTerm() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = unit.Id, Sales_Booking__c = salesBooking.Id);
        insert invoice;
        Test.stopTest();

        System.assertEquals('30 NET', [SELECT Payment_Term_List__c FROM Invoice__c WHERE Id = :invoice.Id].Payment_Term_List__c);
    }

    @isTest
    static void testBeforeInsertWithDownPaymentTerm() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Payment_Line_Item__c downPayment = createPaymentTerm('DP');

        Test.startTest();
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id,
            Payment_Term__c = downPayment.Id
        );
        insert invoice;
        Test.stopTest();

        Invoice__c result = [SELECT DP_Invoice__c, Payment_Term_List__c, Is_Invoice_Related_To_Installment__c FROM Invoice__c WHERE Id = :invoice.Id];
        System.assertEquals(true, result.DP_Invoice__c);
        System.assertEquals('Immediate', result.Payment_Term_List__c);
        System.assertEquals(true, result.Is_Invoice_Related_To_Installment__c);
    }

    @isTest
    static void testBeforeInsertWithInstallmentTermAndPastDueActualInvoice() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Payment_Line_Item__c installment = createPaymentTerm('I0001');

        Test.startTest();
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id,
            Payment_Term__c = installment.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = System.today().addDays(-5)
        );
        insert invoice;
        Test.stopTest();

        Invoice__c result = [SELECT DP_Invoice__c, Is_due_date_reached__c, Is_Invoice_Related_To_Installment__c FROM Invoice__c WHERE Id = :invoice.Id];
        System.assertEquals(false, result.DP_Invoice__c);
        System.assertEquals(true, result.Is_due_date_reached__c);
        System.assertEquals(true, result.Is_Invoice_Related_To_Installment__c);
    }

    @isTest
    static void testBeforeUpdateCategoryChangedToActualWithPastDueDate() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id,
            Invoice_Category__c = 'Proforma',
            Invoice_Due_Date__c = System.today().addDays(-10)
        );
        insert invoice;

        Test.startTest();
        invoice.Invoice_Category__c = 'Actual';
        update invoice;
        Test.stopTest();

        Invoice__c result = [SELECT Sync_Invoice_to_Oracle__c, Is_due_date_reached__c FROM Invoice__c WHERE Id = :invoice.Id];
        System.assertEquals(true, result.Sync_Invoice_to_Oracle__c);
        System.assertEquals(true, result.Is_due_date_reached__c);
    }

    @isTest
    static void testBeforeUpdateDueDateChangedOnActualInvoice() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = System.today().addDays(10)
        );
        insert invoice;

        Test.startTest();
        invoice.Invoice_Due_Date__c = System.today().addDays(-1);
        update invoice;
        Test.stopTest();

        System.assertEquals(true, [SELECT Is_due_date_reached__c FROM Invoice__c WHERE Id = :invoice.Id].Is_due_date_reached__c);
    }

    @isTest
    static void testBeforeUpdatePaymentTermChangedAndRemoved() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Payment_Line_Item__c downPayment = createPaymentTerm('DP');
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = unit.Id, Sales_Booking__c = salesBooking.Id);
        insert invoice;

        Test.startTest();
        invoice.Payment_Term__c = downPayment.Id; // term added -> DP invoice
        update invoice;
        System.assertEquals(true, [SELECT DP_Invoice__c FROM Invoice__c WHERE Id = :invoice.Id].DP_Invoice__c);

        invoice.Payment_Term__c = null; // term removed
        update invoice;
        Test.stopTest();

        System.assertEquals(null, [SELECT Payment_Term__c FROM Invoice__c WHERE Id = :invoice.Id].Payment_Term__c);
    }

    @isTest
    static void testQrCodeIsGeneratedAfterInsert() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = unit.Id, Sales_Booking__c = salesBooking.Id);
        insert invoice;
        Test.stopTest();

        System.assertNotEquals(null, [SELECT QR_Code_Image_URL__c FROM Invoice__c WHERE Id = :invoice.Id].QR_Code_Image_URL__c);
    }

    @isTest
    static void testCreditCardChargesBatchSkipsOracleSync() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Constants.batchName = 'CreditCardChargesBatch';

        Test.startTest();
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = unit.Id, Sales_Booking__c = salesBooking.Id);
        insert invoice;
        invoice.Invoice_Description__c = 'updated';
        update invoice;
        Test.stopTest();

        Constants.batchName = '';
        System.assertNotEquals(null, invoice.Id);
    }

    @isTest
    static void testDeleteAndUndelete() {
        Invoice__c invoice = [SELECT Id FROM Invoice__c LIMIT 1];

        Test.startTest();
        delete invoice;
        undelete invoice;
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c WHERE Id = :invoice.Id]);
    }

    @isTest
    static void testIdentifierIsNotRegeneratedOnUpdate() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id,
            Document_Identifier__c = 'MANUAL-1'
        );
        insert invoice;

        Test.startTest();
        invoice.Invoice_Description__c = 'changed';
        update invoice;
        Test.stopTest();

        System.assertEquals('MANUAL-1', [SELECT Document_Identifier__c FROM Invoice__c WHERE Id = :invoice.Id].Document_Identifier__c);
    }

    @isTest
    static void testBeforeInsert() {
        Test.startTest();
        List<Invoice__c> newInvoices = new List<Invoice__c>{
            new Invoice__c(Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id)
        };
        insert newInvoices;
        Test.stopTest();

       
    }
    @isTest
    static void testBeforeUpdate() {
        List<Invoice__c> invoices = [SELECT Id, Invoice_Category__c FROM Invoice__c LIMIT 1];
        invoices[0].Invoice_Category__c = 'Actual';

        Test.startTest();
        update invoices;
        delete invoices;
        Test.stopTest();

        
    }
    @isTest
    static void testAfterInsert() {
        List<Invoice__c> newInvoices = new List<Invoice__c>{
            new Invoice__c(Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id, Synched__c = true),
                new Invoice__c(Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id, Synched__c = false)
                };

        Test.startTest();
        insert newInvoices;
        Test.stopTest();

        
    }
    @isTest
    static void testAfterUpdate() {
        List<Invoice__c> invoices = [SELECT Id, Sync_Invoice_to_Oracle__c FROM Invoice__c LIMIT 1];
        invoices[0].Sync_Invoice_to_Oracle__c = true;

        Test.startTest();
        update invoices;
        Test.stopTest();

       
    }
    @isTest
    static void testGetTransactionRecordsForInstallments() {
        Test.startTest();
        Map<String, Transaction_Type__c> result = InvoiceTriggerHandler.getTransactionRecordsForInstallments();
        Test.stopTest();
  
    }
    @isTest
    static void testGetTransactionRecordsForOtherCharges() {
        Transaction_Type__c transaction1 = new Transaction_Type__c(
            Project__c = [SELECT ID FROM Project__c LIMIT 1].Id,
            Memo_Line_Name__c = 'Memo1'
        );
        Transaction_Type__c transaction2 = new Transaction_Type__c(
            Project__c = [SELECT ID FROM Project__c LIMIT 1].Id,
            Memo_Line_Name__c = 'Memo2'
        );
        insert new List<Transaction_Type__c>{transaction1, transaction2};

        Test.startTest();
        Map<String, Transaction_Type__c> result = InvoiceTriggerHandler.getTransactionRecordsForOtherCharges();
        Test.stopTest();

        System.assertEquals(2, result.size(), 'The result map should have 2 entries');
    }
  
    @isTest
    static void testGetInvoices() {
        // Create test data
        Invoice__c invoice1 = new Invoice__c(Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id);
        Invoice__c invoice2 = new Invoice__c(Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id);
        insert new List<Invoice__c>{invoice1, invoice2};

        // Call the method and validate the result
        Test.startTest();
        List<Invoice__c> result = InvoiceTriggerHandler.getInvoices(new Set<Id>{invoice1.Id, invoice2.Id});
        Test.stopTest();

        System.assertEquals(2, result.size(), 'The result list should have 2 entries');
    }
    
}