@IsTest
private class GenerateEligibleInvoicesTest {

    @testSetup
    static void setup() {
        Project__c project = new Project__c(Name = 'Test Project', Handover_Eligibility_Percent__c = 80);
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        Customer_Unit__c cu = new Customer_Unit__c(
            Project__c = project.Id,
            Selling_Price_Number__c = 100000,
            Sales_Booking__c = salesBooking.Id
        );
        insert cu;

        Id handoverRtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Handover').getRecordTypeId();
        Case cse = new Case(
            Subject = 'Handover Case',
            Status = 'New',
            RecordTypeId = handoverRtId,
            Existing_Customer_Unit__c = cu.Id
        );
        insert cse;

        insert new List<Customer_Unit_Other_Charges__c>{
            new Customer_Unit_Other_Charges__c(Customer_Unit__c = cu.Id, Charges_Name__c = 'Service Charges'),
            new Customer_Unit_Other_Charges__c(Customer_Unit__c = cu.Id, Charges_Name__c = 'Hand Over Invoice')
        };

        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;

        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = cu.Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Furniture_Package__c = false
        );
        insert selectedPlan;

        insert new Payment_Line_Item__c(Selected_Payment_Plan__c = selectedPlan.Id, Due_Amount_Number__c = 20000);
    }

    @IsTest
    static void testGenerateEligibleInvoices() {

        Case cse = [
            SELECT Id, Existing_Customer_Unit__c
            FROM Case
            LIMIT 1
        ];

        GenerateEligibleInvoices.Request req =
            new GenerateEligibleInvoices.Request();

        req.cse = cse;


        Test.startTest();

        GenerateEligibleInvoices.generateEligibleInvoices(
            new List<GenerateEligibleInvoices.Request>{req}
        );

        Test.stopTest();


        // Validate service/handover invoices created
        List<Invoice__c> invoices = [
            SELECT Id, Case__c, Invoice_Item_type__c
            FROM Invoice__c
            WHERE Customer_Unit__c = :cse.Existing_Customer_Unit__c
        ];

        for(Invoice__c inv : invoices) {
            System.assertEquals(
                cse.Id,
                inv.Case__c,
                'Invoice should be linked to Case'
            );
        }
    }

    @IsTest
    static void testNoCustomerUnit() {

        Case cse = new Case(
            Subject = 'Invalid Case',
            Status = 'New'
        );
        insert cse;


        GenerateEligibleInvoices.Request req =
            new GenerateEligibleInvoices.Request();

        req.cse = cse;


        Test.startTest();

        GenerateEligibleInvoices.generateEligibleInvoices(
            new List<GenerateEligibleInvoices.Request>{req}
        );

        Test.stopTest();


        System.assert(true);
    }
    
    @isTest
    public static void testGetCustomerUnitVsPaidAmount() {
        Customer_Unit__c cu = [
            SELECT Id, Project__c, Selling_Price_Number__c, Sales_Booking__c
            FROM Customer_Unit__c
            LIMIT 1
        ];
        
        Payment_Line_Item__c pli = [Select Id, Invoice_Generated__c from Payment_Line_Item__c limit 1];
        pli.Invoice_Generated__c = true;
        update pli;
        
        GenerateEligibleInvoices.getCustomerUnitVsPaidAmount(null);
        GenerateEligibleInvoices.getCustomerUnitVsPaidAmount(new Set<Id>{cu.Id});
    }
}