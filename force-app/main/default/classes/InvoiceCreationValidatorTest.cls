@IsTest
private class InvoiceCreationValidatorTest {

    @testSetup
    static void setup() {

        Project__c project = new Project__c(
            Name = 'Test Project',
            Handover_Eligibility_Percent__c = 80
        );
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

        Case c = new Case(
            Subject = 'Test',
            Status = 'Pending Finance & Collection',
            RecordTypeId = handoverRtId,
            Existing_Customer_Unit__c = cu.Id
        );
        insert c;
    }

    @IsTest
    static void testInvoicesCreated() {

        Customer_Unit__c cu = [
            SELECT Id
            FROM Customer_Unit__c
            LIMIT 1
        ];

        insert new List<Invoice__c>{
            new Invoice__c(
                Customer_Unit__c = cu.Id,
                Invoice_Item_type__c = 'Service Charges'
            ),
            new Invoice__c(
                Customer_Unit__c = cu.Id,
                Invoice_Item_type__c = 'Hand Over Invoice'
            )
        };

        Case c = [
            SELECT Id
            FROM Case
            LIMIT 1
        ];

        InvoiceCreationValidator.Request req =
            new InvoiceCreationValidator.Request();
        req.recId = c.Id;

        Test.startTest();

        List<InvoiceCreationValidator.Response> result =
            InvoiceCreationValidator.validateInvoiceCreation(
                new List<InvoiceCreationValidator.Request>{ req });

        Test.stopTest();

        System.assertEquals(1, result.size());
    }

    @IsTest
    static void testInvoicesMissing() {

        Case c = [
            SELECT Id
            FROM Case
            LIMIT 1
        ];

        InvoiceCreationValidator.Request req =
            new InvoiceCreationValidator.Request();
        req.recId = c.Id;

        Test.startTest();

        List<InvoiceCreationValidator.Response> result =
            InvoiceCreationValidator.validateInvoiceCreation(
                new List<InvoiceCreationValidator.Request>{ req });

        Test.stopTest();

        System.assertEquals(false, result[0].success);
        System.assert(
            result[0].message.contains('Please ensure')
        );
    }

    @IsTest
    static void testInvalidRecordId() {

        Account acc = new Account(Name='Test');
        insert acc;

        InvoiceCreationValidator.Request req =
            new InvoiceCreationValidator.Request();
        req.recId = acc.Id;

        List<InvoiceCreationValidator.Response> result =
            InvoiceCreationValidator.validateInvoiceCreation(
                new List<InvoiceCreationValidator.Request>{ req });

        System.assertEquals(false, result[0].success);
        System.assertEquals(
            'Provided record is not a Case.',
            result[0].message
        );
    }

    @IsTest
    static void testNullRecordId() {

        InvoiceCreationValidator.Request req =
            new InvoiceCreationValidator.Request();

        List<InvoiceCreationValidator.Response> result =
            InvoiceCreationValidator.validateInvoiceCreation(
                new List<InvoiceCreationValidator.Request>{ req });

        System.assertEquals(false, result[0].success);
        System.assertEquals(
            'Record Id is required.',
            result[0].message
        );
    }
}