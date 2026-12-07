public with sharing class InvoicePDFController {
    
    public Commission_Detail__c cd { get; set; }
    public Agency__c agency { get; set; }
    
    public Boolean isTaxInvoice { get; set; }
    
    public String unitNo { get; set; }
    public String project { get; set; }
    
    public Decimal unitPrice { get; set; }
    public Decimal commissionPercent { get; set; }
    public Decimal commissionAmount { get; set; }
    
    public Decimal vatAmount { get; set; }
    public String vatPercent { get; set; }
    public Decimal totalAmount { get; set; }
    
    public String samanaName { get; set; }
    public String samanaTRN { get; set; }
    public String samanaAddress { get; set; }
    
    public String brokerName { get; set; }
    public String brokerTRN { get; set; }
    public String brokerAddress { get; set; }
    
    public String bankName { get; set; }
    public String accountName { get; set; }
    public String iban { get; set; }
    public String swiftCode { get; set; }
    public String invoiceDate { get; set; }
    public String invoiceNo { get; set; }
    
    public InvoicePDFController() {
        
        Id cdId = ApexPages.currentPage().getParameters().get('id');
        invoiceNo = ApexPages.currentPage().getParameters().get('invoiceNo');
        
        cd = [
            SELECT 
                Name,
                Invoice_Created_Date_Time__c,VAT_Amount__c, Selling_Price__c, 
                Broker_Commission_Amount_Formula__c, VAT_Percentage__c, Total_Broker_Commission_Amount__c,
                Customer_Unit__r.Name,
                Customer_Unit__r.Project__r.Operating_Unit__r.Name,
                Customer_Unit__r.Project__r.Operating_Unit__r.TRN__c, 
                Customer_Unit__r.Project__r.Operating_Unit__r.Address__c,  
                Sales_Booking__r.Name,
                Sales_Booking__r.Selling_Price__c,
            	Sales_Booking__r.Project__r.Name,
                Broker_Commission_Percent__c,
                Commission_Amount__c,
                Agency__r.Name,
                Agency__r.TRN__c,
                Agency__r.Have_TRN__c,
                Agency__r.Address_With_Country__c,
                Agency__r.Bank_Name__c,
                Agency__r.Bank_Account_Name__c,
                Agency__r.IBAN_Number__c,
                Agency__r.Bank_Branch_Name__c,
                Agency__r.Swift_Code__c,
                Agency__r.Beneficiary_Name__c
            FROM Commission_Detail__c
            WHERE Id =:cdId
        ];
        
        agency = cd.Agency__r;
        
        isTaxInvoice = false;	
        
        if (
            agency != null &&
            agency.Have_TRN__c == 'Yes' &&
            String.isNotBlank(agency.TRN__c) &&
            agency.TRN__c.endsWith('0003')
        ) {
            isTaxInvoice = true;
        }
        
        unitNo = cd.Customer_Unit__r != null
            ? cd.Customer_Unit__r.Name
            : '';
        
        project = cd.Sales_Booking__r?.Project__r?.Name != null ? 
            cd.Sales_Booking__r.Project__r.Name : '';
        
        unitPrice = cd.Selling_Price__c;
        
        commissionPercent = cd.Broker_Commission_Percent__c != null ? 
            cd.Broker_Commission_Percent__c.setScale(2)
            : 0;
        commissionAmount = cd.Broker_Commission_Amount_Formula__c;
        
        vatAmount = isTaxInvoice ? cd.VAT_Amount__c : 0;
        vatPercent = isTaxInvoice ? cd.VAT_Percentage__c : '0';
        totalAmount = isTaxInvoice ? cd.Total_Broker_Commission_Amount__c : cd.Broker_Commission_Amount_Formula__c;
        
        if (cd.Customer_Unit__r != null &&
            cd.Customer_Unit__r.Project__r != null) {
                samanaName = cd.Customer_Unit__r.Project__r?.Operating_Unit__r?.Name;
                samanaTRN  = cd.Customer_Unit__r.Project__r?.Operating_Unit__r?.TRN__c;
                samanaAddress = CD.Customer_Unit__r?.Project__r?.Operating_Unit__r?.Address__c;
                
            } else {
                samanaName = '';
                samanaTRN = '';
                samanaAddress = '';
            }
        
        invoiceDate = Date.Today().format();
        brokerName = agency != null ? agency.Name : '';
        brokerTRN = agency != null ? agency.TRN__c : '';
        brokerAddress = agency != null ? agency.Address_With_Country__c : '';
        
       	bankName = agency != null ? agency.Bank_Name__c : '';
        accountName = agency != null ? agency.Beneficiary_Name__c : '';
        iban = agency != null ? agency.IBAN_Number__c : '';
        swiftCode = agency != null ? agency.Swift_Code__c : '';


 	 	/*bankName = isTaxInvoice ?  'EMIRATES NBD' : 'ANZ Bank';
        accountName = isTaxInvoice ?  'TRINITY REAL ESTATE LLC' : '04PROPERTY GROUP PTY LTD';
        iban =  isTaxInvoice ?  'AE220260001015868260601' : '013257427133742';
        swiftCode = isTaxInvoice ?  'EBILAEAD' : '';*/
    }
}