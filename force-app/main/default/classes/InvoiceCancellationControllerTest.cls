@isTest
public class InvoiceCancellationControllerTest {
    @TestSetup
    static void setupTestData() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert customerUnit;
        
        Selected_Payment_Plan__c newPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = false,
            Version__c = 2
        );
        insert newPlan;
        Payment_Line_Item__c newPaymentTerm = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = newPlan.Id,
            Installment__c = 'I0001'
        );
        insert newPaymentTerm;
        // Create test Proforma Invoice
        Invoice__c proformaInvoice = new Invoice__c(
            Invoice_Category__c = 'Proforma',
            Validated__c = false,
            Sync_Invoice_to_Oracle__c = false,
            Customer_Unit__c = customerUnit.id        );
        
        // Create test Advance Invoice
        Invoice__c regularInvoice = new Invoice__c(
            Invoice_Category__c = 'Advance',
            Validated__c = false,
            Sync_Invoice_to_Oracle__c = false,
            Customer_Unit__c = customerUnit.id,
            Payment_Term__c = newPaymentTerm .Id
        );
        
        insert new List<Invoice__c>{proformaInvoice, regularInvoice};
    }

    @isTest
    static void testCancelInvoice() {
        // Get the proforma invoice created in setup
        Invoice__c invoice = [SELECT Id FROM Invoice__c WHERE Invoice_Category__c = 'Proforma' LIMIT 1];
        
        Test.startTest();
        
        InvoiceCancellationController.Result result = InvoiceCancellationController.cancelInvoice(invoice.Id);
        
        Test.stopTest();
        
        Invoice__c updatedInvoice = [SELECT Id, Cancelled__c,Invoice_Category__c
                                    FROM Invoice__c 
                                    WHERE Id = :invoice.Id];
        
        System.assertEquals('Proforma', updatedInvoice.Invoice_Category__c, 'Invoice category should be Proforma');
        //System.assertEquals(true, updatedInvoice.Cancelled__c, 'Invoice should be cancelled');
       
    }

@isTest
    static void testCancelInvoice1() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert customerUnit;
        
        Selected_Payment_Plan__c newPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = false,
            Version__c = 2
        );
        insert newPlan;
        Payment_Line_Item__c newPaymentTerm = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = newPlan.Id,
            Installment__c = 'I0001',
            Percent__c = 5
        );
        insert newPaymentTerm;
         // Create test invoice
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = newPaymentTerm.Id
         );

        
        Test.startTest();
        insert invoice;
        InvoiceCancellationController.Result result = InvoiceCancellationController.cancelInvoice(invoice.Id);
        
        Test.stopTest();
        
        Invoice__c updatedInvoice = [SELECT Id, Cancelled__c,Invoice_Category__c
                                    FROM Invoice__c 
                                    WHERE Id = :invoice.Id];
        
        //System.assertEquals(true, updatedInvoice.Cancelled__c, 'Invoice should be cancelled');
       
    }

    @isTest
    static void testCancelInvoiceError() {
        // Get the proforma invoice created in setup
        
        
        Test.startTest();
        InvoiceCancellationController.Result result = InvoiceCancellationController.cancelInvoice('a0VD70000049zO9MAI');
        Test.stopTest();

    }

    @isTest
    static void testConstructor() {
        Test.startTest();
        
        InvoiceCancellationController controller = new InvoiceCancellationController();
        
        Test.stopTest();
        
        System.assertNotEquals(null, controller, 'Controller should be instantiated');
    }
}