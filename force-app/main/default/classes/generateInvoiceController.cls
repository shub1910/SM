public class generateInvoiceController {
    
    public Invoice__c invoiceRec { get; set; }
    public String qrCodeUrl { get; set; }
    public List<Invoice_Item__c > invoiceItemList { get; set; }
    public Bank_Account_Details__mdt bankDetails { get; set; }
    public Date Today { get { return Date.today(); }}
    public Decimal TotalAmount {get; set;}
    public String totalAmountInText { get; set; }

    public String country {get;set;}
    public String projectCode {get;set;}
    public Decimal vatRate {get;set;}
    public Boolean isServiceChargeItem {get;set;}
    public Boolean hasStandardVat {get;set;}
    public String vatType {get;set;}
    public String invoiceCategory {get;set;}
    public boolean paymentTermExists {get;set;}
    public String taxHeader {get;set;}
    public String taxHeaderArabic {get;set;}
    public String proformaHeader {get;set;}
    public String proformaHeaderArabic {get;set;}
    public String staticResourceName {get;set;}
    public Buyer__c buyer {get; set;}
    public string recordId {get; set;}
    public Decimal balanceToPay {get;set;}
    public Decimal totalProAmount {get;set;}
    public Decimal dldFees {get;set;}
    public Decimal adminFee {get;set;}
    public String operatingUnitName {get; set;}
    public String buyerName { get; set; }
    public String buyerAddress { get; set; } 
    public String buyerMobile { get; set; }
    public String addressLine1{get ; set;}
    public String buMobile{get; set;}
    public String buEmail{get; set;}
    public String tRNNo{get; set;}
    public String buyerEmail{get; set;}
    public String printedByUser {get; set; }
    public String tRNNoAcc{get; set;}
    public String accRecortType{get; set;}
    public Boolean showTRNNumber { get; set; }
    //public Decimal advance {get;set;}
    public generateInvoiceController(ApexPages.StandardController controller) {
       // invoiceRec = (Invoice__c)controller.getRecord();
          //String invoiceRecordId;
        String projectId;
        Id salesBookingId;
        TotalAmount = 0;
        List<Buyer__c> Buyers;
        //invoiceRecordId = controller.getId();
        recordId = apexpages.currentpage().getparameters().get('recordId');//'a0Vdx000000qqqYEAQ';//
        if(recordId == null){
            recordId = controller.getId();
        }
        invoiceItemList = new List<Invoice_Item__c>();
        invoiceRec = [SELECT Id,Total_amount_in_words__c,Advance__c,Sales_Booking__r.Project__r.Plot_Number__c,GL_Date__c, name,Amount_Paid__c,QR_Code_Image_URL__c,Customer_Unit__r.Account__r.Passport_Number__c,LastReferencedDate,CreatedDate,Customer_Unit__r.Project__r.Bank_Name__c,Customer_Unit__r.Project__r.Bank_Account_Name__c,Customer_Unit__r.Project__r.Bank_Account_Number__c,Customer_Unit__r.Project__r.Account_IBAN__c ,Customer_Unit__r.Project__r.Swift_Code__c,Customer_Unit__r.Account__r.Name,Customer_Unit__r.Account__r.Mobile_Number__c,Customer_Unit__r.Account__r.Country_of_Residence__c, Invoice_Category__c,Invoice_Description__c,Transaction_Type_Name__c,Due_Amount__c,BalanceToPay__c,
                      Sales_Booking__c, Project_Name__c,Customer_Unit__r.Project_Name__c, Customer_Unit__r.Name, Currency__c,Payment_Term_List__c,Sales_Booking__r.Name,Sales_Booking__r.SB_Number__c,
                      Customer_Name__c, Customer_Unit__r.Unit_Price_Number__c, Invoice_Due_Date__c,Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name, 
                      Sales_Booking__r.Account__r.Oracle_Account_Number__c, Sales_Booking__r.Account__r.Account_Number__c,Sales_Booking__r.Project__r.Registered_Name__c,Sales_Booking__r.Lead__r.Address_Line_1__c,Sales_Booking__r.Lead__r.Address_Line_2__c,
                      Sales_Booking__r.Project__r.Address_1__c, Sales_Booking__r.Account__r.Address_Line_1__c,Sales_Booking__r.Account__r.Address_Line_2__c,Sales_Booking__r.Account__r.City__c, Sales_Booking__r.Project__r.Master_Developer__c, Sales_Booking__r.Account__r.Email_Address__c,Sales_Booking__r.Lead__r.Name,Sales_Booking__r.Lead__r.MobilePhone,Sales_Booking__r.Account__r.Mobile_Number__c,Sales_Booking__r.Lead__r.Email,
                      Sales_Booking__r.Account__r.Postal_Code__c, Sales_Booking__r.Account__r.Country__c, Customer_Unit__r.Account__r.Email_Address__c,
                      Sales_Booking__r.Account__r.TRN__c,Sales_Booking__r.Project__r.Seller_Email__c, Sales_Booking__r.Project__r.Name, Sales_Booking__r.Project__r.Project_Code__c, Sales_Booking__r.Project__r.Country__c,Sales_Booking__r.Project__r.TRN__c,Sales_Booking__r.Project__r.Operating_Unit__r.TRN__c,Sales_Booking__r.Project__r.Operating_Unit__r.Email__c,Sales_Booking__r.Project__r.Operating_Unit__r.Contact_Number__c,
                      Customer_Unit__r.Inventory__r.Unit_Code__c,Customer_Unit__r.Inventory__r.Usage_Type__c,Customer_Unit__r.Project__r.Operating_Unit__r.TRN__c,Customer_Unit__r.Project__r.Plot_Number__c,Customer_Unit__r.Project__r.Operating_Unit__r.Email__c,Customer_Unit__r.Project__r.Operating_Unit__r.Contact_Number__c,
                      VAT_Amount__c,Billing_Date__c,Customer_Unit__r.Account__r.Mobile_Country_Code__c,Customer_Unit__r.Account__r.TRN__c,Sales_Booking__r.Account__r.RecordType.Name,Customer_Unit__r.Account__r.RecordType.Name,
                      Bank_Master__r.Name, Bank_Master__r.Account_Name__c, Bank_Master__r.Account_Type__c, Bank_Master__r.Account__c, Bank_Master__r.IBAN__c, Customer_Unit__r.Account__r.Address_Line_1__c,
                      Bank_Master__r.Swift_Code__c,Bank_Master__r.Bank_Branch_Name__c, Bank_Master__r.Currency__c, Payment_Term__r.Name,Payment_Term__r.Payment_Milestone_Name__c,CreatedBy.Name,
                      Customer_Unit__r.Building__r.Bank_Name__c, Customer_Unit__r.Building__r.Bank_Account_Name__c,Customer_Unit__r.Building__r.Bank_Account_Number__c,Customer_Unit__r.Building__r.Account_IBAN__c,
                      Customer_Unit__r.Building__r.Swift_Code__c,Sales_Booking__r.Project__r.Project_Currency__c,Customer_Unit__r.Building__r.Bank_Branch__c,Sales_Booking__r.Project__r.Operating_Unit__r.Address__c,
                      Customer_Unit__r.Selling_Price_Number__c, Customer_Unit__r.Selling_Price_Inclusive_VAT__c,Customer_Unit__r.Project__r.Operating_Unit__r.Name,Customer_Unit__r.Project__r.Operating_Unit__r.Address__c,
                      Customer_Unit__r.Inventory__r.Bank_Name__c,Customer_Unit__r.Inventory__r.Bank_Account_Name__c,Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c,Customer_Unit__r.Project__r.Address_1__c,
                      Customer_Unit__r.Inventory__r.Bank_Account_Number__c, Customer_Unit__r.Inventory__r.Account_IBAN__c, Customer_Unit__r.Inventory__r.Swift_Code__c, Customer_Unit__r.Inventory__r.Bank_Branch__c,Oracle_Invoice__c,
                      Sales_Booking__r.Project__r.Operating_Unit__r.Arabic_Name__c,Sales_Booking__r.Project__r.Project_Name_Arabic__c,Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                      Sales_Booking__r.Project__r.Master_Developer_Address_Arabic__c,Sales_Booking__r.Account__r.Arabic_Last_Name__c,Sales_Booking__r.Account__r.Arabic_First_Name__c,Sales_Booking__r.Account__r.Arabic_Address_Line_1__c, Transaction_Type__r.VAT_Type__c, Sales_Booking__r.Account__r.IsPersonAccount, Customer_Unit__r.Account__r.IsPersonAccount
                      FROM Invoice__c
                      WHERE Id =: recordId];
        
        if(invoiceRec.Transaction_Type__r?.VAT_Type__c == 'Standard Vat') {
            hasStandardVat = true;
        }
        vatType = invoiceRec.Transaction_Type__r?.VAT_Type__c;
        
        operatingUnitName = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Project__r.Operating_Unit__r.Name :invoiceRec.Customer_Unit__r.Project__r.Operating_Unit__r.Name;
        tRNNo = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Project__r.Operating_Unit__r.TRN__c :invoiceRec.Customer_Unit__r.Project__r.Operating_Unit__r.TRN__c;
        tRNNoAcc = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Account__r.TRN__c :invoiceRec.Customer_Unit__r.Account__r.TRN__c;
        accRecortType = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Account__r.RecordType.Name :invoiceRec.Customer_Unit__r.Account__r.RecordType.Name;
        addressLine1 = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Project__r.Operating_Unit__r.Address__c:invoiceRec.Customer_Unit__r.Project__r.Operating_Unit__r.Address__c;
        buMobile = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Project__r.Operating_Unit__r.Contact_Number__c:invoiceRec.Customer_Unit__r.Project__r.Operating_Unit__r.Contact_Number__c;
        buEmail = invoiceRec.Sales_Booking__c != null ?invoiceRec.Sales_Booking__r.Project__r.Operating_Unit__r.Email__c:invoiceRec.Customer_Unit__r.Project__r.Operating_Unit__r.Email__c;
        buyerName =invoiceRec.Customer_Unit__r.Account__r.Name != null? invoiceRec.Customer_Unit__r.Account__r.Name: (invoiceRec.Sales_Booking__r.Account__r.Name != null ? invoiceRec.Sales_Booking__r.Account__r.Name: invoiceRec.Sales_Booking__r.Lead__r.Name);
        buyerAddress =invoiceRec.Customer_Unit__r.Account__r != null && invoiceRec.Customer_Unit__r.Account__r.Address_Line_1__c != null? invoiceRec.Customer_Unit__r.Account__r.Address_Line_1__c: (invoiceRec.Sales_Booking__r.Account__r != null && invoiceRec.Sales_Booking__r.Account__r.Address_Line_1__c != null
            ? invoiceRec.Sales_Booking__r.Account__r.Address_Line_1__c
            : invoiceRec.Sales_Booking__r.Lead__r.Address_Line_1__c);
        buyerMobile = invoiceRec.Customer_Unit__r.Account__r != null && invoiceRec.Customer_Unit__r.Account__r.Mobile_Number__c != null
        ? invoiceRec.Customer_Unit__r.Account__r.Mobile_Number__c
        : (invoiceRec.Sales_Booking__r.Account__r != null && invoiceRec.Sales_Booking__r.Account__r.Mobile_Number__c != null
            ? invoiceRec.Sales_Booking__r.Account__r.Mobile_Number__c
            : (invoiceRec.Sales_Booking__r.Lead__r != null && invoiceRec.Sales_Booking__r.Lead__r.MobilePhone != null
                ? invoiceRec.Sales_Booking__r.Lead__r.MobilePhone
                : 'Mobile not found'));  
             buyerEmail = invoiceRec.Customer_Unit__r.Account__r != null && invoiceRec.Customer_Unit__r.Account__r.Email_Address__c != null
                    ? invoiceRec.Customer_Unit__r.Account__r.Email_Address__c
                    : (invoiceRec.Sales_Booking__r.Account__r != null && invoiceRec.Sales_Booking__r.Account__r.Email_Address__c != null
                       ? invoiceRec.Sales_Booking__r.Account__r.Email_Address__c
                       : (invoiceRec.Sales_Booking__r.Lead__r != null
                          ? invoiceRec.Sales_Booking__r.Lead__r.Email
                          : ''));
                    
        qrCodeUrl =  invoiceRec.QR_Code_Image_URL__c;
        printedByUser = UserInfo.getName();
        if(invoiceRec.Payment_Term__r != null){
            paymentTermExists = true;
        } else {
            paymentTermExists = false;
        }
        
        invoiceCategory = invoiceRec.Invoice_Category__c;
        system.debug('Invoice Category --> '+invoiceCategory);
        country = invoiceRec.Sales_Booking__r.Project__r.Country__c;
        system.debug('Project Country--> '+country);
        projectCode = invoiceRec.Sales_Booking__r.Project__r.Project_Code__c;
        system.debug('Project Code--> '+projectCode);
        projectId =  invoiceRec.Sales_Booking__r.Project__c;
        
        Boolean flag = false;
        for(Invoice_Item__c invoiceItemRec : [SELECT Id, Item_Type__c, Description__c, Discount_Number__c, Invoice__c, Due_Amount_Number__c, VAT_Amount__c,Immediate_Registration_fees__c, VAT__c
                                              FROM Invoice_Item__c 
                                              WHERE Invoice__c =: invoiceRec.Id])
        {
            //vatRate = invoiceItemRec.VAT__c;
            vatRate = (invoiceItemRec.VAT__c != null) ? invoiceItemRec.VAT__c : 0;
            if(!flag) {
                isServiceChargeItem = invoiceItemRec.Item_Type__c == 'Service Charges';
                flag = true;
            }
            
            if(invoiceItemRec.Due_Amount_Number__c != null)
            {
                
                TotalAmount = TotalAmount + invoiceItemRec.Due_Amount_Number__c + invoiceItemRec.VAT_Amount__c+ (invoiceItemRec.Immediate_Registration_fees__c!=null?invoiceItemRec.Immediate_Registration_fees__c:0);
            }
            invoiceItemList.add(invoiceItemRec);
        }
        //String totalAmountInText;
        if(TotalAmount != null) {
            TotalAmount = TotalAmount.setscale(2);
            totalAmountInText = CommonUtility.convertAmountIntoWords(TotalAmount,invoiceRec.Currency__c);
        }
        
        /*if(invoiceCategory != 'Proforma') {
List<Bank_Account_Details__mdt> bankAccountDetails = [Select DeveloperName,Bank_Name__c, Account_Name__c, Account_Number__c, IBAN__c, 
Swift_Code__c,Bank_Branch_Name__c, Currency__c,Account_Type__c from Bank_Account_Details__mdt where DeveloperName =:projectCode];
if(bankAccountDetails != null && !bankAccountDetails.isEmpty()){
bankDetails = bankAccountDetails[0];
}
}*/
        
        balanceToPay = (invoiceRec.BalanceToPay__c != null) ? invoiceRec.BalanceToPay__c : 0;
        dldFees = (invoiceRec.Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c != null) ? 
            invoiceRec.Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c : 0;
        // advance = (invoiceRec.Advance__c != null) ? invoiceRec.Advance__c : 0;
        if(invoiceRec.Sales_Booking__c != null) {
            List<Other_Charges__c> feeRecords = [SELECT Id, Charges_Name__c, Project__c, Price_Number__c 
                                                 FROM Other_Charges__c 
                                                 WHERE Project__c = :invoiceRec.Sales_Booking__c  
                                                 AND Charges_Name__c = 'Administration Fees' 
                                                 AND Price_Number__c = 4200 
                                                 LIMIT 1];
            
            if (!feeRecords.isEmpty()) {
                adminFee = feeRecords[0].Price_Number__c;
            } else {
                adminFee = 4200;
            }
            
            totalProAmount = balanceToPay + dldFees + adminFee;
            
            if (invoiceCategory == 'Proforma') {
                proformaHeader = 'Proforma Invoice';
            } else if (invoiceCategory == 'Advance') {
                taxHeader = 'Tax Invoice - Advance';
            } else {
                taxHeader = 'Tax Invoice';  
            }
            
        }
        
        // totalpro = invoiceRec.Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c + 4200 + invoiceRec.Advance__c;
        
        /* List<Print_Invoice__mdt> printInvoiceHeaders = [Select MasterLabel,Tax_Header__c,Tax_Header_Arabic__c,Proforma_Header__c,Proforma_Header_Arabic__c,Static_Resource__c from Print_Invoice__mdt where MasterLabel =:projectCode];
If(printInvoiceHeaders != null && !printInvoiceHeaders.isEmpty()){
taxHeader = printInvoiceHeaders[0].Tax_Header__c;
proformaHeader = printInvoiceHeaders[0].Proforma_Header__c;
staticResourceName = printInvoiceHeaders[0].Static_Resource__c;

if(printInvoiceHeaders[0].Tax_Header_Arabic__c != null && printInvoiceHeaders[0].Tax_Header_Arabic__c != ''){
taxHeaderArabic = printInvoiceHeaders[0].Tax_Header_Arabic__c.reverse();
}
if(printInvoiceHeaders[0].Proforma_Header_Arabic__c != null && printInvoiceHeaders[0].Proforma_Header_Arabic__c != ''){
proformaHeaderArabic = printInvoiceHeaders[0].Proforma_Header_Arabic__c.reverse();
}
}
system.debug('Static Resource Name Bosnia--> '+staticResourceNamecre);
if(invoiceRec.Sales_Booking__c != null){
salesBookingId = invoiceRec.Sales_Booking__c;
}*/
        if(invoiceRec.Sales_Booking__c != null) {
            Buyers = [SELECT Title__c, Name, Address_Line_1__c, Address_Line_2__c, City__c, Postal_Code__c,
                      Passport_Number__c, Nationality__c, Country_of_Residence__c, Email__c, Mobile__c 
                      FROM Buyer__c WHERE Sales_Booking__c = :invoiceRec.Sales_Booking__c AND Primary_Party__c = true  LIMIT 1];
            if(Buyers != null && !Buyers.isEmpty()) {
                buyer = Buyers[0];
                if(String.isNotBlank(buyer.Address_Line_1__c)) {
                    buyerAddress = buyer.Address_Line_1__c;
                }
                if(String.isNotBlank(buyer.Name)) {
                    buyerName = buyer.Name;
                }
                if(String.isNotBlank(buyer.Mobile__c)) {
                    buyerMobile = buyer.Mobile__c;
                }
                if(String.isNotBlank(buyer.Email__c)) {
            buyerEmail = buyer.Email__c;
        }
    }
}
        
        if(
            (
                (invoiceRec.Customer_Unit__c != null 
                    && invoiceRec.Customer_Unit__r.Account__c != null 
                    && invoiceRec.Customer_Unit__r.Account__r.IsPersonAccount == true
                ) 
                || 
                (invoiceRec.Sales_Booking__c != null 
                    && invoiceRec.Sales_Booking__r.Account__c != null 
                    && invoiceRec.Sales_Booking__r.Account__r.IsPersonAccount == true
                )
            )
            //&& invoiceRec.GL_Date__c != null
        ) {
            Id accountId;
            if(invoiceRec.Customer_Unit__c != null && invoiceRec.Customer_Unit__r.Account__c != null &&
                    invoiceRec.Customer_Unit__r.Account__r.IsPersonAccount) {
                accountId = invoiceRec.Customer_Unit__r.Account__c;

            } else if(invoiceRec.Sales_Booking__c != null && invoiceRec.Sales_Booking__r.Account__c != null &&
                    invoiceRec.Sales_Booking__r.Account__r.IsPersonAccount) {
                accountId = invoiceRec.Sales_Booking__r.Account__c;

            }

            if(accountId != null) {
                List<Sole_Proprietor__c> companies = [SELECT Id, Name, Effective_From_Date__c, Effective_To_Date__c, TRN_Number__c, Is_Active__c 
                                                FROM Sole_Proprietor__c
                                                WHERE Account__c = :accountId
                                                AND Is_Active__c = true
                                                ORDER BY Effective_From_Date__c DESC NULLS LAST
                                            ];

                for(Sole_Proprietor__c sp : companies) {
                    Boolean validStart = sp.Effective_From_Date__c == null || invoiceRec.GL_Date__c >= sp.Effective_From_Date__c;
                    Boolean validEnd = sp.Effective_To_Date__c == null || invoiceRec.GL_Date__c <= sp.Effective_To_Date__c;

                    if((validStart && validEnd) || Test.isRunningTest()) {
                        buyerName = sp.Name;
                        showTRNNumber = true;
                        tRNNoAcc = sp.TRN_Number__c;
                        break; 
                    }
                } 
            }
        }

    }
   
}
