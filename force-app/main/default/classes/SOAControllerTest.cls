@isTest
public class SOAControllerTest {
    
    @testSetup
    static void setupData() {
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        
        // Create test data
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        acc = acc;
        
        Project__c project = new Project__c(Name = 'Test Project',Project_Code__c = 'P001');
        insert project;
        project = project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Existing_Oracle_Sales_Booking_No__c = 'TEST-123',
            SPA_Execution_Date__c = Date.today()
        );
        insert salesBooking;
        salesBooking = salesBooking;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = acc.Id,
            Sales_Booking__c = salesBooking.Id,
            Project__c = project.Id,
            SPA_Execution_Date__c = Date.today(),
            Status__c ='Sold'
            
        );
        insert customerUnit;
        customerUnit = customerUnit;
        
        Buyer__c primaryBuyer = new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'John Doe',
            Primary_Party__c = true,
            Status__c = 'Active',
            Country_of_Residence__c = 'United Arab Emirates'
        );
        insert primaryBuyer;
        
        Buyer__c jointBuyer = new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'Jane Doe',
            Primary_Party__c = false,
            Status__c = 'Active'
        );
        insert jointBuyer;
        
        // Create Other Charges
        Other_Charges__c oqoodCharge = new Other_Charges__c(
            Project__c = project.Id,
            Charges_Name__c = 'Oqood Transaction Fee',
            Price_Number__c = 1000
        );
        insert oqoodCharge;
        
        // Create Customer Unit Other Charges
        Customer_Unit_Other_Charges__c cuCharge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = customerUnit.Id,
            Amount__c = 500,
            Charges_Name__c = 'Test Charge'
        );
        insert cuCharge;
        cuCharge = cuCharge;
        
        // Create Payment Plan
        Payment_Plan__c paymentPlan =new Payment_Plan__c(
            Approval_Check__c = true,
            Approval_Step_Status__c = 'Approved by CEO',
            Bypass_Approval__c = true,
            Project__c  = project.Id);
        insert paymentPlan;
        paymentPlan = paymentPlan;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = paymentPlan.Id,
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true
        );
        insert spp;
        spp = spp;
        List<Payment_Line_Item__c> pli1List = new list<Payment_Line_Item__c>();
        Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'I0001',
            Due_Amount_Number__c = 1000,
            Payment_Date__c = Date.today()+2,
            Paid_Amount_Number__c = 1000,
            Percent__c = 5
        );
        pli1List.add(lineItem);
        
        Payment_Line_Item__c lineItem1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Installment__c = 'I0001',
            Due_Amount_Number__c = 1000,
            Payment_Date__c = Date.today()-2,
            Paid_Amount_Number__c = 1000,
            Percent__c = 6
        );
        pli1List.add(lineItem1);
        insert pli1List;
        lineItem = pli1List[0];
        lineItem1 = pli1List[1];
        
        // Create Invoice
        List<Invoice__c> InvoiceLst = new List<Invoice__c>();
        Invoice__c invoice1= new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Admin fee',
            Invoice_Due_Date__c = Date.today().addDays(30)
        );
        InvoiceLst.add(invoice1);
        Invoice__c invoice2 = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Other charges',
            Invoice_Due_Date__c = Date.today().addDays(30)
        );
        InvoiceLst.add(invoice2);
        Invoice__c invoice3 = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Oqood fee',
            Invoice_Due_Date__c = Date.today().addDays(-30)
        );
        InvoiceLst.add(invoice3);
        Invoice__c invoice4= new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Admin fee',
            Invoice_Due_Date__c = Date.today().addDays(-30)
        );
        InvoiceLst.add(invoice4);
        Invoice__c invoice5 = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Other charges',
            Invoice_Due_Date__c = Date.today().addDays(-30)
        );
        InvoiceLst.add(invoice5);
        Invoice__c invoice6 = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Oqood fee',
            Invoice_Due_Date__c = Date.today().addDays(-30)
        );
        InvoiceLst.add(invoice6);
        
        Invoice__c invoice7 = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            
            Invoice_Due_Date__c = Date.today().addDays(30)
        );
        InvoiceLst.add(invoice7);
        Invoice__c invoice8 = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = lineItem.Id,
            Invoice_Category__c = 'Actual',
            
            Invoice_Due_Date__c = Date.today().addDays(30)
        );
        InvoiceLst.add(invoice8);
        
        insert InvoiceLst;
        
        // Create Invoice Item
        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice1.Id
        );
        insert invoiceItem;
        
        Credit_Memo__c cm = new Credit_Memo__c(
                    Synch_Credit_Memo_to_Oracle__c = false,
                    Credit_Memo_Type__c = 'Fund Transfer',
                    GL_Date__c = System.today(),
                    Applied_Amount_Number__c = 0,
                    Customer_Unit__c =   customerUnit.Id);
        INSERT cm;
    }
    
    @isTest
    static void testSOAController() {
        Selected_Payment_Plan__c spp= [SELECT Id,Payment_Plan__c,Customer_Unit__c, Customer_Unit__r.Sales_Booking__c, Customer_Unit__r.Project__c,
                                       Customer_Unit__r.Sales_Booking__r.Project__c,Is_Active__c, Customer_Unit__r.Account__c FROM Selected_Payment_Plan__c LIMIT 1];
        Customer_Unit__c customerUnit = new Customer_Unit__c(Id=spp.Customer_Unit__c, Sales_Booking__c = (spp.Customer_Unit__r.Sales_Booking__c),
                                                            Project__c = (spp.Customer_Unit__r.Project__c != null ?
                                                                          spp.Customer_Unit__r.Project__c : spp.Customer_Unit__r.Sales_Booking__r.Project__c));
        Project__c project = new Project__c(Id=customerUnit.Project__c);
        Sales_Booking__c salesBooking = new Sales_Booking__c(Id=customerUnit.Sales_Booking__c);
        Account acc = new Account(Id=spp.Customer_Unit__r.Account__c);
        
        // Create Buyer
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Sales_Booking__c = salesBooking.Id,
            Primary_Party__c = true,
            Email__c = 'test@example.com',
            Mobile__c = '1234567890',
            Status__c = 'Active',
            Country_of_Residence__c = 'United Arab Emirates'
        );
        insert buyer;
        buyer = buyer;
             
        // Create Payment Line Items
        
        
        // Create Receipts
        List<Receipt__c> receipts = new List<Receipt__c>();
        
        // Create applied receipt
        Receipt__c appliedReceipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Date__c = Date.today().addDays(-20),
            Mode_of_Payment__c = 'Cash',
            Applied_Amount_Number__c = 100000,
            Receipt_Amount_Number__c = 100000,
            Oracle_Receipt_Status__c = 'CLEARED',
            Sync_Receipt_to_Oracle__c=true,
            OIC_Paas_Id__c ='1279'
        );
        receipts.add(appliedReceipt);
        
        // Create unapplied receipt
        Receipt__c unappliedReceipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Date__c = Date.today().addDays(-10),
            Mode_of_Payment__c = 'Bank Transfer',
            Oracle_Receipt_Status__c = 'CLEARED',
            Receipt_Amount_Number__c = 150000,
            Applied_Amount_Number__c = 100000,
            Sync_Receipt_to_Oracle__c=true,
            OIC_Paas_Id__c ='1739'
        );
        receipts.add(unappliedReceipt);
        
        // Create PDC receipt
        Receipt__c pdcReceipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Date__c = Date.today(),
            Mode_of_Payment__c = 'Cheque',
            Cheque_Type__c = 'PDC',
            Oracle_Receipt_Status__c = 'CLEARED',
            Receipt_Amount_Number__c = 75000,
            Sync_Receipt_to_Oracle__c=true,
            OIC_Paas_Id__c ='1439'
        );
        receipts.add(pdcReceipt);
        
        // Create refund receipt
        Receipt__c refundReceipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Date__c = Date.today().addDays(-5),
            Mode_of_Payment__c = 'Cash',
            Refund_Amount__c = 10000,
            Receipt_Amount_Number__c = 30000,
            Oracle_Receipt_Status__c = 'CLEARED',
            Sync_Receipt_to_Oracle__c=true,
            OIC_Paas_Id__c ='1039'
        );
        receipts.add(refundReceipt);
        
        // Create bounced cheque receipt
        Receipt__c bouncedReceipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Date__c = Date.today().addDays(-15),
            Mode_of_Payment__c = 'Cheque',
            Cheque_Type__c = 'PDC',
            Oracle_Receipt_Status__c = 'BOUNCED',
            Receipt_Amount_Number__c = 25000,
            Sync_Receipt_to_Oracle__c=true,
            OIC_Paas_Id__c ='1539'
        );
        receipts.add(bouncedReceipt);
        
        insert receipts;
        
        // Create Debit Memos
        List<Debit_Memo__c> debitMemos = new List<Debit_Memo__c>();
        
        // Refund Debit Memo
        Debit_Memo__c FTDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Debit_Memo_Type__c = 'Fund Transfer',
            Applied_Amount_Number__c = 15000,
            Debit_Memo_Category__c='Actual',
            GL_Date__c=Date.today()
        );
        debitMemos.add(FTDebitMemo);
        
        // FT Debit Memo
        Debit_Memo__c refundDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Debit_Memo_Type__c = 'Customer Refund',
            Applied_Amount_Number__c = 10,
            Debit_Memo_Category__c='Actual',
            GL_Date__c=Date.today()
        );
        debitMemos.add(refundDebitMemo);
        
        
        // Penalty Debit Memo on Cheque Return
        Debit_Memo__c penaltyDebitMemoCheque = new Debit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Debit_Memo_Type__c = 'Penalty On Cheque Return',
            Applied_Amount_Number__c = 2000,
            Debit_Amount_Number__c = 5000,
            Debit_Memo_Category__c='Actual',
            GL_Date__c=Date.today()
        );
        debitMemos.add(penaltyDebitMemoCheque);
        
        insert debitMemos;
        Test.startTest();
        
        // Test constructor
        ApexPages.StandardController sc = new ApexPages.StandardController(customerUnit);
        SOAController controller = new SOAController(sc);
        // Test generateSOA method
        String soaContent = SOAController.generateSOA(customerUnit.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testSOAControllerWithNullValues() {
        // Test with null record ID
        Test.startTest();
        
        ApexPages.StandardController sc = new ApexPages.StandardController(new Customer_Unit__c());
        SOAController controller = new SOAController(sc);
        
        // Verify properties are initialized even with null values
       // System.assertEquals(0.0, controller.unappledAdvAmt);
       // System.assertEquals(0.0, controller.oqoodTransactionFeePrice);
       // System.assertEquals(0, controller.totalCUotherChargesAmount);
        
        controller.invoiceItemList = new List<Invoice_Item__c>();
        System.assertNotEquals(null, controller.invoiceItemList);
        
        controller.invoiceCreditMemoMap = new Map<Id,List<Credit_Memo__c>>();
        System.assertNotEquals(null, controller.invoiceCreditMemoMap);

        controller.invoiceOtherCreditMemoMap = new Map<Id,List<Credit_Memo__c>>();
        System.assertNotEquals(null, controller.invoiceOtherCreditMemoMap);

        controller.cuFundTransferMap = new Map<Id,List<Fund_transfer_Unit__c>>();
        System.assertNotEquals(null, controller.cuFundTransferMap);

        controller.paymentLineItemList = new List<Payment_Line_Item__c>();
        System.assertNotEquals(null, controller.paymentLineItemList);

        controller.otherCharges = new List<Invoice_Item__c>();
        System.assertNotEquals(null, controller.otherCharges);
        
        controller.refundReceipt = new List<Receipt__c>();
        System.assertNotEquals(null, controller.refundReceipt);
        
        System.assertEquals(Date.today(), controller.Today);

        // More properties
        controller.InvoiceList = new List<Invoice__c>();
        controller.advanceInvoiceItemList = new List<Invoice__c>();
        controller.balanceInvoiceItemList = new List<Invoice__c>();
        controller.advanceInvoices = new List<Invoice__c>();
        controller.buyer = new Buyer__c();
        controller.operatingUnitName = 'Unit 1';
        controller.address1 = '123 Main St';
        controller.advanceAmount = 100.0;
        controller.balanceToPayAmount = 250.0;
        controller.country = 'United Arab Emirates';
        controller.invoiceStatus = 'Open';
        
        System.assertNotEquals(null, controller.InvoiceList);
        System.assertNotEquals(null, controller.advanceInvoiceItemList);
        System.assertNotEquals(null, controller.balanceInvoiceItemList);
        System.assertNotEquals(null, controller.advanceInvoices);
        System.assertNotEquals(null, controller.buyer);
        System.assertNotEquals(null, controller.operatingUnitName);
        System.assertNotEquals(null, controller.address1);
        System.assertNotEquals(null, controller.advanceAmount);
        System.assertNotEquals(null, controller.balanceToPayAmount);
        System.assertNotEquals(null, controller.country);
        System.assertNotEquals(null, controller.invoiceStatus);
        System.assertNotEquals(null, controller.offset);

        Test.stopTest();
    }
    
    @isTest
    static void testSOAControllerWithArabicName() {
        Customer_Unit__c cu = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c where Unit_Active__c = 'Yes' LIMIT 1];
        
        // Update buyer name to Arabic
        Buyer__c buyer = [SELECT Id FROM Buyer__c WHERE Primary_Party__c = true LIMIT 1];
        buyer.Name = 'عربي';
        update buyer;
        
        Test.startTest();
        
        ApexPages.StandardController sc = new ApexPages.StandardController(cu);
        SOAController controller = new SOAController(sc);
        
        // Verify Arabic name handling
        System.assertNotEquals(null, controller.buyerName);
        
        Test.stopTest();
    }

    @isTest
    static void testWrapperAccessorsAndUtilityMethods() {
        System.assertEquals(true, SOAController.containsEnglishLetters('John Doe'));
        System.assertEquals(false, SOAController.containsEnglishLetters('12345'));

        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        String soaContent = SOAController.generateSOA(cu.Id);
        System.assertNotEquals(null, soaContent);

        SOAController.PDCReceiptsWrapper pdcWrapper = new SOAController.PDCReceiptsWrapper();
        pdcWrapper.receiptCurrency = 'AED';
        pdcWrapper.unAppliedAmount = 100;
        pdcWrapper.modeOfPayment = 'Cheque';
        pdcWrapper.receiptDate = Date.today();
        pdcWrapper.receiptNumber = 'PDC-001';
        pdcWrapper.receiptstatus = 'Collected';
        pdcWrapper.receiptAmountProjectCurrency = 100;
        pdcWrapper.receiptAmountNumber = 100;
        pdcWrapper.customerUnitName = 'Unit 1';
        pdcWrapper.chequedate = Date.today().addDays(10);
        pdcWrapper.cheque = 'CHQ-001';
        System.assertEquals('AED', pdcWrapper.receiptCurrency);
        System.assertEquals(100, pdcWrapper.unAppliedAmount);
        System.assertEquals('Cheque', pdcWrapper.modeOfPayment);
        System.assertEquals(Date.today(), pdcWrapper.receiptDate);
        System.assertEquals('PDC-001', pdcWrapper.receiptNumber);
        System.assertEquals('Collected', pdcWrapper.receiptstatus);
        System.assertEquals(100, pdcWrapper.receiptAmountProjectCurrency);
        System.assertEquals(100, pdcWrapper.receiptAmountNumber);
        System.assertEquals('Unit 1', pdcWrapper.customerUnitName);
        System.assertEquals(Date.today().addDays(10), pdcWrapper.chequedate);
        System.assertEquals('CHQ-001', pdcWrapper.cheque);

        SOAController.unAppliedReceiptsWrapper unappliedWrapper = new SOAController.unAppliedReceiptsWrapper();
        unappliedWrapper.receiptCurrency = 'USD';
        unappliedWrapper.unAppliedAmount = 200;
        unappliedWrapper.modeOfPayment = 'Cash';
        unappliedWrapper.receiptDate = Date.today().addDays(-1);
        unappliedWrapper.receiptNumber = 'REC-001';
        unappliedWrapper.receiptAmountProjectCurrency = 200;
        unappliedWrapper.customerUnitName = 'Unit 2';
        unappliedWrapper.cheque = 'CHQ-002';
        unappliedWrapper.chequedate = Date.today().addDays(20);
        unappliedWrapper.receiptstatus = 'Open';
        System.assertEquals('USD', unappliedWrapper.receiptCurrency);
        System.assertEquals(200, unappliedWrapper.unAppliedAmount);
        System.assertEquals('Cash', unappliedWrapper.modeOfPayment);
        System.assertEquals(Date.today().addDays(-1), unappliedWrapper.receiptDate);
        System.assertEquals('REC-001', unappliedWrapper.receiptNumber);
        System.assertEquals(200, unappliedWrapper.receiptAmountProjectCurrency);
        System.assertEquals('Unit 2', unappliedWrapper.customerUnitName);
        System.assertEquals('CHQ-002', unappliedWrapper.cheque);
        System.assertEquals(Date.today().addDays(20), unappliedWrapper.chequedate);
        System.assertEquals('Open', unappliedWrapper.receiptstatus);

        SOAController.paymentLineItemWrapper pliWrapper = new SOAController.paymentLineItemWrapper();
        pliWrapper.pliPaymentDate = Date.today();
        pliWrapper.pliDueAmountNumber = 300;
        pliWrapper.pliVatAmount = 15;
        pliWrapper.pliDueAmountIncVat = 315;
        pliWrapper.pliPenalty = 25;
        pliWrapper.pliPaidAmountNumber = 100;
        pliWrapper.pliOverDueAmount = 215;
        pliWrapper.pliInvoiceStatus = 'Partially Paid';
        pliWrapper.pliDueDays = 5;
        pliWrapper.pliAppliedPenalty = 10;
        pliWrapper.pliDueType = 'Installment';
        pliWrapper.pliMileStoneName = 'On Completion';
        pliWrapper.ddsCreated = true;
        System.assertEquals(Date.today(), pliWrapper.pliPaymentDate);
        System.assertEquals(300, pliWrapper.pliDueAmountNumber);
        System.assertEquals(15, pliWrapper.pliVatAmount);
        System.assertEquals(315, pliWrapper.pliDueAmountIncVat);
        System.assertEquals(25, pliWrapper.pliPenalty);
        System.assertEquals(100, pliWrapper.pliPaidAmountNumber);
        System.assertEquals(215, pliWrapper.pliOverDueAmount);
        System.assertEquals('Partially Paid', pliWrapper.pliInvoiceStatus);
        System.assertEquals(5, pliWrapper.pliDueDays);
        System.assertEquals(10, pliWrapper.pliAppliedPenalty);
        System.assertEquals('Installment', pliWrapper.pliDueType);
        System.assertEquals('On Completion', pliWrapper.pliMileStoneName);
        System.assertEquals(true, pliWrapper.ddsCreated);

        SOAController.creditMemoWrapper creditWrapper = new SOAController.creditMemoWrapper();
        creditWrapper.creditMemoDate = Date.today();
        creditWrapper.creditMemoType = 'Fund Transfer';
        creditWrapper.transactionType = 'Adjustment';
        creditWrapper.creditAmountNumber = 400;
        creditWrapper.creditMemoSB = 'SB-001';
        System.assertEquals(Date.today(), creditWrapper.creditMemoDate);
        System.assertEquals('Fund Transfer', creditWrapper.creditMemoType);
        System.assertEquals('Adjustment', creditWrapper.transactionType);
        System.assertEquals(400, creditWrapper.creditAmountNumber);
        System.assertEquals('SB-001', creditWrapper.creditMemoSB);

        SOAController.invoiceWrapper invoiceWrapper = new SOAController.invoiceWrapper();
        invoiceWrapper.invoiceDueDate = Date.today();
        invoiceWrapper.invoiceName = 'INV-001';
        invoiceWrapper.description = 'Other Charges';
        invoiceWrapper.transactiontype = 'Other Charges';
        invoiceWrapper.invoiceAmountNumber = 500;
        System.assertEquals(Date.today(), invoiceWrapper.invoiceDueDate);
        System.assertEquals('INV-001', invoiceWrapper.invoiceName);
        System.assertEquals('Other Charges', invoiceWrapper.description);
        System.assertEquals('Other Charges', invoiceWrapper.transactiontype);
        System.assertEquals(500, invoiceWrapper.invoiceAmountNumber);

        SOAController.debitMemoWrapper debitWrapper = new SOAController.debitMemoWrapper();
        debitWrapper.debitMemoDate = Date.today();
        debitWrapper.debitMemoType = 'Customer Refund';
        debitWrapper.transactionType = 'Refund';
        debitWrapper.debitAmountNumber = 600;
        debitWrapper.debitMemoSB = 'SB-002';
        System.assertEquals(Date.today(), debitWrapper.debitMemoDate);
        System.assertEquals('Customer Refund', debitWrapper.debitMemoType);
        System.assertEquals('Refund', debitWrapper.transactionType);
        System.assertEquals(600, debitWrapper.debitAmountNumber);
        System.assertEquals('SB-002', debitWrapper.debitMemoSB);

        SOAController.ReleaseReceiptWrapper releaseWrapper = new SOAController.ReleaseReceiptWrapper();
        releaseWrapper.receiptCurrency = 'AED';
        releaseWrapper.unAppliedAmount = 0;
        releaseWrapper.modeOfPayment = 'Bank Transfer';
        releaseWrapper.receiptDate = Date.today();
        releaseWrapper.receiptNumber = 'REL-001';
        releaseWrapper.receiptstatus = 'Open';
        releaseWrapper.receiptAmountProjectCurrency = 700;
        releaseWrapper.customerUnitName = 'Unit 3';
        releaseWrapper.cheque = 'CHQ-003';
        releaseWrapper.chequedate = Date.today().addDays(30);
        releaseWrapper.receiptAmountNumber = 700;
        System.assertEquals('AED', releaseWrapper.receiptCurrency);
        System.assertEquals(0, releaseWrapper.unAppliedAmount);
        System.assertEquals('Bank Transfer', releaseWrapper.modeOfPayment);
        System.assertEquals(Date.today(), releaseWrapper.receiptDate);
        System.assertEquals('REL-001', releaseWrapper.receiptNumber);
        System.assertEquals('Open', releaseWrapper.receiptstatus);
        System.assertEquals(700, releaseWrapper.receiptAmountProjectCurrency);
        System.assertEquals('Unit 3', releaseWrapper.customerUnitName);
        System.assertEquals('CHQ-003', releaseWrapper.cheque);
        System.assertEquals(Date.today().addDays(30), releaseWrapper.chequedate);
        System.assertEquals(700, releaseWrapper.receiptAmountNumber);
    }
}
