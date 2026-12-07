public class PrintInvoiceController {
    public string recordId {get; set;}
    public string pageURL {get; set;}
    public Invoice__c invoiceRec { get; set; }
    public string country {get; set;}
	public PrintInvoiceController(ApexPages.StandardController controller) 
    {
        this.recordId = controller.getRecord().Id;
        //this.pageURL = '/apex/proformaInvoice?id='+controller.getRecord().Id;
         System.debug('this.recordId : '+this.recordId);
        System.debug('this.pageURL : '+this.pageURL);
        System.debug('this.controller.getRecord().Id : '+controller.getRecord().Id);
        invoiceRec = [SELECT Id,Sales_Booking__r.Project__r.Country__c FROM Invoice__c
                      WHERE Id =: recordId LIMIT 1];
        country = invoiceRec.Sales_Booking__r.Project__r.Country__c;

    }
    
    // Method to generate and return the PDF content
    public void generatePDF() {
        System.debug('Here in generatepdf');
        System.debug('generatepdf :: this.recordId : '+this.recordId);
        List<Id> invoiceIds = new List<Id>();
        
        invoiceIds.add(this.recordId);
        // InvoiceTriggerHandler.createDocument(invoiceIds);
    }

}