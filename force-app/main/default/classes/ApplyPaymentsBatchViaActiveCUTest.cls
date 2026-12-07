@isTest
public class ApplyPaymentsBatchViaActiveCUTest {
	@TestSetup
    static void setupTestData() {
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;

        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'AED',
			Project_Code__c = 'TEST001'
        );
        insert testProject;
        
        // Create test data
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
           Project__c = testProject.Id,
            Account__c = acc.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking; 
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Status__c = 'Sold'
        );
        insert customerUnit;
        
		Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
          	Receipt_Amount_Number__c = 2000,
            Receipt_Date__c = System.today(),
            Applied_Amount_Number__c = 0,
			OIC_Paas_Id__c = '123',
			Exchange_Rate__c = 1,
			Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt;
        
        Receipt__c receipt1 = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
          	Receipt_Amount_Number__c = 24000,
            Receipt_Date__c = System.today().addDays(-10),
            Applied_Amount_Number__c = 0,
			OIC_Paas_Id__c = '123',
			Exchange_Rate__c = 1,
			Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt1;
        
        Receipt__c receipt2 = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
          	Receipt_Amount_Number__c = 24000,
            Receipt_Date__c = System.today().addDays(10),
            Applied_Amount_Number__c = 0,
			OIC_Paas_Id__c = '123',
			Exchange_Rate__c = 1,
			Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt2;

        // Create Payment Plan
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Sales_Booking__c = salesBooking.Id,
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true
        );
        insert paymentPlan;
        
        // Create Milestone
        Payment_Milestones__c milestone = new Payment_Milestones__c(
           Type__c = 'Date Based',
            Event_Type__c = 'Days',
            Days__c = 30,
            Months__c = 1
        );
        insert milestone;
        
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Milestone__c = milestone.Id,
            //Payment_Date__c = System.today(),
            VAT__c = 5,
            Percent__c=5,
            Installment__c = 'I0001',
            Invoice_Generated__c = false,
			Payment_Date__c = System.today(),
            isProformaInvoiceGenerated__c = false
        );
        insert paymentLineItem;

		Payment_Line_Item__c paymentLineItem2 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Milestone__c = milestone.Id,
            //Payment_Date__c = System.today(),
            VAT__c = 5,
            Percent__c=5,
            Installment__c = 'DP',
            Invoice_Generated__c = false,
			Payment_Date__c = System.today(),
            isProformaInvoiceGenerated__c = false
        );
        insert paymentLineItem2;
        
        Transaction_Type__c transactionType = new Transaction_Type__c(
            Project__c = testProject.Id,
            Usage_Type__c = 'Residential',
            Memo_Line_Name__c = 'TEST',
            VAT_Rate__c = 0,
            Oracle_Transaction_Type_Name__c = 'Admin fee Invoice'
        );
        
        Transaction_Type__c transactionType2 = new Transaction_Type__c(
            Project__c = testProject.Id,
            Usage_Type__c = 'Residential',
            Memo_Line_Name__c = 'TEST',
            VAT_Rate__c = 0,
            Oracle_Transaction_Type_Name__c = 'Oqood Invoice'
        );
        Transaction_Type__c transactionType3 = new Transaction_Type__c(
            Project__c = testProject.Id,
            Usage_Type__c = 'Residential',
            Memo_Line_Name__c = 'TEST',
            VAT_Rate__c = 0,
            Oracle_Transaction_Type_Name__c = 'Other'
        );
        insert new List<Transaction_Type__c>{transactionType,transactionType2, transactionType3};
	}

	@isTest
    static void testBatchExecutionVATInvoices() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);

		Payment_Line_Item__c paymentLineItem = [SELECT Id FROM Payment_Line_Item__c WHERE Installment__c != 'DP' LIMIT 1];
        // Create Proforma Invoice
        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Payment_Term__c = paymentLineItem.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '4123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'DP',
            Validated__c = true
         );
        insert actualInvoice;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 1000,
            VAT__c = 5
        );
        insert invoiceItem;
       
        Test.startTest();
        String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleReceiptIntoInvoices());
        ApplyPaymentsBatchViaActiveCustomerUnits batchJob = new ApplyPaymentsBatchViaActiveCustomerUnits(null);
        Database.executeBatch(batchJob);
        Test.stopTest();
        
    }

	@isTest
    static void testBatchExecutionDPInvoices() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);
		Payment_Line_Item__c paymentLineItem = [SELECT Id FROM Payment_Line_Item__c WHERE Installment__c = 'DP' LIMIT 1];
        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Payment_Term__c = paymentLineItem.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '4123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'Admin',
            Validated__c = true
         );
        insert actualInvoice;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 500
        );
        insert invoiceItem;
       
        Test.startTest();
        //String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleReceiptIntoInvoices());
        ApplyPaymentsBatchViaActiveCustomerUnits batchJob = new ApplyPaymentsBatchViaActiveCustomerUnits(null);
        Database.executeBatch(batchJob);
        
        Test.stopTest();
    }

	@isTest
    static void testBatchExecutionWothoutVAT() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);
		Payment_Line_Item__c paymentLineItem = [SELECT Id FROM Payment_Line_Item__c WHERE Installment__c != 'DP' LIMIT 1];
        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Payment_Term__c = paymentLineItem.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '4123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'other',
            is_migrated__c = true,
            Validated__c = true
         );
        insert actualInvoice;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 500
        );
        insert invoiceItem;
        
        system.debug('bal to pay -->'+[select id,BalanceToPay__c,Invoice_Category__c,Invoice_Status__c from Invoice__c]);
       
        Test.startTest();
        //tring jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleReceiptIntoInvoices());
        ApplyPaymentsBatchViaActiveCustomerUnits batchJob = new ApplyPaymentsBatchViaActiveCustomerUnits(null);
        Database.executeBatch(batchJob);
        Test.stopTest();
    }

    @isTest
    static void testBatchExecutionAdditionalChargeInvoices() {
        Customer_Unit__c custUnit = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);
        Transaction_Type__c tt = [
            SELECT Id
            FROM Transaction_Type__c
            WHERE Oracle_Transaction_Type_Name__c = 'Admin fee Invoice'
            LIMIT 1
        ];
        Invoice__c adminInvoice = createAdditionalChargeInvoice(
            custUnit,
            'Administration Fees',
            'Admin Fee',
            tt.Id,
            600
        );

        Test.startTest();
        ApplyPaymentsBatchViaActiveCustomerUnits batchJob = new ApplyPaymentsBatchViaActiveCustomerUnits(unitIds);
        Database.executeBatch(batchJob, 1);
        Test.stopTest();

        List<Transaction__c> transactions = [
            SELECT Id
            FROM Transaction__c
            WHERE Invoice_Item__r.Invoice__c = :adminInvoice.Id
        ];
        System.assert(!transactions.isEmpty(), 'Expected receipt application transaction for admin additional charge invoice.');
    }
    
    @isTest
    static void testBatchExecutionAdditionalChargeInvoices2() {
        Customer_Unit__c custUnit = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);
        Transaction_Type__c tt = [
            SELECT Id
            FROM Transaction_Type__c
            WHERE Oracle_Transaction_Type_Name__c = 'Oqood Invoice'
            LIMIT 1
        ];
        Invoice__c oqoodInvoice = createAdditionalChargeInvoice(
            custUnit,
            'Registration Fees',
            'Oqood Fee',
            tt.Id,
            700
        );

        Test.startTest();
        ApplyPaymentsBatchViaActiveCustomerUnits batchJob = new ApplyPaymentsBatchViaActiveCustomerUnits(unitIds);
        Database.executeBatch(batchJob, 1);
        Test.stopTest();

        List<Transaction__c> transactions = [
            SELECT Id
            FROM Transaction__c
            WHERE Invoice_Item__r.Invoice__c = :oqoodInvoice.Id
        ];
        System.assert(!transactions.isEmpty(), 'Expected receipt application transaction for oqood additional charge invoice.');
    }

    private static Invoice__c createAdditionalChargeInvoice(
        Customer_Unit__c custUnit,
        String chargeName,
        String invoiceDescription,
        Id transactionTypeId,
        Decimal dueAmount
    ) {
        Other_Charges__c otherCharge = new Other_Charges__c(
            Charges_Name__c = chargeName,
            Charges_for_CRM__c = true,
            CRM_Process__c = 'Assignment',
            Project__c = custUnit.Project__c
        );
        insert otherCharge;

        Customer_Unit_Other_Charges__c custUnitOtherCharge = new Customer_Unit_Other_Charges__c(
            Amount__c = dueAmount,
            Other_Charge__c = otherCharge.Id,
            Customer_Unit__c = custUnit.Id
        );
        insert custUnitOtherCharge;

        Additional_Charge_Line_Item__c addChargeLineItem = new Additional_Charge_Line_Item__c(
            Amount__c = dueAmount,
            Additional_Charges__c = custUnitOtherCharge.Id
        );
        insert addChargeLineItem;

        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Additional_Charge_Line_Item__c = addChargeLineItem.Id,
            Additional_Charges__c = custUnitOtherCharge.Id,
            Invoice_Category__c = 'Actual',
            OIC_Paas_Id__c = String.valueOf(Crypto.getRandomInteger()),
            Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = invoiceDescription,
            Transaction_Type__c = transactionTypeId,
            Validated__c = true
        );
        insert actualInvoice;

        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
            Due_Amount_Number__c = dueAmount,
            Paid_Amount__c = 0
        );
        insert invoiceItem;

        return actualInvoice;
    }
    
    @isTest
    static void testCreateTransactionRecordFromLWC() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
		
        Test.startTest();
        ReceiptAutoApplyButtonController.autoApplyReceiptsOverCustomerUnit(custUnit.Id);
        Test.stopTest();
    }

    @isTest
    static void testObjectTypeHelpers() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Receipt__c receipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Transaction_Type__c tt = [
            SELECT Id
            FROM Transaction_Type__c
            WHERE Oracle_Transaction_Type_Name__c = 'Other'
            LIMIT 1
        ];

        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Credit_Memo_Type__c = 'Adjustment',
            Credit_Memo_Date__c = Date.today(),
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;

        Debit_Memo__c debitMemo = new Debit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            GL_Date__c = System.today(),
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c = 0,
            Debit_Memo_Category__c = 'Actual',
            Debit_Memo_Type__c = 'Handover Fee'
        );
        insert debitMemo;

        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = custUnit.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Description__c = 'Other',
            Transaction_Type__c = tt.Id,
            Validated__c = true
        );
        insert invoice;

        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Due_Amount_Number__c = 100,
            Paid_Amount__c = 0
        );
        insert invoiceItem;

        ApplyPaymentsBatchViaActiveCustomerUnits batchJob = new ApplyPaymentsBatchViaActiveCustomerUnits(null);

        System.assertEquals('Receipt__c', batchJob.getObjectTypeById(receipt.Id));
        System.assertEquals('Credit_Memo__c', batchJob.getObjectTypeById(creditMemo.Id));
        System.assertEquals('Debit_Memo__c', batchJob.getObjectTypeById(debitMemo.Id));
        System.assertEquals('invoice__c', batchJob.getObjectTypeById(invoice.Id));
        System.assertEquals('Invoice_Item__c', batchJob.getObjectTypeById(invoiceItem.Id));
        System.assertEquals('Object Name not found', batchJob.getObjectTypeById(custUnit.Id));
        System.assertEquals(true, batchJob.getObjectTypeByIdCredit(creditMemo.Id));
        System.assertEquals(false, batchJob.getObjectTypeByIdCredit(receipt.Id));
    }

    @isTest
    static void testWithCreditMemosAndOqoodInvoice() {
        // Get existing Customer Unit
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
    	Id recType = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
        Transaction_Type__c tt = [SELECT Id, Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Oracle_Transaction_Type_Name__c= 'Oqood Invoice' LIMIT 1];
        // Create a Credit Memo with unapplied amount
        Credit_Memo__c cm = new Credit_Memo__c(
            Customer_Unit__c = cu.Id,
            RecordTypeId = recType,
            Credit_Memo_Type__c = 'Adjustment',
            Credit_Memo_Date__c = Date.today().addDays(-5)
        );
        insert cm;
    
        // Create an invoice to apply to
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual', // For matching
            Invoice_Description__c = 'Oqood',
            Validated__c = true,
            GL_Date__c = System.today(),
            Transaction_Type__c = tt.Id,
            OIC_Paas_Id__c = '888'
        );
        insert inv;
    
        Invoice_Item__c invItem = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Due_Amount_Number__c = 1200,
            Paid_Amount__c = 0
        );
        insert invItem;
        
        /*Invoice__c inv2 = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual', // For matching
            Invoice_Description__c = 'Admin',
            Validated__c = true,
            GL_Date__c = System.today(),
            Transaction_Type__c = tt.Id,
            OIC_Paas_Id__c = '888'
        );
        insert inv2;
    
        Invoice_Item__c invItem2 = new Invoice_Item__c(
            Invoice__c = inv2.Id,
            Due_Amount_Number__c = 1200,
            Paid_Amount__c = 0
        );
        insert invItem2;*/
    
        Test.startTest();
           ApplyPaymentsBatchViaActiveCustomerUnits batch = new ApplyPaymentsBatchViaActiveCustomerUnits(new List<Id>{cu.Id});
           Database.executeBatch(batch);
        Test.stopTest();
    }
    
    @isTest
    static void testWithCreditMemosAndAdminInvoice() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
    	Id recType = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
        Transaction_Type__c tt = [SELECT Id,Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Oracle_Transaction_Type_Name__c= 'Admin fee Invoice' LIMIT 1];
        // Create a Credit Memo with unapplied amount
        Credit_Memo__c cm = new Credit_Memo__c(
            Customer_Unit__c = cu.Id,
            RecordTypeId = recType,
            Credit_Memo_Type__c = 'Adjustment',
            Credit_Memo_Date__c = Date.today().addDays(-5)
        );
        insert cm;
        
        Invoice__c inv2 = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual', // For matching
            Invoice_Description__c = 'Admin',
            Validated__c = true,
            GL_Date__c = System.today(),
            Transaction_Type__c = tt.Id,
            OIC_Paas_Id__c = '888'
        );
        insert inv2;
    
        Invoice_Item__c invItem2 = new Invoice_Item__c(
            Invoice__c = inv2.Id,
            Due_Amount_Number__c = 1200,
            Paid_Amount__c = 0
        );
        insert invItem2;
    
        Test.startTest();
           ApplyPaymentsBatchViaActiveCustomerUnits batch = new ApplyPaymentsBatchViaActiveCustomerUnits(new List<Id>{cu.Id});
           Database.executeBatch(batch);
        Test.stopTest();
    
        // Nothing to assert—just ensures no exception
    }
    @isTest
    static void testWithCreditMemosAndDPInvoice() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
    	Id recType = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
        Transaction_Type__c tt = [SELECT Id,Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Oracle_Transaction_Type_Name__c='Other' LIMIT 1];
        // Create a Credit Memo with unapplied amount
        Credit_Memo__c cm = new Credit_Memo__c(
            Customer_Unit__c = cu.Id,
            RecordTypeId = recType,
            Credit_Memo_Type__c = 'Adjustment',
            Credit_Memo_Date__c = Date.today().addDays(-5)
        );
        insert cm;
        
        Invoice__c inv2 = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual', // For matching
            Invoice_Description__c = 'DP',
            Validated__c = true,
            GL_Date__c = System.today(),
            Transaction_Type__c = tt.Id,
            OIC_Paas_Id__c = '888'
        );
        insert inv2;
    
        Invoice_Item__c invItem2 = new Invoice_Item__c(
            Invoice__c = inv2.Id,
            Due_Amount_Number__c = 1200,
            Paid_Amount__c = 0
        );
        insert invItem2;
    
        Test.startTest();
           ApplyPaymentsBatchViaActiveCustomerUnits batch = new ApplyPaymentsBatchViaActiveCustomerUnits(new List<Id>{cu.Id});
           Database.executeBatch(batch);
        Test.stopTest();
    
        // Nothing to assert—just ensures no exception
    }
    @isTest
    static void testWithCreditMemosAndOtherInvoice() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
    	Id recType = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
        Transaction_Type__c tt = [SELECT Id,Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Oracle_Transaction_Type_Name__c='Other' LIMIT 1];
        // Create a Credit Memo with unapplied amount
        Credit_Memo__c cm = new Credit_Memo__c(
            Customer_Unit__c = cu.Id,
            RecordTypeId = recType,
            Credit_Memo_Type__c = 'Adjustment',
            Credit_Memo_Date__c = Date.today().addDays(-5)
        );
        insert cm;
        
        Invoice__c inv2 = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual', // For matching
            Invoice_Description__c = 'Other',
            Validated__c = true,
            GL_Date__c = System.today(),
            Transaction_Type__c = tt.Id,
            OIC_Paas_Id__c = '888'
        );
        insert inv2;
    
        Invoice_Item__c invItem2 = new Invoice_Item__c(
            Invoice__c = inv2.Id,
            Due_Amount_Number__c = 1200,
            Paid_Amount__c = 0
        );
        insert invItem2;
        
        list<Debit_Memo__c> dmLst = new List<Debit_Memo__c>();
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = cu.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today(),
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c=10,
            Debit_Memo_Category__c = 'Actual',
            Debit_Memo_Type__c='Handover Fee'
        ); 
         dmLst.add(testDebitMemo);
        Debit_Memo__c testDebitMemo1 = new Debit_Memo__c(
            Customer_Unit__c = cu.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today(),
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c=10,
            Debit_Memo_Category__c = 'Actual',
            Debit_Memo_Type__c='Penalty On Late Payment'
        ); 
        dmLst.add(testDebitMemo1);
        Debit_Memo__c testDebitMemo2 = new Debit_Memo__c(
            Customer_Unit__c = cu.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today(),
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c=10,
            Debit_Memo_Category__c = 'Actual',
            Debit_Memo_Type__c='Customer Refund'
        ); 
        dmLst.add(testDebitMemo2);
        Debit_Memo__c testDebitMemo3 = new Debit_Memo__c(
            Customer_Unit__c = cu.Id,
            Synch_Debit_Memo_to_Oracle__c = false,
            GL_Date__c = System.today(),
            Debit_Amount_Number__c = 100,
            Applied_Amount_Number__c=10,
            Debit_Memo_Category__c = 'Actual',
            Debit_Memo_Type__c='Fund Transfer'
        );
        dmLst.add(testDebitMemo3);
        insert dmLst;
    
        Test.startTest();
           ApplyPaymentsBatchViaActiveCustomerUnits batch = new ApplyPaymentsBatchViaActiveCustomerUnits(new List<Id>{cu.Id});
           Database.executeBatch(batch);
        Test.stopTest();
    
        // Nothing to assert—just ensures no exception
    }
}
