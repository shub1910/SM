public class OracleCalloutsWrapper {
    
    public class token
    {
        public string userName;
        public string password;
    }
    
    public class CreateInvoice
    {
        public string trX_TYPE;
        public string currencyCode;
        public string customerNumber;
        public string invoiceId;
        public string milestoneDescription;
        public string organizationName;
        public string registrationNumber;
        public string registrationID;
        public string projectName;
        public string unitNumber;
        public string invoiceType;
        public string instalmentNumber;
        public string invoiceDate;
        public string memoLineName;
        public string taxCode;
        public string invoiceAmount;
        public string paymentTerm;
        public string glDate;
    }
    
    public class CancelInvoice{
        public string invoiceNumber;
        public string invoiceId;
        public string ouName;
        public string cancelGlDate;
    }
    
    public class createCampaign{
        public string eventId;
        public string eventName;
    }
    
    public class CreateCustomer
    {
        public string sF_CUSTOMER_ID;
        public string sF_CUSTOMER_NUMBER;
        public string p_CUSTOMER_TYPE;
        public string p_TITLE;
        public string p_FIRST_NAME;
        public string p_MIDDLE_NAME;
        public string p_LAST_NAME;
        public string p_CUSTOMER_NAME;
        public string p_ADDRESS1;
        public string p_ADDRESS2;
        public string p_ADDRESS3;
        public string p_ADDRESS4;
        public string p_CITY;
        public string p_STATE;
        public string p_POSTAL_CODE;
        public string p_COUNTRY;
        public string p_ORG_NAME;
        public string p_ACCOUNT_NAME;
        public string p_ID_NUMBER;
        public string p_ID_PLACE_OF_ISSUE;
        public string p_TELEPHONE_TYPE;
        public string p_PHONE_COUNTRY_CODE;
        public string p_PHONE_AREA_CODE;
        public string p_PHONE_NUMBER;
        public string p_EMAIL_ADDRESS;
        public string p_PASSPORT_NUMBER;
        public date p_PASSPORT_EXPIRY_DATE;
    }
    
    public class CreateReceipt
    {
        public string receiptId;
        public string receiptNumber;
        public string receiptDate;
        public string receiptMethod;
        public string receiptAmount;
        public string organizationName;
        public string glDate;
        public string registrationId;
        public string registrationNumber;
        public string propertyName;
        public string unitNumber;
        public string remarks;
        public string currencyCode;
        public string taxCode;
        public string receiptBankName;
        public string receiptBankAccountNumber;
        public string companyAccount;
        public string chargeType;
        public string customerNumber;
        public string pdcDate;
        public string receiptMethodId;
        public string SfReceiptNum;
    }
    
    public class ReceiptApplication
    {
        public integer oracleReceiptId;
        public decimal amountApplied;
        public integer oracleTrxNumber;
        public integer oracleTrxId;
        public string registrationId;
        public string currencyValue;
        public string ouName;
        public string glDate;
        public string applydate;
    }

    public class RefundReceipt{
        public string ouName;
        public string receiptId;
        public string refundamount;
        
    }
    
    public class UnapplyReceipt{
        public integer oracleReceiptId;
        public integer oracleTrxNumber;
        public string ouName;
        public string reversalGlDate;
    }
    
    public class CreateAgreement{
       public string brokerNumber;
        public string brokerName;
        public string nationality;
        public string idType;
        public string idNumber;
        public string addressLine1;
        public string addressLine2;
        public string city;
        public string country;
        public string postalCode;
        public string poBox;
        public string telNumber;
        public string mobNumber;
        public string emailAddress;
        public string tradeLicenseNum;
        public string authorizedName;
        public string authDesignation;
        public string authEmailAddress;
        public string bankAccName;
        public string bankAccNum;
        public string bankName;
        public string bankBranch;
        public string bankAddress;
        public string bankIBAN;
        public string bankSwift;
        public string bankSort;
        public string bankIFSC;
        public string bankCurrency;
        public string licensedType;
        public string brokerType;
        public string interestedCountries;
        public string residentCivilNo;
        public string reraNumber;
    }
    
    public class reverseReceipt{
        public string ouName;
        public string oracleReceiptId;
        public string glDate;
        public string reversalDate;
    }

    public class IdentifiedReceipt{
        public string sfCustomerNumber;
        public string oracleReceiptId;
        public string ouName;
        public string registrationId;
        public string registrationNumber;
        public string unitNumber;
        //public string ReversalGlDate;
    }
    
    public class CreditMemoApplication
    { 
        public string ouName;
        public integer oracleTrxNumber;
        //public String oracleTrxNumber;
        public string taxCode;
        public decimal cmAmount;
    }
    public class AR_ReceiptApplication
    {
        public Decimal AmountApplied;//": "400",
        public string ReceiptNumber;//": "543212606121",
        public String TransactionNumber;//": "Ver-1234567893",
        public String ApplicationDate;//": "2024-09-24"
    }
    public class CreditMemoApplicationWrapper
    { 
        public String BusinessUnit;//": "Veris Residences Real Estate Development L.L.C. BU",
        public string CreditMemoTrxNumber;//": "Ver-25102020",
        public String InvoiceTrxNumber;//": "Ver-1234567892",
        public String ApplyDate;//": "2024-10-25"
        public String AccountingDate;
    }
}