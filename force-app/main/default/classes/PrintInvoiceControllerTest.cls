@isTest
public class PrintInvoiceControllerTest {
	@isTest
    static void testConstructorAndGeneratePDF() {
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
        insert salesBooking;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = salesBooking.id);
        insert customerUnit;
        
        Invoice__c invoice = new Invoice__c(Sales_Booking__c = salesBooking.Id, Customer_Unit__c = customerUnit.Id);
        insert invoice;
        
        Test.startTest();
        ApexPages.StandardController controller = new ApexPages.StandardController(invoice);
        
        PrintInvoiceController printInvoiceController = new PrintInvoiceController(controller);
        
        System.assertEquals(invoice.Id, printInvoiceController.recordId, 'The recordId should be set correctly.');
        
        printInvoiceController.generatePDF();
        
        Test.stopTest();
    }
}