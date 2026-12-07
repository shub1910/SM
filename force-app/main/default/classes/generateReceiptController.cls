public class generateReceiptController {
    public Receipt__c receipt { get; set; }
    public String country{get;set;}
    public String qrCodeUrl{get;set;}
    public String custCountry{get;set;}
    public Date Today { get { return Date.today(); }}
    public String projectCode{get;set;}
    public String projectName{get;set;}
    public String mobile{get;set;}
    public String email{get;set;}
    public String totalAmountInText {get;set;}
    public String trn {get;set;}
    public String operatingUnitName {get;set;}
    public String address1 {get;set;}
    public String address2 {get;set;}
    public String city {get;set;}
    public String postalCode {get;set;}
    public String accountAddressLine1 {get;set;}
    public String customerName {get;set;}
    public String customerCode {get;set;}
    public String customerUnitNumber {get;set;}
    public String staticResourceName {get;set;}
    public Boolean eoiReceiptNotSyncedToOracle {get;set;}
    public Boolean doNotDisplaySalutation {get;set;}
    public Buyer__c buyer {get; set;}
    public String isEOI {get; set;}
    public String clientName {get; set;}
    public String remarks {get; set;}
    public String buMobile{get;set;}
    public String buEmail{get;set;}
    public String nationality{get;set;}
    public String passportNumber{get;set;}
    public String sellerName{get;set;}
    public Datetime spaDate{get;set;}
    public String addressLine1{get; set;}
    public String isBounced{get; set;}
    public String pdcName{get; set;}
    public String JointBuyerNames{get; set;} //added by namira
    public List<AllocationRow> allocationRows {get; set;}
    public Boolean showAllocationTable {get; set;}
    public Decimal totalAllocatedAmount {get;set;}

    public class AllocationRow {
        public String cmName {get; set;}
        public String sbNumber {get; set;}
        public String customerUnit {get; set;}
        public String account {get; set;}
        public Decimal amount {get; set;}
        public Boolean isReceiptRow {get; set;}

        public AllocationRow(Credit_Memo__c creditMemo) {
            cmName = creditMemo.Name;
            sbNumber = creditMemo.Sales_Booking__r != null ? creditMemo.Sales_Booking__r.SB_Number__c : '';
            customerUnit = creditMemo.Customer_Unit__r != null ? creditMemo.Customer_Unit__r.Name : '';
            account = creditMemo.Customer_Unit__r != null && creditMemo.Customer_Unit__r.Account__r != null ? creditMemo.Customer_Unit__r.Account__r.Name : '';
            amount = creditMemo.Credit_Amount_Number__c;
            isReceiptRow = false;
        }

        public AllocationRow(Receipt__c receiptRecord, Decimal remainingAmount) {
            cmName = receiptRecord.Name;
            sbNumber = receiptRecord.Sales_Booking__r != null ? receiptRecord.Sales_Booking__r.SB_Number__c : '';
            customerUnit = receiptRecord.Customer_Unit__r != null ? receiptRecord.Customer_Unit__r.Name : '';
            account = receiptRecord.Customer_Unit__r != null && receiptRecord.Customer_Unit__r.Account__r != null ? receiptRecord.Customer_Unit__r.Account__r.Name : '';
            amount = remainingAmount;
            isReceiptRow = true;
        }
    }

    public generateReceiptController(ApexPages.StandardController controller) {
        try {
            allocationRows = new List<AllocationRow>();
            totalAllocatedAmount = 0;
            showAllocationTable = false;
            String recordId; 
            recordId = apexpages.currentpage().getparameters().get('recordId');
            if(recordId == null){
                recordId = controller.getId();
            }
            boolean querySB = false; 
            eoiReceiptNotSyncedToOracle = false;
            doNotDisplaySalutation = false;
            List<Buyer__c> Buyers;
            receipt = [SELECT Id,Project_Name__c,EOI__r.Account__r.Name,CreatedDate, Name,QR_Code_Image_URL__c,Cheque__c ,Cheque_Date__c,Customer_Unit__r.Account__r.Name,Customer_Unit__r.Account__r.Mobile_Number__c,Customer_Unit__r.Account__r.Email_Address__c,Oracle_Number__c,Receipt_Date__c,Currency__c,Receipt_Amount_Number__c,Customer_Name__c,Sales_Booking__c,Sales_Booking__r.Project__r.Country__c,
                    Customer_Unit__r.Account__r.Address_Line_1__c,Customer_Unit__r.Account__r.City__c,Customer_Unit__r.Account__r.Postal_Code__c,Customer_Unit__c,Project__r.Seller_Name__c,Project__r.Legal_Entity__c,Project__r.Operating_Unit__r.Name,
                    Customer_Unit__r.Account__r.Country__c,Mode_of_Payment__c,Payment_Reference__c,Total_Amount_in_Words__c,CreatedBy.Name, EOI__r.Name,Sales_Booking__r.SPA_Generated_Date__c,Oracle_Receipt_Status__c,Remarks__c,
                    Customer_Unit__r.Account__r.TRN__c,Description__c,Exchange_Rate__c,Exchange_Rate_Date__c,Receipt_Amount_Project_Currency__c,Sales_Booking__r.Project__r.Operating_Unit__r.Address__c,
                    Customer_Unit__r.Name,Sales_Booking__r.Project__r.Project_Code__c,Sales_Booking__r.Project__r.Operating_Unit__r.Email__c,Sales_Booking__r.Project__r.Operating_Unit__r.Contact_Number__c,
                    Customer_Unit__r.Customer_Code__c, Customer_Unit__r.Account__r.Oracle_Account_Number__c,EOI__r.Project__r.Name,EOI__r.Account__r.Mobile_Number__c,EOI__r.Account__r.Email_Address__c,Customer_Unit__r.Account__r.Passport_Number__c,
                    EOI__c, EOI__r.Country__c, EOI__r.Project__c, EOI__r.Project__r.Country__c, EOI__r.Project__r.Project_Code__c, EOI__r.Lead__r.Email,Customer_Unit__r.Project__r.Operating_Unit__r.Address__c,
                    EOI__r.Postal_Code__c, EOI__r.Project__r.TRN__c, EOI__r.City__c, EOI__r.First_Name__c, EOI__r.Last_Name__c, EOI__r.Company_Name__c,Customer_Unit__r.Account__r.Nationality__c,
                    EOI__r.First_Applicant_Address__c, EOI__r.Project__r.Operating_Unit__r.Name, EOI__r.Project__r.Address_1__c, EOI__r.Project__r.Address_Line_2__c,Sales_Booking__r.Lead__r.Passport__c,Sales_Booking__r.Lead__r.Nationality__c,
                    EOI__r.Buyer_Type__c, EOI__r.Account__r.Oracle_Account_Number__c, EOI__r.Project__r.Operating_Unit__r.Contact_Number__c,EOI__r.Project__r.Operating_Unit__r.Email__c,Sales_Booking__r.Account__r.Nationality__c,
                    Sales_Booking__r.Project__r.Operating_Unit__r.Name,Receipt_Category__c,EOI__r.Account__r.Country__c,EOI__r.Lead__r.Name, EOI__r.Lead__r.MobilePhone, Bank_Transfer_Date__c,
                    Sales_Booking__r.Project__r.Address_1__c,Sales_Booking__r.Project__r.Address_Line_2__c,Sales_Booking__r.Project__r.TRN__c,Purpose_of_Payment__c,Sales_Booking__r.Account__r.Passport_Number__c,EOI__r.Passport_No__c,
                    Sales_Booking__r.Account__r.Name,Sales_Booking__r.Lead__r.Name, Sales_Booking__r.Lead__r.Email, Sales_Booking__r.Lead__r.MobilePhone,EOI__r.Project__r.Seller_Name__c,EOI__r.Project__r.Legal_Entity__c, Sales_Booking__r.SB_Number__c,
                    Sales_Booking__r.Project__r.Seller_Name__c,Sales_Booking__r.Project__r.Legal_Entity__c, Customer_Unit__r.Project__r.Seller_Name__c,Customer_Unit__r.Project__r.Legal_Entity__c,EOI__r.Account__r.Nationality__c,EOI__r.CreatedDate
                    FROM Receipt__c WHERE Id =:recordId ];
            

            qrCodeUrl =  receipt.QR_Code_Image_URL__c;
            if(receipt.Oracle_Receipt_Status__c == 'BOUNCED'){
                isBounced='true';
            }else{
                isBounced='false';
            }

            List<PDC__c> pdcList=[SELECT Id,Name from PDC__c where Receipt__c =:receipt.Id and Inventory_cheque_status__c = 'Bounced'];
            if(!pdcList.isEmpty()){

                pdcName=pdcList[0].Name;
            }
            loadAllocationRows();
            // operatingUnitName = receipt.Sales_Booking__c != null ?receipt.Sales_Booking__r.Project__r.Operating_Unit__r.Name :receipt.Customer_Unit__r.Project__r.Operating_Unit__r.Name;
            if(receipt.Receipt_Category__c == 'EOI' && String.isBlank(receipt.Oracle_Number__c) && receipt.Customer_Unit__c == null){
                eoiReceiptNotSyncedToOracle = true;
            }

            if(receipt.Sales_Booking__c != null || receipt.Customer_Unit__c != null){
                querySB = true; 
            }
            
            if(receipt.EOI__c != null) {
                System.debug(':::: test EOI NOT NULL ::::: ');
                isEOI = 'true';
                clientName = receipt.EOI__r.Account__r.Name !=null ? receipt.EOI__r.Account__r.Name : receipt.EOI__r.Lead__r.Name;
                mobile = receipt.EOI__r.Account__r.Mobile_Number__c != null ? receipt.EOI__r.Account__r.Mobile_Number__c : receipt.EOI__r.Lead__r.MobilePhone;
                email = receipt.EOI__r.Account__r.Email_Address__c != null ? receipt.EOI__r.Account__r.Email_Address__c : receipt.EOI__r.Lead__r.Email;
                buEmail = receipt.EOI__r.Project__r.Operating_Unit__r.Email__c;
                buMobile = receipt.EOI__r.Project__r.Operating_Unit__r.Contact_Number__c;
                remarks = receipt.EOI__r.Name;
                doNotDisplaySalutation = (receipt.EOI__r.Buyer_Type__c == 'Company' && receipt.EOI__r.Company_Name__c != null) ? true : false;
                //customerName = receipt.EOI__r.Company_Name__c != null ? receipt.EOI__r.Company_Name__c : (receipt.EOI__r.First_Name__c + ' ' + receipt.EOI__r.Last_Name__c);
                customerName = (receipt.EOI__r.Buyer_Type__c == 'Company' && receipt.EOI__r.Company_Name__c != null) ? receipt.EOI__r.Company_Name__c : receipt.EOI__r.First_Name__c + ' ' + receipt.EOI__r.Last_Name__c;
                if(receipt.EOI__r.Project__c != null) {
                    country = receipt.EOI__r.Project__r.Country__c;
                    projectCode = receipt.EOI__r.Project__r.Project_Code__c;
                    //projectName = receipt.EOI__r.Project__r.Name;
                    projectName = receipt.EOI__r.Project__r.Name;
                    trn = receipt.EOI__r.Project__r.TRN__c;
                    if(receipt.EOI__r.Project__r.Operating_Unit__r != null){
                        operatingUnitName = receipt.EOI__r.Project__r.Operating_Unit__r.Name;
                    }
                    address1 = receipt.EOI__r.Project__r.Address_1__c;
                    address2 = receipt.EOI__r.Project__r.Address_Line_2__c;
                }
                if (receipt.EOI__r.CreatedDate != null) {
                    spaDate = receipt.EOI__r.CreatedDate;
                }
                city = receipt.EOI__r.City__c;
                postalCode = receipt.EOI__r.Postal_Code__c;
                accountAddressLine1 = receipt.EOI__r.First_Applicant_Address__c;
                customerCode = receipt.EOI__r.Account__r.Oracle_Account_Number__c;
                custCountry = receipt.EOI__r.Account__r.Country__c;
                 nationality = receipt.EOI__r.Account__r.Nationality__c;
                 passportNumber = receipt.EOI__r.Passport_No__c ;
                 sellerName = receipt.EOI__r.Project__r.Seller_Name__c !=null ? receipt.EOI__r.Project__r.Seller_Name__c: receipt.EOI__r.Project__r.Legal_Entity__c;
               // spaDate = receipt.EOI__r.CreatedDate;
            }
            else if (querySB == true) {
                isEOI = 'false';
                clientName = receipt.Sales_Booking__r.Account__r.Name !=null ? receipt.Sales_Booking__r.Account__r.Name : receipt.Sales_Booking__r.Lead__r.Name;
                email = receipt.Customer_Unit__r.Account__r.Email_Address__c != null ? receipt.Customer_Unit__r.Account__r.Email_Address__c : receipt.Sales_Booking__r.Lead__r.Email;
                mobile = receipt.Customer_Unit__r.Account__r.Mobile_Number__c != null ? receipt.Customer_Unit__r.Account__r.Mobile_Number__c : receipt.Sales_Booking__r.Lead__r.MobilePhone;
                buEmail = receipt.Sales_Booking__r.Project__r.Operating_Unit__r.Email__c;
                buMobile = receipt.Sales_Booking__r.Project__r.Operating_Unit__r.Contact_Number__c;
                remarks = receipt.EOI__c != null ? receipt.EOI__r.Name : receipt.Receipt_Category__c;
                nationality =   receipt.Sales_Booking__r.Account__r.Nationality__c !=null ? receipt.Sales_Booking__r.Account__r.Nationality__c:receipt.Sales_Booking__r.Lead__r.Nationality__c;
                passportNumber = receipt.Sales_Booking__r.Account__r.Passport_Number__c !=null ? receipt.Sales_Booking__r.Account__r.Passport_Number__c:receipt.Sales_Booking__r.Lead__r.Passport__c;
                sellerName = receipt.Sales_Booking__r.Project__r.Seller_Name__c !=null ? receipt.Sales_Booking__r.Project__r.Seller_Name__c:receipt.Sales_Booking__r.Project__r.Legal_Entity__c;
                if(receipt.Customer_Unit__r.Customer_Code__c != null){
                    customerUnitNumber = receipt.Customer_Unit__r.Name;
                }
                if(receipt.Sales_Booking__r.Project__r != null){
                    country = receipt.Sales_Booking__r.Project__r.Country__c;
                    projectCode = receipt.Sales_Booking__r.Project__r.Project_Code__c;
                    trn = receipt.Sales_Booking__r.Project__r.TRN__c;
                    
                    if(receipt.Sales_Booking__r.Project__r.Operating_Unit__r != null){
                        operatingUnitName = receipt.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                        addressLine1 = receipt.Sales_Booking__r.Project__r.Operating_Unit__r.Address__c;
                    }
                    if(receipt.Sales_Booking__r.Project__r.Operating_Unit__r != null){
                        operatingUnitName = receipt.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                        addressLine1 = receipt.Customer_Unit__r.Project__r.Operating_Unit__r.Address__c;
                    }
                    if (receipt.Sales_Booking__r.SPA_Generated_Date__c != null) {
                        spaDate = receipt.Sales_Booking__r.SPA_Generated_Date__c;
                    }
                    address1 = receipt.Sales_Booking__r.Project__r.Address_1__c;
                    address2 = receipt.Sales_Booking__r.Project__r.Address_Line_2__c;
                    // spaDate = receipt.Sales_Booking__r.SPA_Generated_Date__c ;
                   
                   
                }
                if(receipt.Sales_Booking__c != null) {
                        Buyers = [Select Title__c,Name, Address_Line_1__c,Address_Line_2__c,City__c,Postal_Code__c,Passport_Number__c,Nationality__c,Country_of_Residence__c,Email__c,Mobile__c, Primary_Party__c from Buyer__c where Buyer__c.Sales_Booking__c =: receipt.Sales_Booking__c AND Status__c ='Active']; 
                }
                if(receipt.Customer_Unit__r.Account__r != null){
                    //receiptWrapper.accountTRN = receipt.Customer_Unit__r.Account__r.TRN__c;
                    //customerName = (String.isNotBlank(receipt.Joint_Buyer__c)) ? receipt.Joint_Buyer__c : receipt.Customer_Name__c;
                    customerName = '';
                    customerCode = receipt.Customer_Unit__r.Account__r.Oracle_Account_Number__c;
                    custCountry = receipt.Customer_Unit__r.Account__r.Country__c;
                    city = receipt.Customer_Unit__r.Account__r.City__c;
                    postalCode = receipt.Customer_Unit__r.Account__r.Postal_Code__c;
                    accountAddressLine1 = receipt.Customer_Unit__r.Account__r.Address_Line_1__c;
                    nationality =  receipt.Customer_Unit__r.Account__r.Nationality__c;
                    passportNumber = receipt.Customer_Unit__r.Account__r.Passport_Number__c;
                    sellerName = receipt.Customer_Unit__r.Project__r.Seller_Name__c !=null ? receipt.Customer_Unit__r.Project__r.Seller_Name__c: receipt.Customer_Unit__r.Project__r.Legal_Entity__c;
                    if(receipt.Sales_Booking__c != null) {
                        List<String> bpNames = new List<String>();
                        if(Buyers != null && Buyers.size() > 0) {
                            for(Buyer__c b : Buyers) {
                                if(String.isNotBlank(b.Name) && b.Primary_Party__c == false) {
                                    bpNames.add(b.Name);
                                }
                            }
                            if(!bpNames.isEmpty()){ 
                                JointBuyerNames = String.join(bpNames, '<br/>');
                            }
                        }   
                    }
                }
                if( receipt.Sales_Booking__c != null && receipt.Customer_Unit__r.Account__r == null) {
                    //Buyers = [Select Title__c,Name, Address_Line_1__c,Address_Line_2__c,City__c,Postal_Code__c,Passport_Number__c,Nationality__c,Country_of_Residence__c,Email__c,Mobile__c from Buyer__c where Buyer__c.Sales_Booking__c =: receipt.Sales_Booking__c AND Primary_Party__c = true LIMIT 1]; //commented by namira
                    List<String> bpNames = new List<String>();  //added by namira to store the buyers name
                        if(Buyers != null && Buyers.size() > 0) {
                            for(Buyer__c b : Buyers) {
                            if(String.isNotBlank(b.Name) && b.Primary_Party__c == false) {
                                bpNames.add(b.Name);
                            }
                            if(b.Primary_Party__c == true && buyer == null) {
                                buyer = b;

                            //buyer = Buyers[0]; //commented by namira
                            customerName = buyer.Name;
                            //customerName = (String.isNotBlank(receipt.Joint_Buyer__c)) ? receipt.Joint_Buyer__c : buyer.Name;
                            //customerName = '';
                            email = buyer.Email__c;
                            mobile = buyer.Mobile__c;
                            custCountry = buyer.Country_of_Residence__c;
                            city = buyer.City__c;
                            postalCode = buyer.Postal_Code__c;
                            accountAddressLine1 = buyer.Address_Line_1__c;
                           // nationality = buyer.Nationality__c;
                            //passportNumber =buyer.Passport_Number__c;
                            
                        }
                    }
                     if(!bpNames.isEmpty()){ //added by namira
                            JointBuyerNames = String.join(bpNames, '<br/>');
                     }
                     }   
                }
            }
            if(receipt.Receipt_Amount_Number__c != null){
                totalAmountInText = CommonUtility.convertAmountIntoWords(receipt.Receipt_Amount_Project_Currency__c,receipt.Currency__c);
            }
                      
            system.debug('Project Code--> '+projectCode);
            /*List<Print_Invoice__mdt> printInvoiceHeaders = [Select MasterLabel,Tax_Header__c,Tax_Header_Arabic__c,Proforma_Header__c,Proforma_Header_Arabic__c,Static_Resource__c from Print_Invoice__mdt where MasterLabel =:projectCode];
            If(printInvoiceHeaders != null && !printInvoiceHeaders.isEmpty()){
                staticResourceName = printInvoiceHeaders[0].Static_Resource__c;
            }*/
            system.debug('Static Resource Name--> '+staticResourceName);
        }
        catch(Exception e){
            system.debug('Exception Occurred -->'+e.getMessage());
            system.debug('Exception Occurred -->'+e.getLineNumber());
        }
    }

    private void loadAllocationRows() {
        if (receipt == null || receipt.Id == null) {
            return;
        }

        List<Case> allocationCases = [
            SELECT Id
            FROM Case
            WHERE Receipt__c = :receipt.Id
            AND RecordType.DeveloperName = 'Receipt_Multi_Allocation'
            AND Status = 'Closed'
        ];

        if (allocationCases.isEmpty()) {
            return;
        }

        Set<Id> allocationCaseIds = new Set<Id>();
        for (Case allocationCase : allocationCases) {
            allocationCaseIds.add(allocationCase.Id);
        }

        //Decimal totalAllocatedAmount = 0;
        for (Credit_Memo__c creditMemo : [
            SELECT Id, Name, Sales_Booking__r.SB_Number__c, Customer_Unit__r.Name, Customer_Unit__r.Account__r.Name, Credit_Amount_Number__c
            FROM Credit_Memo__c
            WHERE Case__c IN :allocationCaseIds
            AND cancelled__c = false
            ORDER BY CreatedDate ASC
        ]) {
            allocationRows.add(new AllocationRow(creditMemo));
            if (creditMemo.Credit_Amount_Number__c != null) {
                totalAllocatedAmount += creditMemo.Credit_Amount_Number__c;
            }
        }

        if (!allocationRows.isEmpty()) {
            Decimal receiptAmount = receipt.Receipt_Amount_Project_Currency__c != null ? receipt.Receipt_Amount_Project_Currency__c : receipt.Receipt_Amount_Number__c;
            Decimal remainingAmount = (receiptAmount != null ? receiptAmount : 0.00) - totalAllocatedAmount;
            if (remainingAmount > 0) {
                allocationRows.add(new AllocationRow(receipt, remainingAmount));
            }
        }

        showAllocationTable = !allocationRows.isEmpty();
    }    
}