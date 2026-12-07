@isTest
public class PaymentLineItemTriggerHandlerTest {
    @TestSetup
    static void setupTestData() {
        // Open GL period so invoices can be created with today's / upcoming GL dates
        insert new GL_Period_Master__c(
            Name = 'Test Open GL',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-60),
            PeriodEndDate__c = Date.today().addDays(60)
        );

        // Create test Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'OMR'
        );
        insert project;
        
        // Create Transaction Type
        Transaction_Type__c transType = new Transaction_Type__c(
            Project__c = project.Id,
            Usage_Type__c = 'Residential',
            VAT_Rate__c = 5,
            Billing_Line__c = 'Installment'
        );
        insert transType;
        
        // Create Inventory
        Inventory__c inventory = new Inventory__c(
            Project__c = project.Id,
            Usage_Type__c = 'Residential'
        );
        insert inventory;
        
        //Create Salebooking
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Project__c = project.Id,
            Inventory__c = inventory.Id,
            Down_payment_amount__c = 1000,
            Sales_Booking__c = sb.Id
        );
        insert customerUnit;
        
        // Create Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan'
        );
        insert paymentPlan;
        
        // Create Selected Payment Plan
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Plan__c = paymentPlan.Id,Is_Active__c = true
        );
        insert selectedPaymentPlan;
        
        // Create Payment Schedule
        Payment_Schedule__c paymentSchedule = new Payment_Schedule__c(
            Payment_Plan__c = paymentPlan.Id,
            Installment__c = 'DP',
            Forecast_Payment_Date__c = System.today().addDays(30)
        );
        insert paymentSchedule;
    }
    
    @isTest
    static void testBeforeInsertEvent() {
        Selected_Payment_Plan__c spp = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            VAT__c = 5
        );
        
        Test.startTest();
        insert pli;
        Test.stopTest();
        
        Payment_Line_Item__c insertedPLI = [SELECT Id, VAT__c, Forecast_Payment_Date__c 
                                          FROM Payment_Line_Item__c 
                                          WHERE Id = :pli.Id];
        
        
    }
    
    @isTest
    static void testAfterInsertEvent() {
        Selected_Payment_Plan__c spp = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'DP',
            Due_Amount_Number__c = 1000
        );
        
        Test.startTest();
        insert pli;
        Test.stopTest();
        
        Customer_Unit__c updatedCU = [SELECT Id, Down_payment_amount__c, Down_Payment_Amount_without_VAT__c 
                                    FROM Customer_Unit__c 
                                    WHERE Id IN (SELECT Customer_Unit__c FROM Selected_Payment_Plan__c WHERE Id = :spp.Id)];
        
       
        delete pli;
    }
    
    @isTest
    static void testAfterUpdateEvent() {
        Selected_Payment_Plan__c spp = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        
        // Create Aggregated Payment Line Item
        Aggregated_Payment_Line_Item__c agpl = new Aggregated_Payment_Line_Item__c(
            Invoice_Generated__c = false
        );
        insert agpl;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'DP',
            Due_Amount_Number__c = 1000,
            Aggregated_Payment_Line_Item__c = agpl.Id,
            Invoice_Generated__c = false
        );
        insert pli;
        
        Test.startTest();
        pli.Invoice_Generated__c = true;
        update pli;
        Test.stopTest();
        
        Aggregated_Payment_Line_Item__c updatedAgpl = [SELECT Id, Invoice_Generated__c 
                                                      FROM Aggregated_Payment_Line_Item__c 
                                                      WHERE Id = :agpl.Id];
        
       
    }
    @isTest
    static void testCreatePorformaInvoiceForPaymentTerms() {
        Selected_Payment_Plan__c spp = [SELECT Id, Customer_Unit__c, Sales_Booking__c, 
                                      Customer_Unit__r.Sales_Booking__c, 
                                      Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c 
                                      FROM Selected_Payment_Plan__c LIMIT 1];
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'DP',
            Due_Amount_Number__c = 1000,
            Payment_Date__c = System.today().addDays(30),
            VAT__c = 5,
            Percent__c = 10
        );
        insert pli;

        pli = queryPaymentTerm(pli.Id);

        Map<Id, Decimal> paymentTermIdTotalDueAmountMap = new Map<Id, Decimal>();
        paymentTermIdTotalDueAmountMap.put(pli.Id, 0);

        Test.startTest();
        Set<Id> successIds = PaymentLineItemTriggerHandler.createPorformaInvoiceForPaymentTerms(
            new List<Payment_Line_Item__c>{pli},
            false,
            paymentTermIdTotalDueAmountMap,
            false
        );
        Test.stopTest();

        System.assert(successIds.contains(pli.Id), 'Payment term should be processed successfully');
        List<Invoice__c> createdInvoices = [SELECT Id, Invoice_Category__c FROM Invoice__c WHERE Payment_Term__c = :pli.Id];
        System.assertEquals(1, createdInvoices.size(), 'Should have created one invoice');
        System.assertEquals('Proforma', createdInvoices[0].Invoice_Category__c);
        System.assertEquals(1, [SELECT COUNT() FROM Invoice_Item__c WHERE Invoice__c = :createdInvoices[0].Id], 'Should have created one invoice item');
        System.assertEquals(true, [SELECT isProformaInvoiceGenerated__c FROM Payment_Line_Item__c WHERE Id = :pli.Id].isProformaInvoiceGenerated__c);
    }

    @isTest
    static void testCreateActualInvoiceForPaymentTerms() {
        Selected_Payment_Plan__c spp = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'I001',
            Due_Amount_Number__c = 2000,
            Payment_Date__c = System.today().addDays(-5),
            VAT__c = 5,
            Percent__c = 20
        );
        insert pli;
        pli = queryPaymentTerm(pli.Id);

        Test.startTest();
        Set<Id> successIds = PaymentLineItemTriggerHandler.createPorformaInvoiceForPaymentTerms(
            new List<Payment_Line_Item__c>{pli}, true, new Map<Id, Decimal>{ pli.Id => 500 }, true);
        Test.stopTest();

        System.assert(successIds.contains(pli.Id), 'Payment term should be processed successfully');
        System.assertEquals('Actual', [SELECT Invoice_Category__c FROM Invoice__c WHERE Payment_Term__c = :pli.Id LIMIT 1].Invoice_Category__c);
        System.assertEquals(true, [SELECT Invoice_Generated__c FROM Payment_Line_Item__c WHERE Id = :pli.Id].Invoice_Generated__c);
    }

    // Query a payment term with every field createPorformaInvoiceForPaymentTerms reads
    static Payment_Line_Item__c queryPaymentTerm(Id pliId) {
        return [SELECT Id, Selected_Payment_Plan__c, Selected_Payment_Plan__r.Sales_Booking__c,
                Selected_Payment_Plan__r.Customer_Unit__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,
                Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,
                Selected_Payment_Plan__r.Sales_Booking__r.Project__c,
                Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c,
                Installment__c, Payment_Date__c, VAT__c, VAT_Rate__c, Final_Amount__c, Balance_to_Pay__c,
                Due_Amount_Number__c, Payment_Milestone_Name__c
                FROM Payment_Line_Item__c WHERE Id = :pliId];
    }
    @isTest
    static void testUpdatePorformaToActualCategory() {
        Selected_Payment_Plan__c spp = [SELECT Id, Customer_Unit__c FROM Selected_Payment_Plan__c LIMIT 1];
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'DP',
            Due_Amount_Number__c = 1000,
            Payment_Date__c = System.today()
        );
        insert pli;
        
        Invoice__c inv = new Invoice__c(
            Payment_Term__c = pli.Id,
            Invoice_Category__c = 'Proforma',
            Validated__c = false,
            Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id
        );
        insert inv;
        
        Test.startTest();
        Set<Id> successIds = PaymentLineItemTriggerHandler.updatePorformaToActualCategory(new Set<Id>{inv.Id});
        Test.stopTest();
        
       // System.assert(!successIds.isEmpty(), 'Should have successfully updated invoice');
        
        Invoice__c updatedInv = [SELECT Id, Invoice_Category__c, Validated__c FROM Invoice__c WHERE Id = :inv.Id];
       
    }
}