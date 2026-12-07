@isTest
public class InvoiceConvertToActualControllerTest {
	@TestSetup
    static void setupTestData() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert customerUnit;
        
        Payment_Plan__c plan = new Payment_Plan__c(Name='Test Plan');
        insert plan;
        
        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c=plan.Id,
            Is_Active__c = true, 
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = sb.Id
        );
        insert selectedPlan;
        
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Type__c='Date Based', 
            Event_Type__c='Months', 
            Days__c=10, 
            Months__c=1
        );
        insert milestone;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c=selectedPlan.Id,
            Payment_Date__c=System.today(),
            Installment__c='1',
            VAT__c=50,
            Percent__c =10,
            VAT_Rate__c=5,
            Due_Amount_Number__c=1050,
            Paid_Amount_Number__c=0,
            Milestone__c=milestone.Id,
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false
        );
        insert pli;
        
        // Create test Proforma Invoice
        Invoice__c proformaInvoice = new Invoice__c(
            Invoice_Category__c = 'Proforma',
            Validated__c = false,
            Sync_Invoice_to_Oracle__c = false,
            Invoice_Due_Date__c = System.today().addDays(-3),
            Customer_Unit__c = customerUnit.id,
            Payment_Term__c = pli.Id
        );        
        
        // Create test Advance Invoice
        Invoice__c regularInvoice = new Invoice__c(
            Invoice_Category__c = 'Advance',
            Validated__c = false,
            Sync_Invoice_to_Oracle__c = false,
            Invoice_Due_Date__c = System.today().addDays(-3),
            Customer_Unit__c = customerUnit.id
        );
        
        insert new List<Invoice__c>{proformaInvoice, regularInvoice};

        // Invoice item with balance so the overdue branch is exercised
        insert new Invoice_Item__c(
            Invoice__c = regularInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 0,
            Item_Type__c = 'Regular'
        );
    }
    @isTest
    static void testUpdateRegularInvoice() {
        // Get the regular invoice created in setup
        Invoice__c invoice = [SELECT Id FROM Invoice__c WHERE Invoice_Category__c = 'Advance' LIMIT 1];
        
        Test.startTest();
        
        InvoiceConvertToActualController.Result result = 
            InvoiceConvertToActualController.updateInvoiceAndOracleCallout(invoice.Id);
        
        Test.stopTest();
        
        Invoice__c updatedInvoice = [SELECT Id, Validated__c, Sync_Invoice_to_Oracle__c, 
                                    Invoice_Category__c, Billing_Date__c 
                                    FROM Invoice__c 
                                    WHERE Id = :invoice.Id];
        
        System.assertEquals(true, updatedInvoice.Validated__c, 'Invoice should be validated');
        System.assertEquals(System.today(), updatedInvoice.Billing_Date__c, 'Billing date should be today');
        
        System.assertEquals('success', result.responseMsg, 'Response message should be success');
        System.assertEquals('Invoice validated.', result.IdOrErrorMsg, 'Should show converted and synced message');
    }
    @isTest
    static void testUpdateProformaInvoice() {
        // Get the proforma invoice created in setup
        Invoice__c invoice = [SELECT Id FROM Invoice__c WHERE Invoice_Category__c = 'Proforma' LIMIT 1];
        
        Test.startTest();
        
        InvoiceConvertToActualController.Result result = 
            InvoiceConvertToActualController.updateInvoiceAndOracleCallout(invoice.Id);
        
        Test.stopTest();
        
        Invoice__c updatedInvoice = [SELECT Id, Validated__c, Sync_Invoice_to_Oracle__c, 
                                    Invoice_Category__c, Billing_Date__c 
                                    FROM Invoice__c 
                                    WHERE Id = :invoice.Id];
        
        System.assertEquals('Actual', updatedInvoice.Invoice_Category__c, 'Invoice category should convert to Actual');
        System.assertEquals(true, updatedInvoice.Validated__c, 'Invoice should be validated');
        System.assertEquals(true, updatedInvoice.Sync_Invoice_to_Oracle__c, 'Sync to Oracle should be true');
        System.assertEquals(System.today(), updatedInvoice.Billing_Date__c, 'Billing date should be today');
        
        System.assertEquals('success', result.responseMsg, 'Response message should be success');
        System.assertEquals('Invoice converted and synced.', result.IdOrErrorMsg, 'Should show converted and synced message');
    }
    @isTest
    static void testConstructor() {
        Test.startTest();
        
        InvoiceConvertToActualController controller = new InvoiceConvertToActualController();
        
        Test.stopTest();
        
        System.assertNotEquals(null, controller, 'Controller should be instantiated');
    }
    
    @isTest
    static void testUpdateCommissionDetailToActual() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(Realise_Collection__c = 200, Sales_Booking__c = sb.Id);
        insert cu;

        Commission_Detail__c cd = new Commission_Detail__c(Status__c = 'Proforma', Customer_Unit__c = cu.Id);
        insert cd;
        
        Test.startTest();
        InvoiceConvertToActualController.Result result = InvoiceConvertToActualController.updateInvoiceAndOracleCallout(cd.Id);
        Test.stopTest();
        
        //Assert.areEqual([SELECT Id, Status__c FROM Commission_Detail__c WHERE Id =:cd.Id].Status__c, 'Actual');
    }

    @isTest
    static void testValidateNonProformaCommissionDetail() {
        Commission_Detail__c cd = new Commission_Detail__c(Status__c = 'Actual');
        insert cd;

        Test.startTest();
        InvoiceConvertToActualController.Result result = InvoiceConvertToActualController.updateCommissionDetailToActualAndDoCallout(cd.Id);
        Test.stopTest();

        System.assertNotEquals(null, result.responseMsg, 'Response message should be populated');
    }
}