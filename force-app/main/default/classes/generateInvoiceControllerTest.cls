@isTest
public class generateInvoiceControllerTest {
	 @isTest
    static void testGenerateInvoiceController() {
        GL_Period_Master__c gpm = new GL_Period_Master__c(Status__c='Open', Module__c='GL', PeriodStartDate__c = Datetime.valueOf('2026-01-01 00:00:00'), PeriodEndDate__c = Datetime.valueOf('2026-12-31 00:00:00'));
        insert gpm;
        
        Id paRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
    
    	Account acc = new Account(RecordTypeId = paRtId, FirstName = 'John', LastName = 'Doe');
    	insert acc;
        
        Sole_Proprietor__c sp = new Sole_Proprietor__c(Name = 'EY Tech', Effective_From_Date__c = Date.valueOf('2026-01-01'),
                               				Effective_To_Date__c = Date.valueOf('2026-12-31'), TRN_Number__c = '123456789012345', Is_Active__c = true, Account__c = acc.Id);
		insert sp;	
        
        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id);
        insert sb;
        
         Project__c project = new Project__c();
        insert project;
       
        sb.Project__c = project.Id;
        update sb;
        Customer_Unit__c customer = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert customer;
        Transaction_Type__c transactionType = new Transaction_Type__c(
            Transaction_Category__c = 'Invoice',
            Oracle_Transaction_Type_Name__c = 'Admin fee Invoice'
        );
        insert transactionType;

        // Create test data
        Invoice__c invoice = new Invoice__c(
            QR_Code_Image_URL__c = 'https://example.com/qr',
            Invoice_Category__c = 'Proforma',
            Currency__c = 'USD',
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = customer.Id,
            GL_Date__c = Date.valueOf('2026-06-06'),
            Transaction_Type__c = transactionType.Id
         /*   Sales_Booking__r = new Sales_Booking__c(
                Project__r = new Project__c(
                    Country__c = 'Test Country',
                    Project_Code__c = 'TEST123'
                )
            )*/
        );
        insert invoice;
        
                   System.debug('Hi '+[select Id, GL_Date__c from Invoice__c where Id =:invoice.Id limit 1].GL_Date__c);
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Description__c = 'Test Item',
            Due_Amount_Number__c = 100.00,
            VAT__c = 5.00
        );
        insert invoiceItem;
       Buyer__c buyerRec = new Buyer__c(
        Sales_Booking__c = sb.Id,
        Primary_Party__c = true,
        Name = 'Primary Buyer',
        Address_Line_1__c = 'Dubai Marina',
        Email__c = 'primary.buyer@example.com',
        Mobile__c = '971501234567'
           );
        insert buyerRec;
        
        
        ApexPages.StandardController sc = new ApexPages.StandardController(invoice);

        Test.startTest();
        generateInvoiceController controller = new generateInvoiceController(sc);
        controller.taxHeader = 'Tax Header Test';
        controller.taxHeaderArabic = 'Arabic Tax Header';
        controller.proformaHeaderArabic = 'Proforma Arabic Header';
        controller.staticResourceName = 'Test Static Resource';
        controller.buyer = buyerRec;
        controller.balanceToPay = 500.00;
        controller.totalProAmount = 1000.00;
        controller.dldFees = 50.00;
        controller.adminFee = 25.00;
        Decimal totalAmt = controller.TotalAmount;
        
        Test.stopTest();

        System.assert(controller.TotalAmount == 105.00, 'Total amount should be calculated correctly.');
        System.assert(controller.invoiceItemList.size() == 1, 'Invoice items list should have one item.');
        System.assert(controller.paymentTermExists == false, 'Payment term exists should be false.');
        System.assert(controller.invoiceCategory == 'Proforma', 'Invoice category should be set correctly.');
        System.assertEquals('EY Tech', controller.buyerName, 'Active sole proprietor should override buyer name.');
        System.assertEquals('Dubai Marina', controller.buyerAddress, 'Primary buyer should override buyer address.');
        System.assertEquals('primary.buyer@example.com', controller.buyerEmail, 'Primary buyer should override buyer email.');
        System.assertEquals('971501234567', controller.buyerMobile, 'Primary buyer should override buyer mobile.');
        System.assertEquals(true, controller.hasStandardVat, 'Standard VAT transaction type should be detected.');
    }

    @isTest
    static void testGenerateInvoiceControllerForAdvanceInvoice() {
        GL_Period_Master__c gpm = new GL_Period_Master__c(Status__c='Open', Module__c='GL', PeriodStartDate__c = Datetime.valueOf('2026-01-01 00:00:00'), PeriodEndDate__c = Datetime.valueOf('2026-12-31 00:00:00'));
        insert gpm;

        Account acc = new Account(Name = 'Business Buyer', TRN__c = '123456789012345');
        insert acc;

        Project__c project = new Project__c();
        insert project;

        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id, Project__c = project.Id);
        insert sb;

        Customer_Unit__c customer = new Customer_Unit__c(Sales_Booking__c = sb.Id, Account__c = acc.Id);
        insert customer;

        Transaction_Type__c transactionType = new Transaction_Type__c(
            Transaction_Category__c = 'Invoice',
            Oracle_Transaction_Type_Name__c = 'Oqood Invoice'
        );
        insert transactionType;

        Invoice__c invoice = new Invoice__c(
            Invoice_Category__c = 'Advance',
            Currency__c = 'USD',
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = customer.Id,
            GL_Date__c = Date.valueOf('2026-06-06'),
            Billing_Date__c = Date.valueOf('2026-06-06'),
            Transaction_Type__c = transactionType.Id
        );
        insert invoice;

        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Description__c = 'Advance Item',
            Item_Type__c = 'Service Charges',
            Due_Amount_Number__c = 200.00,
            VAT__c = 0.00
        );
        insert invoiceItem;

        ApexPages.StandardController sc = new ApexPages.StandardController(invoice);

        Test.startTest();
        generateInvoiceController controller = new generateInvoiceController(sc);
        Test.stopTest();

        System.assertEquals('Advance', controller.invoiceCategory, 'Invoice category should be Advance.');
        System.assertEquals('Tax Invoice - Advance', controller.taxHeader, 'Advance tax header should be set.');
        System.assertEquals(1, controller.invoiceItemList.size(), 'Invoice items list should have one item.');
        System.assertEquals(true, controller.isServiceChargeItem, 'Service charge item should be detected.');
        System.assertEquals(0, controller.vatRate, 'VAT rate should be read from invoice item.');
    }

}
