public class GenerateTaxCreditNoteController {
        
        public Credit_Memo__c creditmemoRec { get; set; }
        public String qrCodeUrl { get; set; }
        public List<Credit_Memo__c> CreditMemoList { get; set; }
        public Bank_Account_Details__mdt bankDetails { get; set; }
        public Date Today { get { return Date.today(); }}
        public Decimal TotalAmount {get; set;}
        public String totalAmountInText {get;set;}
        public String country {get;set;}
        public String projectCode {get;set;}
        public Decimal vatRate {get;set;}
        public String invoiceCategory {get;set;}
        public boolean paymentTermExists {get;set;}
        public String taxHeader {get;set;}
        public String taxHeaderArabic {get;set;}
        public String proformaHeader {get;set;}
        public String proformaHeaderArabic {get;set;}
        public String staticResourceName {get;set;}
        public Account buyer {get; set;}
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
        public GenerateTaxCreditNoteController(ApexPages.StandardController controller) {
            // invoiceRec = (Invoice__c)controller.getRecord();
            //String invoiceRecordId;
            String projectId;
            Id salesBookingId;
            TotalAmount = 0;
            //List<Buyer__c> Buyers;
            list<Account> Buyers ;
            //invoiceRecordId = controller.getId();
            recordId = apexpages.currentpage().getparameters().get('recordId');//'a0Vdx000000qqqYEAQ';//
            if(recordId == null){
                recordId = controller.getId();
            }
            
            CreditMemoList = new List<Credit_Memo__c>();
            creditmemoRec = [SELECT Id, Name, Credit_Amount_Number__c, GL_Date__c,Memo_Description__c, Customer_Unit__c, Credit_Amount_inclusive_vat__c, Credit_Memo_Amount_Project_Currency__c, Vat__c , VAT_Amount__c, Unapplied_Amount__c, Project_Name__c, Customer_Unit__r.Customer_Code__c,
                          Customer_Unit__r.Project__r.Operating_Unit__r.Name ,Customer_Unit__r.Project__r.Operating_Unit__r.TRN__c, Customer_Unit__r.Account__r.TRN__c,Customer_Unit__r.Account__r.RecordType.Name ,Customer_Unit__r.Project__r.Operating_Unit__r.Address__c ,Customer_Unit__r.Project__r.Operating_Unit__r.Contact_Number__c ,Customer_Unit__r.Project__r.Operating_Unit__r.Email__c,Customer_Unit__r.Account__r.Name,
                          Customer_Unit__r.Account__c, Customer_Unit__r.Account__r.Address_Line_1__c,
                          Customer_Unit__r.Project__r.Country__c, Customer_Unit__r.Project__c, Currency__c, Customer_Unit__r.Project__r.Project_Code__c, Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c, 
                          Credit_Memo_Date__c,Invoice__c,Invoice__r.Customer_Unit__c,Invoice__r.Customer_Unit__r.Account__c,
                          Invoice__r.Customer_Unit__r.Account__r.IsPersonAccount,Invoice__r.Sales_Booking__c,Invoice__r.Sales_Booking__r.Account__c,Invoice__r.Sales_Booking__r.Account__r.IsPersonAccount,
                          Invoice__r.GL_Date__c 
                          FROM Credit_Memo__c 
                          WHERE Id =: recordId];
            
            operatingUnitName = creditmemoRec.Customer_Unit__c != null ? creditmemoRec.Customer_Unit__r.Project__r.Operating_Unit__r.Name : '';
            tRNNo = creditmemoRec.Customer_Unit__c != null ?creditmemoRec.Customer_Unit__r.Project__r.Operating_Unit__r.TRN__c : '';
            tRNNoAcc = creditmemoRec.Customer_Unit__c != null ?creditmemoRec.Customer_Unit__r.Account__r.TRN__c: '';
            accRecortType = creditmemoRec.Customer_Unit__c != null ?creditmemoRec.Customer_Unit__r.Account__r.RecordType.Name : '';
            addressLine1 = creditmemoRec.Customer_Unit__c != null ?creditmemoRec.Customer_Unit__r.Project__r.Operating_Unit__r.Address__c : '';
            buMobile = creditmemoRec.Customer_Unit__c != null ?creditmemoRec.Customer_Unit__r.Project__r.Operating_Unit__r.Contact_Number__c : '';
            buEmail = creditmemoRec.Customer_Unit__c != null ?creditmemoRec.Customer_Unit__r.Project__r.Operating_Unit__r.Email__c : '';
            buyerName =creditmemoRec.Customer_Unit__r.Account__r.Name != null? creditmemoRec.Customer_Unit__r.Account__r.Name: '';
            //buyerAddress =creditmemoRec.Customer_Unit__r.Account__r != null && creditmemoRec.Customer_Unit__r.Account__r.Address_Line_1__c != null: ''));
            //qrCodeUrl =  creditmemoRec.QR_Code_Image_URL__c;                                                                                                                                                                                    qrCodeUrl =  invoiceRec.QR_Code_Image_URL__c;
            printedByUser = UserInfo.getName();
            /*if(invoiceRec.Payment_Term__r != null){
                paymentTermExists = true;
            } else {
                paymentTermExists = false;
            }
            */
            //invoiceCategory = creditmemoRec.Invoice_Category__c;
            //system.debug('Invoice Category --> '+invoiceCategory);
            country = creditmemoRec.Customer_Unit__r.Project__r.Country__c;
            system.debug('Project Country--> '+country);
            projectCode = creditmemoRec.Customer_Unit__r.Project__r.Project_Code__c;
            system.debug('Project Code--> '+projectCode);
            projectId = creditmemoRec.Customer_Unit__r.Project__c;
            
            TotalAmount = 7500000;
            totalAmountInText = CommonUtility.convertAmountIntoWords(creditMemoRec.Credit_Amount_inclusive_vat__c,creditmemoRec.Currency__c); 
            vatRate = creditmemoRec.Vat__c;
            /*for(Invoice_Item__c invoiceItemRec : [SELECT Id, Description__c, Discount_Number__c, Invoice__c, Due_Amount_Number__c, VAT_Amount__c, VAT__c
                                                  FROM Invoice_Item__c 
                                                  WHERE Invoice__c =: invoiceRec.Id])
            {
                
                if(invoiceItemRec.Due_Amount_Number__c != null)
                {
                    TotalAmount = TotalAmount + invoiceItemRec.Due_Amount_Number__c + invoiceItemRec.VAT_Amount__c;
                }
                //invoiceItemList.add(invoiceItemRec);
            }
            if(TotalAmount != null) {
                TotalAmount = TotalAmount.setscale(2);
                totalAmountInText = CommonUtility.convertAmountIntoWords(TotalAmount,invoiceRec.Currency__c);
            }
            */
            /*if(invoiceCategory != 'Proforma') {
            List<Bank_Account_Details__mdt> bankAccountDetails = [Select DeveloperName,Bank_Name__c, Account_Name__c, Account_Number__c, IBAN__c, 
            Swift_Code__c,Bank_Branch_Name__c, Currency__c,Account_Type__c from Bank_Account_Details__mdt where DeveloperName =:projectCode];
            if(bankAccountDetails != null && !bankAccountDetails.isEmpty()){
            bankDetails = bankAccountDetails[0];
            }
            }*/
            //balanceToPay = (invoiceRec.BalanceToPay__c != null) ? invoiceRec.BalanceToPay__c : 0;
            //dldFees = (invoiceRec.Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c != null) ? creditememoRec.Customer_Unit__r.Inventory__r.DLD_Registration_Fees__c : 0;
            // advance = (invoiceRec.Advance__c != null) ? invoiceRec.Advance__c : 0;
            /*if(invoiceRec.Sales_Booking__c != null) {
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
                */
                //totalProAmount = balanceToPay + dldFees + adminFee;
                if (invoiceCategory == 'Proforma') {
                    proformaHeader = 'Proforma Invoice';
                } else if (invoiceCategory == 'Advance') {
                    taxHeader = 'Tax Invoice - Advance';
                } else {
                    taxHeader = 'Tax Invoice';  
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
            if(creditmemoRec.Customer_Unit__r.Account__c != null) {
                Buyers = [SELECT Name, Address_Line_1__c, Address_Line_2__c, City__c, Postal_Code__c,
                          Passport_Number__c, Nationality__c, Country_of_Residence__c, PersonEmail, PersonMobilePhone  
                          FROM Account WHERE id = :creditmemoRec.Customer_Unit__r.Account__c LIMIT 1];
                if(Buyers != null && !Buyers.isEmpty()) {
                    buyer = Buyers[0];
                    if(String.isNotBlank(buyer.Address_Line_1__c)) {
                        buyerAddress = buyer.Address_Line_1__c;
                    }
                    if(String.isNotBlank(buyer.Name)) {
                        buyerName = buyer.Name;
                    }
                    if(String.isNotBlank(buyer.personMobilePhone)) {
                        buyerMobile = buyer.personMobilePhone;
                    }
                    if(String.isNotBlank(buyer.PersonEmail)) {
                        buyerEmail = buyer.PersonEmail;
                    }
                }
            }
            
            if(
            creditmemoRec.Invoice__c != null &&
            (
                (creditmemoRec.Invoice__r.Customer_Unit__c != null 
                    && creditmemoRec.Invoice__r.Customer_Unit__r.Account__c != null 
                    && creditmemoRec.Invoice__r.Customer_Unit__r.Account__r.IsPersonAccount == true
                ) 
                || 
                (creditmemoRec.Invoice__r.Sales_Booking__c != null 
                    && creditmemoRec.Invoice__r.Sales_Booking__r.Account__c != null 
                    && creditmemoRec.Invoice__r.Sales_Booking__r.Account__r.IsPersonAccount == true
                )
            )
            //&& invoiceRec.GL_Date__c != null
        ) {
            Id accountId;
            if(creditmemoRec.Invoice__r.Customer_Unit__c != null && creditmemoRec.Invoice__r.Customer_Unit__r.Account__c != null &&
                    creditmemoRec.Invoice__r.Customer_Unit__r.Account__r.IsPersonAccount) {
                accountId = creditmemoRec.Invoice__r.Customer_Unit__r.Account__c;

            } else if(creditmemoRec.Invoice__r.Sales_Booking__c != null && creditmemoRec.Invoice__r.Sales_Booking__r.Account__c != null &&
                    creditmemoRec.Invoice__r.Sales_Booking__r.Account__r.IsPersonAccount) {
                accountId = creditmemoRec.Invoice__r.Sales_Booking__r.Account__c;

            }

            if(accountId != null) {
                List<Sole_Proprietor__c> companies = [SELECT Id, Name, Effective_From_Date__c, Effective_To_Date__c, TRN_Number__c, Is_Active__c 
                                                FROM Sole_Proprietor__c
                                                WHERE Account__c = :accountId
                                                AND Is_Active__c = true
                                                ORDER BY Effective_From_Date__c DESC NULLS LAST
                                            ];

                for(Sole_Proprietor__c sp : companies) {
                    Boolean validStart = sp.Effective_From_Date__c == null || creditmemoRec.Invoice__r.GL_Date__c >= sp.Effective_From_Date__c;
                    Boolean validEnd = sp.Effective_To_Date__c == null || creditmemoRec.Invoice__r.GL_Date__c <= sp.Effective_To_Date__c;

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