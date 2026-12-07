public class GenerateAdvanceController {
    public Advance__c advance { get; set; }
    public String country{get;set;}
    public Date Today { get { return Date.today(); }}
    public String projectCode{get;set;}
    public String totalAmountInText {get;set;}
    public String trn {get;set;}
    public String operatingUnitName {get;set;}
    public String address1 {get;set;}
    public String address2 {get;set;}
    public String city {get;set;}
    public String postalCode {get;set;}
    public String accountAddressLine1 {get;set;}
    public String customerName {get;set;}
    public String customerCode {get;set;}//added by Rushda 21/06/2024 - post go live request
    public String customerUnitNumber {get;set;}//added by Rushda 21/06/2024 - post go live request
    public String staticResourceName {get;set;}//added by Rushda 21/06/2024 - post go live request
    public Boolean eoiReceiptNotSyncedToOracle {get;set;}
    public Boolean doNotDisplaySalutation {get;set;}
    
    public GenerateAdvanceController(ApexPages.StandardController controller) {
        try {
            String recordId = controller.getId();
            boolean querySB = false; 
            eoiReceiptNotSyncedToOracle = false;
            doNotDisplaySalutation = false;
            advance = [SELECT Id, Oracle_Number__c, Name,Advance_Date__c,Currency__c,Adv_Amount_Number__c,Customer_Name__c,Sales_Booking__c,Sales_Booking__r.Project__r.Country__c,
                    Customer_Unit__r.Account__r.Address_Line_1__c,Customer_Unit__r.Account__r.City__c,Customer_Unit__r.Account__r.Postal_Code__c,Customer_Unit__c,
                    Customer_Unit__r.Account__r.Country__c,Customer_Unit__r.Account__r.TRN__c,
                    Customer_Unit__r.Name,
                    Customer_Unit__r.Customer_Code__c, Customer_Unit__r.Account__r.Oracle_Account_Number__c, //added by Rushda 21/06/2024 - post go live request
                    Mode_of_Payment__c,Payment_Reference__c,CreatedBy.Name,Description__c,Exchange_Rate__c,Exchange_Rate_Date__c,Advance_Amount_Project_Currency__c,
                    Sales_Booking__r.Project__r.Project_Code__c,Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                    Sales_Booking__r.Project__r.Address_1__c,Sales_Booking__r.Project__r.Address_Line_2__c,Sales_Booking__r.Project__r.TRN__c
                    /* EOI__c, EOI__r.Country__c, EOI__r.Project__c, EOI__r.Project__r.Country__c, EOI__r.Project__r.Project_Code__c, EOI__r.City_Secondary__c, 
                    EOI__r.Postal_Code__c, EOI__r.Project__r.TRN__c, EOI__r.City__c, EOI__r.First_Name__c, EOI__r.Last_Name__c, EOI__r.Company_Name__c,
                    EOI__r.First_Applicant_Address__c, EOI__r.Project__r.Operating_Unit__r.Name, EOI__r.Project__r.Address_1__c, EOI__r.Project__r.Address_Line_2__c,
                    EOI__r.Buyer_Type__c, EOI__r.Account__r.Oracle_Account_Number__c, */ //added by Rushda 21/06/2024 - post go live request
                    //Total_Amount_in_Words__c, //,Purpose_of_Payment__c //Receipt_Category__c,
                    FROM Advance__c WHERE Id =:recordId];

           //Manu : Commented EOI Part as advance is not related to EOI
                    /* if(advance.Receipt_Category__c == 'EOI' && String.isBlank(advance.Oracle_Number__c) && advance.Customer_Unit__c == null){
                eoiReceiptNotSyncedToOracle = true;
            }*/

            if(advance.Sales_Booking__c != null && advance.Customer_Unit__c != null){
                querySB = true; 
            }
            if (querySB == true) {
                if(advance.Customer_Unit__r.Customer_Code__c != null){
                    customerUnitNumber = advance.Customer_Unit__r.Name;
                }
                if(advance.Sales_Booking__r.Project__r != null){
                    country = advance.Sales_Booking__r.Project__r.Country__c;
                    projectCode = advance.Sales_Booking__r.Project__r.Project_Code__c;
                    trn = advance.Sales_Booking__r.Project__r.TRN__c;
                    customerName = advance.Customer_Name__c;
                    if(advance.Sales_Booking__r.Project__r.Operating_Unit__r != null){
                        operatingUnitName = advance.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                    }
                    address1 = advance.Sales_Booking__r.Project__r.Address_1__c;
                    address2 = advance.Sales_Booking__r.Project__r.Address_Line_2__c;
                }
                if(advance.Customer_Unit__r.Account__r != null){
                    //receiptWrapper.accountTRN = advance.Customer_Unit__r.Account__r.TRN__c;
                    customerCode = advance.Customer_Unit__r.Account__r.Oracle_Account_Number__c;
                    city = advance.Customer_Unit__r.Account__r.City__c;
                    postalCode = advance.Customer_Unit__r.Account__r.Postal_Code__c;
                    accountAddressLine1 = advance.Customer_Unit__r.Account__r.Address_Line_1__c;
                }
            } 
            //Manu : Commented EOI Part as advance is not related to EOI
            /*else if(advance.EOI__c != null){
                System.debug(':::: test EOI NOT NULL ::::: ');
                doNotDisplaySalutation = (advance.EOI__r.Buyer_Type__c == 'Company' && advance.EOI__r.Company_Name__c != null) ? true : false;
                //customerName = advance.EOI__r.Company_Name__c != null ? advance.EOI__r.Company_Name__c : (advance.EOI__r.First_Name__c + ' ' + advance.EOI__r.Last_Name__c);
                customerName = (advance.EOI__r.Buyer_Type__c == 'Company' && advance.EOI__r.Company_Name__c != null) ? advance.EOI__r.Company_Name__c : advance.EOI__r.First_Name__c + ' ' + advance.EOI__r.Last_Name__c;
                if(advance.EOI__r.Project__c != null) {
                    country = advance.EOI__r.Project__r.Country__c;
                    projectCode = advance.EOI__r.Project__r.Project_Code__c;
                    trn = advance.EOI__r.Project__r.TRN__c;
                    if(advance.EOI__r.Project__r.Operating_Unit__r != null){
                        operatingUnitName = advance.EOI__r.Project__r.Operating_Unit__r.Name;
                    }
                    address1 = advance.EOI__r.Project__r.Address_1__c;
                    address2 = advance.EOI__r.Project__r.Address_Line_2__c;
                }
                city = advance.EOI__r.City__c;
                postalCode = advance.EOI__r.Postal_Code__c;
                accountAddressLine1 = advance.EOI__r.First_Applicant_Address__c;
                customerCode = advance.EOI__r.Account__r.Oracle_Account_Number__c;
            } */
            if(advance.Adv_Amount_Number__c != null){
                totalAmountInText = CommonUtility.convertAmountIntoWords(advance.Adv_Amount_Number__c.setScale(2, RoundingMode.HALF_UP),advance.Currency__c);
            }
            system.debug('Project Code--> '+projectCode);
            List<Print_Invoice__mdt> printInvoiceHeaders = [Select MasterLabel,Tax_Header__c,Tax_Header_Arabic__c,Proforma_Header__c,Proforma_Header_Arabic__c,Static_Resource__c from Print_Invoice__mdt where MasterLabel =:projectCode];
            If(printInvoiceHeaders != null && !printInvoiceHeaders.isEmpty()){
                staticResourceName = printInvoiceHeaders[0].Static_Resource__c;
            }
            system.debug('Static Resource Name--> '+staticResourceName);
        }
        catch(Exception e){
            system.debug('Exception Occurred -->'+e.getMessage());
        }
    }
}