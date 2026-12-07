public class PrintReceiptButtonController {
    public string recordId {get; set;}
    public PrintReceiptButtonController(ApexPages.StandardController controller) 
    {
        this.recordId = controller.getRecord().Id;
    }
    
    // Method to generate and return the PDF content
    public void generatePDF() {
        List<Id> receiptIdList = new List<Id>();
        receiptIdList.add(this.recordId);
        // ReceiptTriggerHandler.CreateDocument(receiptIdList);
    }
}