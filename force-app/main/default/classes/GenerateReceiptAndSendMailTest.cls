@isTest
private class GenerateReceiptAndSendMailTest {
    
    @testSetup
    static void setupTestData() {
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        List<Buyer__c> buyerList=TestDataFactoryClass.createBuyer(1,true, sbList[0].Id);
        List<Case> caseList = TestDataFactoryClass.createCase(1, false, sbList[0].Id);
        caseList[0].Property_Status__c='Offplan';
        caseList[0].Existing_Customer_Unit__c=csuList[0].Id;
        caseList[0].Is_SPA_Generated__c=true;
        caseList[0].Letter_of_Undertaking__c=true;
        caseList[0].Collect_Documents__c=true;
        caseList[0].Is_NOC_Generated__c=true;
        insert caseList;
        
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;
        
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = csuList[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c=true,
            Sales_Booking__c=sbList[0].Id
        );
        insert selectedPaymentPlan;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            VAT__c = 0.00
        );
        insert pli;
        
        Customer_Unit_Other_Charges__c cuc=new Customer_Unit_Other_Charges__c();
        cuc.Sales_Booking__c=sbList[0].Id;
        cuc.Customer_Unit__c=csuList[0].Id;
        cuc.Type__c='Amount';
        cuc.Rate__c=0;
        cuc.Charges_Name__c='Registration Fees';
        cuc.Amount__c=5000;
        cuc.VAT_Rate__c=0;
        insert cuc;
        
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, true);
        PDC__c pdc = new PDC__c(Customer_Unit__c = csuList[0].Id, Inventory_cheque_status__c = 'Hold');
        insert pdc;
        //List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cheque';
        recList1[0].Cheque_Type__c='PDC';
        insert recList1;
    }

    @isTest
    static void testSendReceiptForRecord() {
        // Fetch test receipt
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];

        Test.startTest();
            GenerateReceiptAndSendMail.sendReceiptForRecord(new List<Id>{ testReceipt.Id });
        Test.stopTest();
    }

    @isTest
    static void testSendReceiptBatch() {
        // Fetch test receipt
        RecordType popRT = [SELECT Id FROM RecordType WHERE DeveloperName = 'POP' LIMIT 1];
        
        
        Receipt__c receipt = new Receipt__c(
            Approved_By_Finance__c = true,
            Oracle_Receipt_Status__c = 'CLEARED',
            Bank_Transaction__c = null
        );
        insert receipt;

        Case testCase = new Case(
            Subject = 'Test Case',
            Status = 'Open',
            RecordTypeId = popRT.Id,
            Receipt__c = receipt.Id
        );
        insert testCase;


        Test.startTest();
            SendReceiptMailBatch batch = new SendReceiptMailBatch();
            Database.executeBatch(batch, 1);
        Test.stopTest();
    }
}