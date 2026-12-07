@isTest
public class ConvertReceiptToIdentifiedTest {
    @testsetup
    public static void createData() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'Oman';
        projList[0].Project_Currency__c = 'OMR';
        projList[0].Project_Code__c = 'OM_AIDAA';
        insert projList;
        
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,InvList[0].Id,sbList[0].Id,1,true);
        insert new Calling_List__c(
            Account__c = accList[0].Id,
            Customer_Unit__c = CusUnitList[0].Id,
            OwnerId = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByDeveloperName()
                .get('Collection_List')
                .getRecordTypeId()
        );
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(CusUnitList[0].Id, sbList[0].Id, 1, false);
        invoiceList[0].Oracle_Invoice__c = '234567';
        insert invoiceList;
        
        List<Invoice_Item__c> invLinList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
       // List<Credit_Memo__c> creditMemoList = TestDataFactoryClass.createCreditMemo(CusUnitList[0].Id,1,true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(CusUnitList[0].Id, sbList[0].Id, 1, false);
        List<Receipt__c> recList1 = createReceiptLst(CusUnitList[0].Id, sbList[0].Id, 1, true,'Bank Transfer');
        List<Receipt__c> recList2 = createReceiptLst(CusUnitList[0].Id, sbList[0].Id, 1, true,'Cheque');
        recList[0].Oracle_Number__c = '56890';
        insert recList;
    }
    
     public static List<Receipt__c> createReceiptLst(Id unitId, Id salesBookingId, Integer noOfRecords, Boolean isInsert, String mode) {
        List<Receipt__c> receiptList = new List<Receipt__c>();
        for (Integer i = 0; i < noOfRecords; i++) {
            Receipt__c receipt = new Receipt__c();
            receipt.Customer_Unit__c = unitId;
            receipt.Receipt_Category__c = 'DP';
            receipt.Receipt_Amount_Number__c = 100; 
            receipt.Receipt_Date__c = System.today();
            receipt.Mode_of_Payment__c = mode;
            receipt.Currency__c = 'AED';
            receipt.Sales_Booking__c = salesBookingId;
            receiptList.add(receipt);
        }
        if (isInsert) {
            Insert receiptList;
        }
        return receiptList;
    }
    
    
    @isTest
    public static void test01_getCustomerUnit() {
        Test.startTest();
        Customer_Unit__c unitRec = [SELECT Id,Account__c FROM Customer_Unit__c LIMIT 1];
        ConvertReceiptToIdentified.getCustomerUnit(unitRec.Id);
        String missingCustomerUnitId = String.valueOf(unitRec.Id).left(3) + '000000000001';
        Customer_Unit__c missingUnit = ConvertReceiptToIdentified.getCustomerUnit(missingCustomerUnitId);
        Test.stopTest();

        System.assertEquals(null, missingUnit.Id, 'Missing customer unit lookup should return an empty record');
    }
    
    // @isTest
    // public static void test02_updateReceiptToIdentified() {
    //     Test.startTest();
    //     Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c,Account__c FROM Customer_Unit__c LIMIT 1];
    //     Receipt__c receiptRec = [SELECT Id FROM Receipt__c LIMIT 1];
    //     ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec.Id, unitRec,2.5, 'No', false);
    //     Receipt__c receiptRec1 = [SELECT Id FROM Receipt__c where Mode_of_Payment__c = 'Bank Transfer' LIMIT 1];
    //     ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec1.Id, unitRec, 2.5, 'No', false);
    //     Receipt__c receiptRec2 = [SELECT Id FROM Receipt__c where Mode_of_Payment__c = 'Cheque' LIMIT 1];
    //     ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec2.Id, unitRec, 2.5, 'No', false);
    //     Test.stopTest();
    // }
    
    @isTest
    public static void test03_createReceiptToIdentified() {
        Test.startTest();
        List<Customer_Unit__c> unitRecList = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c];
        
        Receipt__c receiptRec = [SELECT Id FROM Receipt__c LIMIT 1];
        ConvertReceiptToIdentified.createReceiptToIdentified(receiptRec.Id, unitRecList, JSON.serialize(unitRecList));
        
        ConvertReceiptToIdentified.Result obj = new ConvertReceiptToIdentified.Result();
        obj.accountList = new List<Account>();
        obj.inventoryList = new List<Inventory__c>();
        Test.stopTest();
    }

    @isTest
    public static void testCreateReceiptToIdentifiedInvalidInputAndChequeClone() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c chequeReceipt = [
            SELECT Id
            FROM Receipt__c
            WHERE Mode_of_Payment__c = 'Cheque'
            LIMIT 1
        ];

        List<Object> receiptSplitData = new List<Object>{
            new Map<String, Object>{
                'id' => unitRec.Id,
                'receiptAmount' => 75,
                'glDate' => String.valueOf(Date.today())
            }
        };

        Test.startTest();
        ConvertReceiptToIdentified.Result invalidResult =
            ConvertReceiptToIdentified.createReceiptToIdentified(chequeReceipt.Id, new List<Customer_Unit__c>(), '[]');
        ConvertReceiptToIdentified.Result chequeResult =
            ConvertReceiptToIdentified.createReceiptToIdentified(
                chequeReceipt.Id,
                new List<Customer_Unit__c>{ unitRec },
                JSON.serialize(receiptSplitData)
            );
        Test.stopTest();

        System.assertEquals('Invalid input parameters.', invalidResult.successOrErrorMsg);
        System.assertNotEquals(null, chequeResult.responseMsg);
        System.assertNotEquals(null, chequeResult.successOrErrorMsg);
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
    
    @isTest
    public static void test02_updateReceiptToIdentifiedCrossLimit() {
        Test.startTest();
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c,Account__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c receiptRec = [SELECT Id FROM Receipt__c LIMIT 1];
        ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec.Id, unitRec, 2.5, 'No', 'No', null);
        Receipt__c receiptRec1 = [SELECT Id FROM Receipt__c where Mode_of_Payment__c = 'Bank Transfer' LIMIT 1];
        ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec1.Id, unitRec, 2.5, 'No', 'No', null);
        Receipt__c receiptRec2 = [SELECT Id FROM Receipt__c where Mode_of_Payment__c = 'Cheque' LIMIT 1];
        receiptRec2.Crossed_Unidentified_Limit__c = true;
        update receiptRec2;
        ConvertReceiptToIdentified.Result crossedLimitResult =
            ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec2.Id, unitRec, 2.5, 'No', 'No', null);
        Test.stopTest();

        List<Case> receiptAllocationCases = [
            SELECT Id, Status, RecordType.DeveloperName
            FROM Case
            WHERE Receipt__c = :receiptRec2.Id
            AND RecordType.DeveloperName = 'Receipt_Allocation'
        ];
        List<Case> dueDiligenceCases = [
            SELECT Id
            FROM Case
            WHERE Receipt__c = :receiptRec2.Id
            AND RecordType.DeveloperName = 'Receipt_under_Due_Diligence'
        ];

        System.assertEquals('success', crossedLimitResult.responseMsg, 'Crossed limit receipt should create RA case successfully');
        System.assertEquals(1, receiptAllocationCases.size(), 'Crossed limit receipt should create Receipt Allocation case');
        System.assertEquals('Pending with Finance Manager', receiptAllocationCases[0].Status, 'Crossed limit RA case should go to Finance Manager');
        System.assertEquals(0, dueDiligenceCases.size(), 'Crossed limit receipt should not create Due Diligence case');
    }

    @isTest
    public static void testUpdateReceiptMarksKycDueWithoutAccount() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Customer_Unit__c unitWithoutAccount = new Customer_Unit__c(
            Id = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c
        );
        Receipt__c receiptRec = new Receipt__c(
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Cash',
            Unidentified__c = true
        );
        insert receiptRec;

        Test.startTest();
        ConvertReceiptToIdentified.Result res =
            ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec.Id, unitWithoutAccount, null, 'No', 'No', null);
        Test.stopTest();

        Receipt__c updatedReceipt = [
            SELECT Id, Customer_KYC_Due__c, Customer_Unit__c, Sales_Booking__c
            FROM Receipt__c
            WHERE Id = :receiptRec.Id
        ];

        System.assertEquals('success', res.responseMsg);
        System.assertEquals(true, updatedReceipt.Customer_KYC_Due__c);
        System.assertEquals(unitRec.Id, updatedReceipt.Customer_Unit__c);
        System.assertEquals(unitRec.Sales_Booking__c, updatedReceipt.Sales_Booking__c);
    }

    @isTest
    public static void testCheckUpdatedReceiptAmountSameCurrency() {
        Customer_Unit__c unitRec = [
            SELECT Id, Sales_Booking__c, Sales_Booking__r.Project__r.Project_Currency__c
            FROM Customer_Unit__c
            LIMIT 1
        ];
        Receipt__c receiptRec = new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Receipt_Amount_Number__c = 500,
            Receipt_Date__c = System.today(),
            Currency__c = unitRec.Sales_Booking__r.Project__r.Project_Currency__c
        );
        insert receiptRec;

        Test.startTest();
        ConvertReceiptToIdentified.checkUpdatedReceiptAmount(new Set<Id>{ receiptRec.Id });
        Test.stopTest();

        Receipt__c updatedReceipt = [
            SELECT Id, Exchange_Rate__c, Exchange_Rate_Date__c
            FROM Receipt__c
            WHERE Id = :receiptRec.Id
        ];
        System.assertEquals(1, updatedReceipt.Exchange_Rate__c);
        System.assertEquals(Date.today(), updatedReceipt.Exchange_Rate_Date__c);
    }

    // Added By Akshay - Cover AML Threshold Blocking
    @isTest
    public static void testConvertDoesNotApplyThresholdWhenTotalExceedsLimit() {
        Test.startTest();
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c, Account__c FROM Customer_Unit__c LIMIT 1];
        
        List<Receipt__c> tpReceipts = new List<Receipt__c>();
        tpReceipts.add(new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'Yes',
            Receipt_Amount_Number__c = 30000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED',
            Unidentified__c = false,
            Is_Converted_To_Identified__c = true,
            AML_Case_Status__c = 'In-Progress'
        ));
        tpReceipts.add(new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'Yes',
            Receipt_Amount_Number__c = 20000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED',
            Unidentified__c = false,
            Is_Converted_To_Identified__c = true,
            AML_Case_Status__c = 'In-Progress'
        ));
        insert tpReceipts;
        
        Receipt__c blockingReceipt = new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'No',
            Third_Party_Validation_Requested__c = true,
            Receipt_Amount_Number__c = 10000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED'
        );
        insert blockingReceipt;
        
        ConvertReceiptToIdentified.Result res = ConvertReceiptToIdentified.updateReceiptToIdentified(blockingReceipt.Id, unitRec, 0, 'No', 'Yes', 'Test Third Party');
        
        Receipt__c updatedReceipt = [
            SELECT Id, Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c,
                   Is_Receipt_Not_Realized__c, AML_Case_Status__c
            FROM Receipt__c
            WHERE Id = :blockingReceipt.Id
        ];
        Test.stopTest();

        System.assertEquals('success', res.responseMsg, 'Convert button should still finish successfully');
        System.assertEquals(false, updatedReceipt.Is_Converted_To_Identified__c, 'Threshold runs on task completion, not on convert');
        System.assertEquals(false, updatedReceipt.Sync_Receipt_to_Oracle__c, 'Receipt should not sync before task completion');
        System.assertEquals(false, updatedReceipt.Is_Receipt_Not_Realized__c, 'Receipt should not be blocked before task completion');
        System.assertEquals('In-Progress', updatedReceipt.AML_Case_Status__c, 'Convert flow should create an AML case for third-party receipts');
    }

    @isTest
    public static void testConvertDoesNotApplyThresholdOnFourthReceipt() {
        Test.startTest();
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c, Account__c FROM Customer_Unit__c LIMIT 1];

        List<Receipt__c> tpReceipts = new List<Receipt__c>();
        for (Integer i = 0; i < 3; i++) {
            tpReceipts.add(new Receipt__c(
                Customer_Unit__c = unitRec.Id,
                Sales_Booking__c = unitRec.Sales_Booking__c,
                Third_Party__c = 'Yes',
                Receipt_Amount_Number__c = 1000,
                Receipt_Date__c = System.today(),
                Currency__c = 'AED',
                Unidentified__c = false,
                Is_Converted_To_Identified__c = true,
                AML_Case_Status__c = 'In-Progress'
            ));
        }
        insert tpReceipts;

        Receipt__c fourthReceipt = new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'No',
            Third_Party_Validation_Requested__c = true,
            Receipt_Amount_Number__c = 30000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED'
        );
        insert fourthReceipt;

        ConvertReceiptToIdentified.Result fourthResult = ConvertReceiptToIdentified.updateReceiptToIdentified(fourthReceipt.Id, unitRec, 0, 'No', 'Yes', 'Test Third Party');

        Receipt__c updatedFourthReceipt = [
            SELECT Id, Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c,
                   Is_Receipt_Not_Realized__c, AML_Case_Status__c
            FROM Receipt__c
            WHERE Id = :fourthReceipt.Id
        ];
        Test.stopTest();

        System.assertEquals('success', fourthResult.responseMsg, 'Fourth receipt convert should finish successfully');
        System.assertEquals(false, updatedFourthReceipt.Is_Converted_To_Identified__c, 'Threshold runs on task completion, not on convert');
        System.assertEquals(false, updatedFourthReceipt.Sync_Receipt_to_Oracle__c, 'Receipt should not sync before task completion');
        System.assertEquals(false, updatedFourthReceipt.Is_Receipt_Not_Realized__c, 'Receipt should not be blocked before task completion');
        System.assertEquals('In-Progress', updatedFourthReceipt.AML_Case_Status__c, 'Convert flow should create an AML case for third-party receipts');
    }

    @isTest
    public static void testConvertWithThirdPartyWaitsForTaskCompletion() {
        Test.startTest();
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c, Account__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c receiptRec = new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'No',
            Third_Party_Validation_Requested__c = true,
            Receipt_Amount_Number__c = 30000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED'
        );
        insert receiptRec;

        ConvertReceiptToIdentified.Result res = ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec.Id, unitRec, 0, 'No', 'Yes', 'Test Third Party');

        Receipt__c updatedReceipt = [
            SELECT Id, Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c,
                   Is_Receipt_Not_Realized__c, AML_Case_Status__c, Third_Party_Customer_Name__c
            FROM Receipt__c
            WHERE Id = :receiptRec.Id
        ];
        Test.stopTest();

        System.assertEquals('success', res.responseMsg, 'Convert button should finish successfully');
        System.assertEquals(false, updatedReceipt.Is_Converted_To_Identified__c, 'Receipt should not be converted before task completion');
        System.assertEquals(false, updatedReceipt.Sync_Receipt_to_Oracle__c, 'Third-party receipt should not sync before task completion');
        System.assertEquals(false, updatedReceipt.Is_Receipt_Not_Realized__c, 'Receipt should not be marked not realized before task completion');
        System.assertEquals('Test Third Party', updatedReceipt.Third_Party_Customer_Name__c, 'Third-party customer name should be saved');
        System.assertEquals('In-Progress', updatedReceipt.AML_Case_Status__c, 'Convert flow should create an AML case for third-party receipts');
    }

    @isTest
    public static void testThirdPartyNameIsCopiedToReceiptAllocationCase() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c, Account__c FROM Customer_Unit__c LIMIT 1];
        Calling_List__c collectionList = new Calling_List__c(
            Account__c = unitRec.Account__c,
            Customer_Unit__c = unitRec.Id,
            OwnerId = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByDeveloperName()
                .get('Collection_List').getRecordTypeId()
        );
        insert collectionList;

        Receipt__c receiptRec = new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'No',
            Third_Party_Validation_Requested__c = false,
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED'
        );
        insert receiptRec;

        Test.startTest();
        ConvertReceiptToIdentified.Result res =
            ConvertReceiptToIdentified.updateReceiptToIdentified(receiptRec.Id, unitRec, 0, 'No', 'Yes', 'Test Third Party');
        Test.stopTest();

        Case receiptAllocationCase = [
            SELECT Id, Customer_Representative_Name__c
            FROM Case
            WHERE Receipt__c = :receiptRec.Id
            AND RecordType.Name = 'Receipt Allocation'
            LIMIT 1
        ];

        System.assertEquals('success', res.responseMsg);
        System.assertEquals('Test Third Party', receiptAllocationCase.Customer_Representative_Name__c);
    }
    
    @isTest
    static void testValidateSRExists() {
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];

        Test.startTest();
        List<Case> resultCases = ConvertReceiptToIdentified.validateSR_Exists(testReceipt.Id);
        Test.stopTest();

        System.assertEquals(0, resultCases.size(), 'Should return no open SR case when none exists');
    }
    
    @isTest
    static void testCCPaymentCrossLimit() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c,Account__c FROM Customer_Unit__c LIMIT 1];
        
        Receipt__c ccReceipt = new Receipt__c(
            Customer_Unit__c = unitRec.Id,
            Sales_Booking__c = unitRec.Sales_Booking__c,
            Third_Party__c = 'No',
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = System.today(),
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Credit Card',
            Crossed_Unidentified_Limit__c = true
        );
        insert ccReceipt;
        
        Test.startTest();
        ConvertReceiptToIdentified.updateReceiptToIdentified(ccReceipt.Id, unitRec, 2.5, 'Yes', 'No', null);
        Test.stopTest();
        
        Receipt__c updatedReceipt = [SELECT Id, Service_Charge_Percent__c, Charges_Born_By_Customer__c FROM Receipt__c WHERE Id = :ccReceipt.Id];
        System.assertEquals(2.5, updatedReceipt.Service_Charge_Percent__c, 'Service charge percent should be set');
    }
}