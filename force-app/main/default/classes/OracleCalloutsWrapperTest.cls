@isTest
public class OracleCalloutsWrapperTest {
    
    @TestSetup
    static void setupTestData() {
        // Creating mock data for testing purposes.
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, false);
        accList[0].Sync_Customer_to_Oracle__c = true;
        insert accList;

        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'United Arab Emirates';
        projList[0].Project_Currency__c = 'OMR';
        insert projList;

        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> cusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id, invList[0].Id, sbList[0].Id, 1, true);
        
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(cusUnitList[0].Id, sbList[0].Id, 1, false);
        invoiceList[0].Oracle_Invoice__c = '234567';
        insert invoiceList;

        List<Invoice_Item__c> invLineList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(cusUnitList[0].Id, sbList[0].Id, 1, false);
        recList[0].Oracle_Number__c = '56890';
        insert recList;

        Test.stopTest();
    }

    @isTest
    static void testCreateInvoice() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        
        OracleCalloutsWrapper.CreateInvoice createInvoiceRequest = new OracleCalloutsWrapper.CreateInvoice();
        createInvoiceRequest.trX_TYPE = 'INV';
        createInvoiceRequest.currencyCode = 'VND';
        createInvoiceRequest.customerNumber = '123456';
        createInvoiceRequest.invoiceId = 'INV001';
        createInvoiceRequest.milestoneDescription = 'Milestone 1';
        createInvoiceRequest.organizationName = 'OrgName';
        createInvoiceRequest.registrationNumber = 'REG123';
        createInvoiceRequest.registrationID = 'REGID123';
        createInvoiceRequest.projectName = 'ProjectName';
        createInvoiceRequest.unitNumber = 'Unit1';
        createInvoiceRequest.invoiceType = 'Standard';
        createInvoiceRequest.instalmentNumber = '1';
        createInvoiceRequest.invoiceDate = '2024-05-21';
        createInvoiceRequest.memoLineName = 'Memo1';
        createInvoiceRequest.taxCode = 'TAX1';
        createInvoiceRequest.invoiceAmount = '1000';
        createInvoiceRequest.paymentTerm = 'Net 30';
        
        OracleCallouts.CreateInvoice(new List<OracleCalloutsWrapper.CreateInvoice>{createInvoiceRequest});
        OracleCallouts.retrieveCampaignCost('');
        
        Test.stopTest();
    }

    @isTest
    static void testCancelInvoice() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();

        OracleCalloutsWrapper.CancelInvoice cancelInvoiceRequest = new OracleCalloutsWrapper.CancelInvoice();
        cancelInvoiceRequest.invoiceNumber = 'INV001';
        cancelInvoiceRequest.ouName = 'OrgUnit1';
        
        OracleCallouts.CancelInvoice(new List<OracleCalloutsWrapper.CancelInvoice>{cancelInvoiceRequest});
        
        Test.stopTest();
    }

    @isTest
    static void testCreateCampaign() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();

        OracleCalloutsWrapper.createCampaign createCampaignRequest = new OracleCalloutsWrapper.createCampaign();
        createCampaignRequest.eventId = 'EVT001';
        createCampaignRequest.eventName = 'Test Campaign';
        
        OracleCallouts.CreateCampaign(createCampaignRequest);
        
        // Perform the callout
        // This is a placeholder as actual callout methods should be implemented in the system.
        
        Test.stopTest();
    }

    @isTest
    static void testCreateCustomer() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();

        OracleCalloutsWrapper.CreateCustomer createCustomerRequest = new OracleCalloutsWrapper.CreateCustomer();
        createCustomerRequest.sF_CUSTOMER_ID = 'CUST001';
        createCustomerRequest.sF_CUSTOMER_NUMBER = '12345';
        createCustomerRequest.p_CUSTOMER_TYPE = 'Individual';
        createCustomerRequest.p_TITLE = 'Mr';
        createCustomerRequest.p_FIRST_NAME = 'John';
        createCustomerRequest.p_MIDDLE_NAME = 'A';
        createCustomerRequest.p_LAST_NAME = 'Doe';
        createCustomerRequest.p_CUSTOMER_NAME = 'John Doe';
        createCustomerRequest.p_ADDRESS1 = '123 Main St';
        createCustomerRequest.p_ADDRESS2 = 'Suite 100';
        createCustomerRequest.p_ADDRESS3 = 'Building A';
        createCustomerRequest.p_ADDRESS4 = 'Floor 2';
        createCustomerRequest.p_CITY = 'Dubai';
        createCustomerRequest.p_STATE = 'DU';
        createCustomerRequest.p_POSTAL_CODE = '12345';
        createCustomerRequest.p_COUNTRY = 'UAE';
        createCustomerRequest.p_ORG_NAME = 'OrgName';
        createCustomerRequest.p_ACCOUNT_NAME = 'AccountName';
        createCustomerRequest.p_ID_NUMBER = 'ID12345';
        createCustomerRequest.p_ID_PLACE_OF_ISSUE = 'Dubai';
        createCustomerRequest.p_TELEPHONE_TYPE = 'Mobile';
        createCustomerRequest.p_PHONE_COUNTRY_CODE = '971';
        createCustomerRequest.p_PHONE_AREA_CODE = '4';
        createCustomerRequest.p_PHONE_NUMBER = '1234567';
        createCustomerRequest.p_EMAIL_ADDRESS = 'johndoe@example.com';
        createCustomerRequest.p_PASSPORT_NUMBER = 'P1234567';
        createCustomerRequest.p_PASSPORT_EXPIRY_DATE = date.newInstance(2025, 12, 31);
        
        OracleCallouts.CreateCustomer(createCustomerRequest);
        
        Test.stopTest();
    }

    @isTest
    static void testCreateReceipt() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();

        OracleCalloutsWrapper.CreateReceipt createReceiptRequest = new OracleCalloutsWrapper.CreateReceipt();
        createReceiptRequest.receiptId = 'RCP001';
        createReceiptRequest.receiptNumber = 'RCP123';
        createReceiptRequest.receiptDate = '2024-05-21';
        createReceiptRequest.receiptMethod = 'Cash';
        createReceiptRequest.receiptAmount = '500';
        createReceiptRequest.organizationName = 'OrgName';
        createReceiptRequest.glDate = '2024-05-21';
        createReceiptRequest.registrationId = 'REGID123';
        createReceiptRequest.registrationNumber = 'REG123';
        createReceiptRequest.propertyName = 'Property1';
        createReceiptRequest.unitNumber = 'Unit1';
        createReceiptRequest.remarks = 'Test Receipt';
        createReceiptRequest.currencyCode = 'USD';
        createReceiptRequest.taxCode = 'TAX1';
        createReceiptRequest.receiptBankName = 'BankName';
        createReceiptRequest.receiptBankAccountNumber = '123456789';
        createReceiptRequest.companyAccount = 'CompanyAccount1';
        createReceiptRequest.chargeType = 'ChargeType1';
        createReceiptRequest.customerNumber = '123456';
        createReceiptRequest.pdcDate = '2024-06-21';
        createReceiptRequest.receiptMethodId = 'RMID123';
        
       // OracleCallouts.ReceiptRefund(new List<OracleCalloutsWrapper.CreateReceipt>{createReceiptRequest});
        OracleCallouts.CreateReceipt(new List<OracleCalloutsWrapper.CreateReceipt>{createReceiptRequest});
        
        Test.stopTest();
    }

    @isTest
    static void testReceiptApplication() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();

        OracleCalloutsWrapper.ReceiptApplication receiptApplicationRequest = new OracleCalloutsWrapper.ReceiptApplication();
        receiptApplicationRequest.oracleReceiptId = 1;
        receiptApplicationRequest.amountApplied = 100.00;
        receiptApplicationRequest.oracleTrxNumber = 1001;
        receiptApplicationRequest.registrationId = 'REGID123';
        receiptApplicationRequest.currencyValue = 'USD';
        receiptApplicationRequest.ouName = 'OrgUnit1';
        receiptApplicationRequest.glDate = '2024-05-21';
        receiptApplicationRequest.applydate = '2024-05-21';
        
        OracleCallouts.CreateReceiptApplication(new List<OracleCalloutsWrapper.ReceiptApplication>{receiptApplicationRequest});
        
        Test.stopTest();
    }

    @isTest
    static void testCreateAgreement() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();

        OracleCalloutsWrapper.CreateAgreement createAgreementRequest = new OracleCalloutsWrapper.CreateAgreement();
        createAgreementRequest.brokerNumber = 'BRK001';
        createAgreementRequest.brokerName = 'Broker Name';
        createAgreementRequest.nationality = 'Nationality';
        createAgreementRequest.idType = 'ID Type';
        createAgreementRequest.idNumber = 'ID12345';
        createAgreementRequest.addressLine1 = 'Address Line 1';
        createAgreementRequest.addressLine2 = 'Address Line 2';
        createAgreementRequest.city = 'City';
        createAgreementRequest.country = 'Country';
        createAgreementRequest.postalCode = '12345';
        createAgreementRequest.poBox = 'PO Box';
        createAgreementRequest.telNumber = '1234567';
        createAgreementRequest.mobNumber = '1234567890';
        createAgreementRequest.emailAddress = 'broker@example.com';
        createAgreementRequest.tradeLicenseNum = 'TLN12345';
        createAgreementRequest.authorizedName = 'Authorized Name';
        createAgreementRequest.authDesignation = 'Designation';
        createAgreementRequest.authEmailAddress = 'auth@example.com';
        createAgreementRequest.bankAccName = 'Bank Account Name';
        createAgreementRequest.bankAccNum = '123456789';
        createAgreementRequest.bankName = 'Bank Name';
        createAgreementRequest.bankBranch = 'Branch';
        createAgreementRequest.bankAddress = 'Bank Address';
        createAgreementRequest.bankIBAN = 'IBAN12345';
        createAgreementRequest.bankSwift = 'SWIFT12345';
        createAgreementRequest.bankSort = 'SORT12345';
        createAgreementRequest.bankIFSC = 'IFSC12345';
        createAgreementRequest.bankCurrency = 'USD';
        createAgreementRequest.licensedType = 'Licensed Type';
        createAgreementRequest.brokerType = 'Broker Type';
        createAgreementRequest.interestedCountries = 'Country1, Country2';
        createAgreementRequest.residentCivilNo = 'RCN12345';
        createAgreementRequest.reraNumber = 'RERA12345';
        
        OracleCallouts.CreateAgreement(new List<OracleCalloutsWrapper.CreateAgreement>{createAgreementRequest});
        
        Test.stopTest();
    }

    @isTest
    static void testReverseReceipt() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();

        OracleCalloutsWrapper.reverseReceipt reverseReceiptRequest = new OracleCalloutsWrapper.reverseReceipt();
        reverseReceiptRequest.ouName = 'OrgUnit1';
        reverseReceiptRequest.oracleReceiptId = 'RCP001';
        reverseReceiptRequest.glDate = '2024-05-21';
        reverseReceiptRequest.reversalDate = '2024-05-22';
        
        OracleCallouts.ReverseReceipt(new List<OracleCalloutsWrapper.reverseReceipt>{reverseReceiptRequest});
        
        Test.stopTest();
    }
    
    class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }
    class RestOracleMock implements HttpCalloutMock {
        public String type;
		public RestOracleMock(String type){
            this.type = type;
            
        }
        public HTTPResponse respond(HTTPRequest req) {
            //String fullJson = '{"access_token":"64fr37423"}';
            Integer i=0;
            if(type == 'type'){
                i++;
                type = ' ';
                HTTPResponse res = new HTTPResponse();
                //res.setBody(fullJson);
                res.setBody('{"token":"64fkl37423' +i+'"}');
                res.setStatusCode(200);
                return res;
            }
            else{
                type = 'token';
                HTTPResponse res = new HTTPResponse();
                //res.setBody(fullJson);
                res.setBody('[{"retStatus":"S","retMessage":"Receipts applied"}]');
                res.setStatusCode(200);
                return res;
                
            }
            
        }
    }  
}