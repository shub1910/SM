@isTest
public class CreateEOIReceiptCtrlTest {
    @testSetup
    public static void createData() {
        Test.setMock(HttpCalloutMock.class, new RestMock());
        
        
        Currency_Conversion_Rate__c cur = new Currency_Conversion_Rate__c();
        cur.From_Currency__c ='AED';
        cur.To_Currency__c = 'USD';
        cur.Rate_Type__c= 'Samana_Corporate';
        cur.Rate__c =3.14;
        cur.Rate_Date__c = Date.Today();
        insert cur;
        
        
        Project__c proj = new Project__c();
        proj.Project_Code__c = 'TV';
        proj.Project_Currency__c = 'AED';
        insert proj;
        
        Building__c bld = new Building__c();
        bld.Project__c = proj.Id;
        insert bld;
        
        Floor__c fl = new Floor__c();
        fl.Floor_Code__c = 'First';
        fl.Building__c = bld.Id;
        insert fl;
        
        Inventory__c inv = new Inventory__c();
        inv.Building__c = bld.Id;
        inv.Floor__c = fl.Id;
        inv.Unit_Price_Number__c = 55;
        inv.Inventory_Status__c = 'Reserved';
        insert inv;
        
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(First_Name__c = 'Test Booking', Email__c = 'test@example.com',
                                                                 KYC_Done__c = false, SPA_Status__c = 'SPA Generated', Project__c = proj.Id,
                                                                 Grace_Period_Approval_Status__c = 'Approved');
        insert testSalesBooking;
        
        Customer_Unit__c cu =  new Customer_Unit__c();
        cu.Inventory__c = inv.Id;
        cu.Project__c = proj.Id;
        cu.Sales_Booking__c = testSalesBooking.Id;
        insert cu;
        
        Buyer__c buyerRec = new Buyer__c();
        buyerRec.Name = 'test';
        buyerRec.First_Name__c = 'test';
        buyerRec.Last_Name__c = 'test';
        buyerRec.Sales_Booking__c = testSalesBooking.Id;
        buyerRec.Email__c = 'test@test.com';
        buyerRec.Primary_Party__c = true;
        buyerRec.Mobile__c = '9373958422';
        INSERT buyerRec;
        
        Transaction_Type__c testTransactionType = new Transaction_Type__c(Project__c = proj.Id, Usage_Type__c = 'All', 
                                                                          VAT_Code__c = 'OMAN ZERO PC', VAT_Rate__c = 5,
                                                                          Billing_Line__c = 'Regis Fees', Memo_Line_Name__c = 'Registration Fees');
        insert testTransactionType;
        
        Other_Charges__c testOrtherCharges = new Other_Charges__c(Project__c = proj.Id, Charges_Name__c = 'Registration Fees', 
                                                                  Calculation_Type__c = '% of Basic', Rate__c = 4, Default_Flag__c = true);
        insert testOrtherCharges;
        
        Invoice__c testInvoice = new Invoice__c(Invoice_Description__c = 'Registration Fees', Sales_Booking__c = testSalesBooking.Id,
                                                Customer_Unit__c = cu.Id);
        insert testInvoice;
        
        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(Paid_Amount__c = 10000, Due_Amount_Number__c = 50000, Invoice__c = testInvoice.Id);
        insert testInvoiceItem;
        
        Payment_Plan__c payp = new Payment_Plan__c(Name = 'Test Payment', Active__c = true, Building__c = bld.Id, Project__c = proj.Id);
        insert payp;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Customer_Unit__c = cu.Id, Discount__c = 10, Payment_Plan__c = payp.Id, Sales_Booking__c = testSalesBooking.Id);
        insert spp;
        
        Payment_Line_Item__c plp = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id, Installment__c= 'DP');
        insert plp;
        
        //List<Agency__c> agencies = TestDataFactoryClass.createAgencies(1, true);
        string recordTypeId = Schema.SObjectType.Agency__c.getRecordTypeInfosByName().get('Individual').getRecordTypeId();
        Agency__c testAgency = new Agency__c(Name = 'Test Agency', 
                                             Status__c = 'ONHOLD', 
                                             //Remarks__c = 'Initial remarks',
                                             Email__c = 'testing@testing.com',
                                             Phone_Number__c = '121212121',
                                             Agency_Number__c  = 'test',
                                             recordtypeid = recordTypeId);
        insert testAgency;
        List<EOI__c> eois = TestDataFactoryClass.createEOIs(1, true, proj.Id, testAgency.Id);
        List<Receipt__c> receiptList = TestDataFactoryClass.createReceipts(cu.Id, testSalesBooking.Id, 1, TRUE);
        Receipt_Method__c recMethod = new Receipt_Method__c(Name='CDC-AED-ES-1234567891234', 
                                                            Mode_Of_Payment__c ='Credit Card',
                                                            Receipt_Method_ID__c='RCPT1235'
                                                           );
        insert recMethod;
        
    }
    
    @isTest
    public static void test01() {
        String modeOfPayment = 'Cash';
        Double depositAmount = 1000.00;
        String receiptMethodId = 'Method999';
        String receiptMethodName = 'Cash Payment';
        
        // Call the method to be tested (ensure that the future method is invoked)
        Test.setMock(HttpCalloutMock.class, new RestMock());
        
        List<Project__c> projectList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Agency__c> agencies = TestDataFactoryClass.createAgencies(1, true);
        List<EOI__c> eois = [SELECT Id FROM EOI__c];//TestDataFactoryClass.createEOIs(1, true, projectList[0].Id, agencies[0].Id);
        List<Sales_Booking__c> salesBookings = [SELECT Id FROM Sales_Booking__c WHERE Email__c = 'test@example.com'];
        //TestDataFactoryClass.createSalesBookingRecord(null,null,null,1,true);
        List<Receipt__c> receiptList = [SELECT Id FROM Receipt__c];//TestDataFactoryClass.createReceipts(null, salesBookings[0].Id, 1, TRUE);
        
        CreateEOIReceiptCtrl.pickListValueDynamically(new EOI__c(), 'Buyer_Type__c');
        CreateEOIReceiptCtrl.getEoiDetails(new List<String>{eois[0].Id});
        CreateEOIReceiptCtrl.getEOItoreceiptDetails(new List<String>{eois[0].Id});
        CreateEOIReceiptCtrl.SaveReceiptdetails(receiptList[0].Id, eois[0].Id, modeOfPayment, depositAmount, receiptMethodId, receiptMethodName);
        CreateEOIReceiptCtrl.getReceiptMethods(projectList[0].Id, modeOfPayment);
        CreateEOIReceiptCtrl.getReceiptMethods(projectList[0].Id, 'Card');
    }
    @isTest
    static void testGetReceiptMethodsByOperatingUnit() {
        // Create test data
        Operating_Units__c operatingUnit = new Operating_Units__c(Name = 'Test Operating Unit');
        insert operatingUnit;
        
        Receipt_Method__c receiptMethod1 = new Receipt_Method__c(
            Name = 'Test Receipt Method 1',
            Mode_Of_Payment__c = 'Cash'
        );
        Receipt_Method__c receiptMethod2 = new Receipt_Method__c(
            Name = 'Test Receipt Method 2',
            Mode_Of_Payment__c = 'Card'
        );
        insert new List<Receipt_Method__c>{ receiptMethod1, receiptMethod2 };
            
            Test.startTest();
        List<Receipt_Method__c> methods = CreateEOIReceiptCtrl.getReceiptMethodsByOperatingUnit(operatingUnit.Id, 'Cash');
        Test.stopTest();
        
    }
    @isTest
    static void testCreateReceipt() {
        // Create test Receipt__c record data
        Receipt__c testReceipt = new Receipt__c(
            Exchange_Rate__c = 1.5
        );
        
        String serializedReceipt = JSON.serialize(testReceipt);
        Receipt_Method__c recMethod  =[SELECT Id, Name, Mode_Of_Payment__c, Receipt_Method_ID__c, Operation_Unit_Name__c FROM Receipt_Method__c];
        
        
        Test.startTest();
        CreateEOIReceiptCtrl.getCorporateRate('USD');
        CreateEOIReceiptCtrl.ResultReceipt result = CreateEOIReceiptCtrl.createReceipt(serializedReceipt, recMethod.Receipt_Method_ID__c,'25000');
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
    @isTest
    static void testCreateReceipt_CatchBlock() {
        
        // Prepare Receipt data
        Receipt__c testReceipt = new Receipt__c(
            Exchange_Rate__c = 1
        );
        
        String serializedReceipt = JSON.serialize(testReceipt);
        
        Receipt_Method__c recMethod = [SELECT Id, Receipt_Method_ID__c FROM Receipt_Method__c LIMIT 1];
        
        Test.startTest();
        
        CreateEOIReceiptCtrl.ResultReceipt result = CreateEOIReceiptCtrl.createReceipt(
            serializedReceipt,
            recMethod.Receipt_Method_ID__c,
            'ABC'   
        );
        
        Test.stopTest();
        
        System.assertEquals('error', result.responseMsg);
        System.assertNotEquals(null, result.IdOrErrorMsg);
    }
}