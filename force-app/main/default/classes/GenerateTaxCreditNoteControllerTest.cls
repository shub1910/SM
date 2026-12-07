@isTest
public class GenerateTaxCreditNoteControllerTest {
     @isTest
    static void testGenerateInvoiceController() {
        
        Id paRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();       
        Account acc = new Account(
            RecordTypeId = paRtId,
            FirstName = 'Test',
            LastName = 'Person',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Mobile_Number__c = '1234567890',
            Email_Address__c = 'test@example.com',
            Nationality__c = 'United Arab Emirates',
            UAE_Residence__c = true,
            Passport_Number__c = 'PX123456',
            Country_of_Residence__c = 'United Arab Emirates'
        );
        insert acc;
        
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'XYZ123',
            Country__c = 'United Arab Emirates'
        );
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Last_Name__c = 'Test Booking',
            Account__c = acc.Id,
            Project__c = project.Id
        );
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;

        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Open Period June',
        Module__c = 'GL',
        Status__c = 'Open',
        PeriodStartDate__c = Date.today().addDays(-10),
        PeriodEndDate__c = Date.today().addDays(10)
            );
        insert glPeriod;
         Sole_Proprietor__c sp = new Sole_Proprietor__c(Name = 'EY Tech', 
                                         Effective_From_Date__c = Date.valueOf('2026-01-01'),
                                       Effective_To_Date__c = Date.valueOf('2026-12-31'), 
                                       TRN_Number__c = '123456789012345', Is_Active__c = true, 
                                       Account__c = acc.Id);
         insert sp;  
        
        Invoice__c invoice = new Invoice__c(
            QR_Code_Image_URL__c = 'https://example.com/qr',
            Invoice_Category__c = 'Proforma',
            Currency__c = 'USD',
            Sales_Booking__c = salesBooking.Id,
            Customer_Unit__c = customerUnit.Id,
            GL_Date__c = Date.valueOf('2026-06-06')
        );
        insert invoice;
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Credit_Amount_Number__c = 500,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            GL_Date__c = Date.today(),
            Invoice__c = invoice.Id
        );
        insert creditMemo;
       
        
        ApexPages.StandardController sc = new ApexPages.StandardController(creditMemo);

        Test.startTest();
        GenerateTaxCreditNoteController controller = new GenerateTaxCreditNoteController(sc);
        controller.taxHeader = 'Tax Header Test';
        controller.taxHeaderArabic = 'Arabic Tax Header';
        controller.proformaHeaderArabic = 'Proforma Arabic Header';
        controller.staticResourceName = 'Test Static Resource';
        controller.buyer = acc;
        controller.balanceToPay = 500.00;
        controller.totalProAmount = 1000.00;
        controller.dldFees = 50.00;
        controller.adminFee = 25.00;
        controller.buyerMobile='86584794';
        controller.buyerAddress='Dubai';
        controller.buyerEmail='test@yopmail.com';
        controller.buyerName='tast';
        Decimal totalAmt = controller.TotalAmount;
        
        Test.stopTest(); 
    }
}