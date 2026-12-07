public without sharing class PDCQrController {
    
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
    
    //public decimal totalAmount { get; set; }    
    
    public list<PDC__c> pdcList { get; set; }
    
    public String qrCodeUrl { get; set; }
    public String isBounced { get; set; }
    public String pdcName { get; set; } 
    public String accountName { get; set; }
    public String bankName { get; set; }
    public String customerBankName { get; set; }
    public String chequeNumber { get; set; }
    
    public String projectName { get; set; }
    public String salesBookingNumber { get; set; }
    public String remarks { get; set; }
    
    public String inlineLogo { get; set; }
    public Date Today { get { return Date.today(); } }
    List<String> excludePrintPDCStatusList = AppSetting__mdt.getInstance('PDC_ACK_Excluded_Statuses').Long_Text_Area_Value__c.split(',');
    
    public PDCQrController(ApexPages.StandardController controller) {
        
        /* Load Logo */
        Blob logoBlob = [
            SELECT Body 
            FROM StaticResource 
            WHERE Name = 'SamanaReceiptLogo'
        ].Body;
        
        inlineLogo = 'data:image/png;base64,' + EncodingUtil.base64Encode(logoBlob);
        
        
        String PDC_QR_Print_Batch = ApexPages.currentPage().getParameters().get('batchNumber');
        system.debug('PDC_QR_Print_Batch--'+PDC_QR_Print_Batch);
        
        
        /* Fetch PDC */
        pdcList = [SELECT Name, Bank_Name__c, Customer_Bank_Name__c, Cheque__c, Cheque_Date__c, 
                    Cheque_Amount__c, Customer_Unit__r.Account__r.Name,
                    Customer_Unit__r.Name, Receipt__r.Name, Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, Customer_Unit__r.Sales_Booking__r.Project__r.Name,Customer_Unit__r.Sales_Booking__r.Name,
                    Receipt__r.Sales_Booking__r.Project__r.Name, Receipt__r.Project_Name__c, Customer_Unit__r.Account__r.Mobile_Number__c, Receipt__r.Receipt_Date__c,
                    Receipt__r.Customer_Name__c,Third_Party_Customer_Name__c,QR_Code_Image_URL__c
            FROM PDC__c
            WHERE PDC_QR_Print_Batch__c = :PDC_QR_Print_Batch
            AND Inventory_cheque_status__c NOT IN:excludePrintPDCStatusList 
            ORDER BY Cheque_Date__c
        ];
        //totalAmount = 0;
        receipts = new List<ReceiptWrapper>();
        Integer counter = 1;
        //totalAmount = 0;
        for(pdc__c pdc: pdcList){
            ReceiptWrapper wrap = new ReceiptWrapper();
            wrap.serialNumber = counter++;
            wrap.paymentMethod = 'PDC Receipt';
            wrap.bankName = pdc.Customer_Bank_Name__c;
            //wrap.accountHolder = rec.Customer_Unit__r.Account__r.Name;
            wrap.accountHolder = pdc.Third_Party_Customer_Name__c != null ? pdc.Third_Party_Customer_Name__c : pdc.Receipt__r.Customer_Name__c;
            wrap.chequeNo = pdc.Cheque__c;
            wrap.maturityDate = pdc.Cheque_Date__c != null ? String.valueOf(pdc.Cheque_Date__c.format()) : '';
            wrap.amount = pdc.Cheque_Amount__c != null ? String.valueOf(pdc.Cheque_Amount__c.setScale(2)) : '';
            //totalAmount = totalAmount + pdc.Cheque_Amount__c.setScale(2);
            wrap.receiptDate = pdc.Receipt__r.Receipt_Date__c != null ? String.valueOf(pdc.Receipt__r.Receipt_Date__c.format()) : '';
            receipts.add(wrap);
        }
        system.debug('pdc--'+receipts);        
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