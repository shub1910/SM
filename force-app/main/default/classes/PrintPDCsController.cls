public class PrintPDCsController {

    public class ReceiptWrapper {
        public Integer serialNumber { get; set; }
        public String paymentMethod { get; set; }
        public String bankName { get; set; }
        public String accountHolder { get; set; }
        public String chequeNo { get; set; }
        public String maturityDate { get; set; }
        public String amount { get; set; }
        public String receiptDate { get; set; }
    }

    public List<ReceiptWrapper> receipts { get; set; }
    public String customerName { get; set; }
    public String SBNumber { get; set; }
    public String CompanyName { get; set; }
    
    public String receiptNo { get; set; }
    public String dateValue { get; set; }
    public String unitNo { get; set; }
    public String receiver { get; set; }
    public String projectName { get; set; }
    public String contactNo { get; set; }
    public String QRCode { get; set; }
    public PDC__c pdcRecords { get; set; }
    public PrintPDCsController() {
            String idsParam = ApexPages.currentPage().getParameters().get('recordIds');
        	List<Id> recordIds = idsParam != null ? (List<Id>)JSON.deserialize(idsParam, List<Id>.class) : new List<Id>();

        List<PDC__c> records = [
            SELECT Name, Bank_Name__c, Customer_Bank_Name__c, Cheque__c, Cheque_Date__c, 
            Cheque_Amount__c, Customer_Unit__r.Account__r.Name,
            Customer_Unit__r.Name, Receipt__r.Name, Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, Customer_Unit__r.Sales_Booking__r.Project__r.Name,Customer_Unit__r.Sales_Booking__r.Name,
            Receipt__r.Sales_Booking__r.Project__r.Name, Receipt__r.Project_Name__c, Customer_Unit__r.Account__r.Mobile_Number__c, Receipt__r.Receipt_Date__c,
            Receipt__r.Customer_Name__c,Third_Party_Customer_Name__c,QR_Code_Image_URL__c
            FROM PDC__c
            WHERE Id IN :recordIds
            ORDER BY Cheque_Date__c
        ];
        pdcRecords = records[0];
        if (!records.isEmpty()) {
            PDC__c first = records[0];
            customerName = first.Customer_Unit__r.Account__r.Name;
            SBNumber = first.Customer_Unit__r.Sales_Booking__r.Name;
            unitNo = first.Customer_Unit__r.Name;
            dateValue = String.valueOf(Date.today());
            receiptNo = first.Receipt__r.Name;
            receiver = '';
            QRCode = first.QR_Code_Image_URL__c;
            system.debug('QRCode>>>'+QRCode );
            CompanyName = first.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
            projectName = first.Customer_Unit__r?.Sales_Booking__r?.Project__r?.Name != null ? first.Customer_Unit__r.Sales_Booking__r.Project__r.Name :
                     first.Receipt__r?.Sales_Booking__r?.Project__r?.Name;
            contactNo = first.Customer_Unit__r?.Account__r?.Mobile_Number__c;
        }

        Integer counter = 1;
        receipts = new List<ReceiptWrapper>();
        for (PDC__c rec : records) {
            
            ReceiptWrapper wrap = new ReceiptWrapper();
            wrap.serialNumber = counter++;
            wrap.paymentMethod = 'PDC Receipt';
            wrap.bankName = rec.Customer_Bank_Name__c;
            //wrap.accountHolder = rec.Customer_Unit__r.Account__r.Name;
            wrap.accountHolder = rec.Third_Party_Customer_Name__c != null ? rec.Third_Party_Customer_Name__c : rec.Receipt__r.Customer_Name__c;
            wrap.chequeNo = rec.Cheque__c;
            wrap.maturityDate = rec.Cheque_Date__c != null ? String.valueOf(rec.Cheque_Date__c.format()) : '';
            wrap.amount = rec.Cheque_Amount__c != null ? String.valueOf(rec.Cheque_Amount__c.setScale(2)) : '';
            wrap.receiptDate = rec.Receipt__r.Receipt_Date__c != null ? String.valueOf(rec.Receipt__r.Receipt_Date__c.format()) : '';
            receipts.add(wrap);
        }
    }
    public String getTotalAmount() {
        Decimal total = 0;
        for (ReceiptWrapper r : receipts) {
            if (String.isNotBlank(r.amount)) {
                total += Decimal.valueOf(r.amount);
            }
        }
        return String.valueOf(total.setScale(2));
    }
}