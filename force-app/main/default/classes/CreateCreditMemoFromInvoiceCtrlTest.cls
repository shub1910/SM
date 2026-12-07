@isTest
public class CreateCreditMemoFromInvoiceCtrlTest {
    @testsetup
    public static void createData() {
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'Oman';
        projList[0].Project_Currency__c = 'OMR';
        projList[0].Project_Code__c = 'OM_AIDAA';
        insert projList;

        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;

        Transaction_Type__c transactionType1 = new Transaction_Type__c(
            Transaction_Type_ID__c = 'TxnType123',
            SF_Transaction_Type_Name__c = 'Payment plan Invoices',
            AR_Transaction_Type_Name__c = '112233-INV-PPI',
            Project__c = projList[0].Id
        );
        insert transactionType1;
        
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,true);
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,InvList[0].Id,sbList[0].Id,1,true);
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(CusUnitList[0].Id, sbList[0].Id, 1, false);
        invoiceList[0].Oracle_Invoice__c = '234567';
        insert invoiceList;
        
        List<Invoice_Item__c> invLinList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 2, true);
    }
    
    @isTest
    public static void test01_getInvoiceLineItemByInvoiceId() {
        Test.startTest();
        Project__c projectRec = [SELECT Id FROM Project__c LIMIT 1];
        Invoice__c invoiceRec = [SELECT Id FROM Invoice__c LIMIT 1];
        List<Transaction_Type__c> updatedTransactionTypes = [SELECT Id, Transaction_Type_ID__c, SF_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Transaction_Type_ID__c = 'TxnType123'];
        CreateCreditMemoFromInvoiceController.getInvoiceLineItemByInvoiceId(invoiceRec.Id);
        CreateCreditMemoFromInvoiceController.getTransactionTypes(projectRec.Id);
        CreateCreditMemoFromInvoiceController.getTransactionTypeDetails(updatedTransactionTypes[0].Id);
        Test.stopTest();
    }
    
    @isTest
    public static void test02_createCreditMemo() {
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Invoice__c invoiceRec = [SELECT Id FROM Invoice__c LIMIT 1];
        List<Invoice_Item__c> lineItemList = [SELECT Id FROM Invoice_Item__c LIMIT 2];
        List<Transaction_Type__c> updatedTransactionTypes = [SELECT Id, Transaction_Type_ID__c, SF_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Transaction_Type_ID__c = 'TxnType123'];

        List<CreateCreditMemoFromInvoiceController.InvoiceLineItemWrapper> invoiceListWrapper = CreateCreditMemoFromInvoiceController.getInvoiceLineItemByInvoiceId(invoiceRec.Id);
        for(CreateCreditMemoFromInvoiceController.InvoiceLineItemWrapper wrapperRec : invoiceListWrapper) {
            wrapperRec.selectedTransactionTypeId = updatedTransactionTypes[0].Id;
            wrapperRec.selectedTransactionType = updatedTransactionTypes[0].SF_Transaction_Type_Name__c;
        }

        String invoiceListWrapperString = Json.serialize(invoiceListWrapper);

        List<CreateCreditMemoFromInvoiceController.resInvoiceListWrapper> invData = new List<CreateCreditMemoFromInvoiceController.resInvoiceListWrapper>();
        for(Invoice_Item__c lineItemRec : lineItemList) {
            CreateCreditMemoFromInvoiceController.resInvoiceListWrapper obj = new CreateCreditMemoFromInvoiceController.resInvoiceListWrapper();
            obj.itemId = lineItemRec.Id;
            obj.adjAmount = 10;
            invData.add(obj);
        }

        CreateCreditMemoFromInvoiceController.createCreditMemo(invoiceRec.Id, invData, 100, invoiceListWrapperString);
        Test.stopTest();

        List<Credit_Memo__c> creditMemos = [SELECT Id, Name,Transaction_Type__c,Transaction_Type1__c FROM Credit_Memo__c];
        System.Debug('RN creditMemos '+creditMemos);
        System.assertEquals(1, creditMemos.size(), 'One credit memo should be created');
        //System.assertEquals(updatedTransactionTypes[0].Id, creditMemos[0].Transaction_Type__c, 'Transaction type should match');
    }

    @isTest
    public static void test03_singleItemCreationAndNegativeAmountValidation() {
        Invoice__c invoiceRec = [SELECT Id FROM Invoice__c LIMIT 1];
        List<Invoice_Item__c> lineItemList = [SELECT Id FROM Invoice_Item__c LIMIT 2];

        CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper singleItemReq = new CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper();
        singleItemReq.invoiceRecordId = invoiceRec.Id;
        singleItemReq.totalAmount = 100;
        singleItemReq.invoiceItemIdToAmountMap = new Map<Id, Decimal>{
            lineItemList[0].Id => 10
        };

        CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper negativeAmountReq = new CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper();
        negativeAmountReq.invoiceRecordId = invoiceRec.Id;
        negativeAmountReq.totalAmount = -100;
        negativeAmountReq.invoiceItemIdToAmountMap = new Map<Id, Decimal>{
            lineItemList[0].Id => 10,
            lineItemList[1].Id => 20
        };

        Test.startTest();
        List<Credit_Memo__c> singleItemResult = CreateCreditMemoFromInvoiceController.createCreditMemoAndItem(
            new List<CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper>{singleItemReq}
        );
        Boolean negativeAmountRejected = false;
        try {
            CreateCreditMemoFromInvoiceController.createCreditMemoAndItem(
                new List<CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper>{negativeAmountReq}
            );
        } catch (DmlException ex) {
            negativeAmountRejected = true;
            System.assert(ex.getMessage().contains('Application Ammount can not be negative'), ex.getMessage());
        }
        Test.stopTest();

        System.assertEquals(1, singleItemResult.size(), 'Credit memo should be created for one invoice item');
        System.assert(negativeAmountRejected, 'The production validation rule must reject negative Applied Amount.');
        System.assertEquals(1, [SELECT COUNT() FROM Credit_Memo__c], 'Only the valid request must create a credit memo.');
        System.assertEquals(1, [SELECT COUNT() FROM Credit_Memo_Item__c], 'The valid single-item request must create its item.');
    }
    
    @isTest
    static void testParkingCommonVatWithPayableInsertedFirst() {
        assertParkingHeaderVat(true, 1);
    }

    @isTest
    static void testParkingCommonVatWithRevenueInsertedFirst() {
        assertParkingHeaderVat(false, 1);
    }

    @isTest
    static void testParkingCommonVatUsesPartialCredit() {
        assertParkingHeaderVat(true, 0.5);
    }

    private static void assertParkingHeaderVat(Boolean payableFirst, Decimal portion) {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id, Sales_Booking__c = unit.Sales_Booking__c,
            Invoice_Item_type__c = 'Car Park Invoice', Currency__c = 'OMR'
        );
        insert invoice;
        Invoice_Item__c revenue = new Invoice_Item__c(
            Invoice__c = invoice.Id, Item_Type__c = 'Car Park Invoice Revenue',
            Due_Amount_Number__c = 28846.15, VAT__c = 5
        );
        Invoice_Item__c payable = new Invoice_Item__c(
            Invoice__c = invoice.Id, Item_Type__c = 'Car Park Invoice Payable',
            Due_Amount_Number__c = 1153.85, VAT__c = 5
        );
        List<Invoice_Item__c> sourceItems = payableFirst
            ? new List<Invoice_Item__c>{payable, revenue} : new List<Invoice_Item__c>{revenue, payable};
        insert sourceItems;
        CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper req = new CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper();
        req.invoiceRecordId = invoice.Id;
        req.totalAmount = 31500 * portion;
        req.invoiceItemIdToAmountMap = new Map<Id, Decimal>{revenue.Id => 30288.46 * portion, payable.Id => 1211.54 * portion};

        Test.startTest();
        List<Credit_Memo__c> created = CreateCreditMemoFromInvoiceController.createCreditMemoAndItem(
            new List<CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper>{req}
        );
        Test.stopTest();

        System.assertEquals(1, created.size());
        Credit_Memo__c cm = [SELECT Vat__c, VAT_Amount__c, Applied_Amount_Number__c,
                                   Credit_Amount_Number__c, Credit_Amount_inclusive_vat__c
                            FROM Credit_Memo__c WHERE Id = :created[0].Id];
        System.assertEquals(5, cm.Vat__c, 'Both items use the common VAT rate regardless of processing order.');
        System.assertEquals(1500 * portion, cm.VAT_Amount__c, 'Header VAT must include both Revenue and Payable.');
        System.assertEquals(req.totalAmount, cm.Applied_Amount_Number__c);
        System.assertEquals(30000 * portion, cm.Credit_Amount_Number__c,
            'Parking credit must use the existing total amount and common header VAT calculation.');
        System.assertEquals(31500 * portion, cm.Credit_Amount_inclusive_vat__c,
            'Parking credit including VAT must equal the requested gross amount.');
        List<Credit_Memo_Item__c> items = [SELECT Item_Type__c, Amount__c, VAT__c, VAT_Amount__c
                                        FROM Credit_Memo_Item__c WHERE Credit_Memo__c = :cm.Id];
        System.assertEquals(2, items.size());
        for (Credit_Memo_Item__c item : items) {
            Boolean isRevenue = item.Item_Type__c == 'Car Park Invoice Revenue';
            Decimal expectedNet = portion == 1
                ? (isRevenue ? 28846.15 : 1153.85)
                : (isRevenue ? 14423.08 : 576.92);
            System.assertEquals(expectedNet, item.Amount__c.setScale(2, RoundingMode.HALF_UP));
            System.assertEquals(5, item.VAT__c);
            System.assertEquals((expectedNet * 0.05).setScale(2, RoundingMode.HALF_UP),
                item.VAT_Amount__c.setScale(2, RoundingMode.HALF_UP));
        }

        update new Credit_Memo__c(Id = cm.Id, Exchange_Rate__c = 2);
        System.assertEquals(3000 * portion, [SELECT VAT_Amount__c FROM Credit_Memo__c WHERE Id = :cm.Id].VAT_Amount__c,
            'The common header VAT formula must retain conversion to Project Currency.');
    }

    @isTest
    static void testNonParkingCreationKeepsExistingNetAmountCalculation() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id, Sales_Booking__c = unit.Sales_Booking__c,
            Invoice_Item_type__c = 'Oqood Invoice', Currency__c = 'OMR'
        );
        insert invoice;
        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c = invoice.Id, Item_Type__c = 'Oqood Invoice', Due_Amount_Number__c = 100, VAT__c = 5
        );
        insert item;
        CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper req = new CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper();
        req.invoiceRecordId = invoice.Id;
        req.totalAmount = 105;
        req.invoiceItemIdToAmountMap = new Map<Id, Decimal>{item.Id => 105};

        Test.startTest();
        List<Credit_Memo__c> created = CreateCreditMemoFromInvoiceController.createCreditMemoAndItem(
            new List<CreateCreditMemoFromInvoiceController.CreditMemoRequestWrapper>{req}
        );
        Test.stopTest();

        Credit_Memo__c cm = [SELECT Credit_Amount_Number__c, Applied_Amount_Number__c, Vat__c, VAT_Amount__c,
                                   Credit_Amount_inclusive_vat__c FROM Credit_Memo__c WHERE Id = :created[0].Id];
        System.assertEquals(100, cm.Credit_Amount_Number__c);
        System.assertEquals(105, cm.Applied_Amount_Number__c);
        System.assertEquals(5, cm.Vat__c);
        System.assertEquals(5, cm.VAT_Amount__c);
        System.assertEquals(105, cm.Credit_Amount_inclusive_vat__c);
    }

    @isTest
    static void testNonParkingHeaderKeepsExistingVatFormula() {
        assertCommonHeaderVatFormula('Discount');
    }

    @isTest
    static void testParkingHeaderUsesSameCommonVatFormula() {
        assertCommonHeaderVatFormula('Car Park Invoice');
    }

    private static void assertCommonHeaderVatFormula(String memoType) {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Credit_Memo__c cm = new Credit_Memo__c(
            Customer_Unit__c = unit.Id, Credit_Memo_Type__c = memoType, Currency__c = 'OMR',
            Credit_Amount_Number__c = 1000, Vat__c = 5, GL_Date__c = Date.today()
        );
        insert cm;

        Test.startTest();
        insert new Credit_Memo_Item__c(Credit_Memo__c = cm.Id, Item_Type__c = 'Car Park Invoice Revenue', Amount__c = 30000, VAT__c = 5);
        Test.stopTest();

        cm = [SELECT VAT_Amount__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(50, cm.VAT_Amount__c, 'Header VAT must use Credit Amount times VAT rather than Revenue item VAT.');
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
}
