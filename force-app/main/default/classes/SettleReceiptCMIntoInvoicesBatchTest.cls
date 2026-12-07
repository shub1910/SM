@isTest
public class SettleReceiptCMIntoInvoicesBatchTest {
	@TestSetup
    static void setupTestData() {
        
        
        User testUser = new User(
            Username = 'testuser947@test.com',
            Email = 'testuser@test.com',
            LastName = 'Test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name like '%SysAdmin Data Migration%' LIMIT 1].Id
        );
        insert testUser;
        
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
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
           Project__c = testProject.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = testProject.Id,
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
            Installment__c = 'DP',
            Invoice_Generated__c = false,
			Payment_Date__c = System.today(),
            isProformaInvoiceGenerated__c = false
        );
        insert paymentLineItem2;
	}

	@isTest
    static void testBatchExecutionVATInvoices() {
        Test.startTest();
        user u = [select id from User where email='testuser@test.com'];
        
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
            Paid_Amount__c = 0,
            VAT__c = 5
        );
        insert invoiceItem;
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Credit_Amount_Number__c = 5,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            Is_Migrated__c = true,
            Credit_Memo_Date__c = System.today().addDays(-11),
            Exchange_Rate__c = 1,
            Credit_Memo_Type__c = 'Fund Transfer',
            GL_Date__c = System.today(),
            Synch_Credit_Memo_to_Oracle__c = false,
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;
       
        
        System.runAs(u) {

            //SettleReceiptIntoInvoicesBatch batchJob = new SettleReceiptIntoInvoicesBatch(unitIds);
            String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleCreditMemoIntoInvoices());
            SettleCreditMemoIntoInvoicesBatch batchJob1 = new SettleCreditMemoIntoInvoicesBatch(unitIds);
            //Database.executeBatch(batchJob);
            Database.executeBatch(batchJob1);
            

        }
        
                    Test.stopTest();
        
    }

    @isTest
    static void testCreateTransactionRecordFromLWC() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
		
        Test.startTest();
        SettleReceiptIntoInvoicesBatch.CreateTransactionRecordFromLWC(custUnit.Id);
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
            Invoice_Description__c = 'Test',
            Validated__c = true
         );
        insert actualInvoice;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 500
        );
        insert invoiceItem;
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Credit_Amount_Number__c = 5,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            Is_Migrated__c = true,
            Credit_Memo_Date__c = System.today().addDays(-11),
            Exchange_Rate__c = 1,
            Credit_Memo_Type__c = 'Fund Transfer',
            GL_Date__c = System.today(),
            Synch_Credit_Memo_to_Oracle__c = false,
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;
        
        user u = [select id from User where email='testuser@test.com'];
        
        System.runAs(u){       
            Test.startTest();
            //SettleReceiptIntoInvoicesBatch batchJob = new SettleReceiptIntoInvoicesBatch(unitIds);
            SettleCreditMemoIntoInvoicesBatch batchJob1 = new SettleCreditMemoIntoInvoicesBatch(unitIds);
            //Database.executeBatch(batchJob);
            Database.executeBatch(batchJob1);
            String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleCreditMemoIntoInvoices());
            Test.stopTest();
        }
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
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Credit_Amount_Number__c = 5,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            Is_Migrated__c = true,
            Credit_Memo_Date__c = System.today().addDays(-11),
            Exchange_Rate__c = 1,
            Credit_Memo_Type__c = 'Fund Transfer',
            GL_Date__c = System.today(),
            Synch_Credit_Memo_to_Oracle__c = false,
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;
        
        system.debug('bal to pay -->'+[select id,BalanceToPay__c,Invoice_Category__c,Invoice_Status__c from Invoice__c]);
       
        user u = [select id from User where email='testuser@test.com'];
        
        System.runAs(u){ 
            Test.startTest();
            //SettleReceiptIntoInvoicesBatch batchJob = new SettleReceiptIntoInvoicesBatch(unitIds);
            SettleCreditMemoIntoInvoicesBatch batchJob1 = new SettleCreditMemoIntoInvoicesBatch(unitIds);
            //Database.executeBatch(batchJob);
            Database.executeBatch(batchJob1);
            String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleCreditMemoIntoInvoices());
            Test.stopTest();
        }
    }

    @isTest
    static void testBatchExecutionAdditionalChargeInvoices() {
        Customer_Unit__c custUnit = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);

        Other_Charges__c otherCharge= new Other_Charges__c(
            Charges_Name__c = 'Registration Fees',
            Charges_for_CRM__c = true,
            CRM_Process__c ='Assignment',
            Project__c = custUnit.Project__c
            );
        insert otherCharge;

        Other_Charges__c otherCharge2= new Other_Charges__c(
            Charges_Name__c = 'Administration Fees',
            Charges_for_CRM__c = true,
            CRM_Process__c ='Assignment',
            Project__c = custUnit.Project__c
            );
        insert otherCharge2;

        Customer_Unit_Other_Charges__c custUnitOtherCharge= new Customer_Unit_Other_Charges__c(
            Amount__c = 200,
            Other_Charge__c = otherCharge.Id,
            Customer_Unit__c = custUnit.Id
            );
        insert custUnitOtherCharge;

        Customer_Unit_Other_Charges__c custUnitOtherCharge2= new Customer_Unit_Other_Charges__c(
            Amount__c = 200,
            Other_Charge__c = otherCharge2.Id,
            Customer_Unit__c = custUnit.Id
            );
        insert custUnitOtherCharge2;

        Additional_Charge_Line_Item__c addChargeLineItem= new Additional_Charge_Line_Item__c(
            Amount__c = 200,
            Additional_Charges__c = custUnitOtherCharge.Id
            );
        insert addChargeLineItem;

        Additional_Charge_Line_Item__c addChargeLineItem2= new Additional_Charge_Line_Item__c(
            Amount__c = 200,
            Additional_Charges__c = custUnitOtherCharge2.Id
            );
        insert addChargeLineItem2;

        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Additional_Charge_Line_Item__c = addChargeLineItem.Id,
            Additional_Charges__c = custUnitOtherCharge.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '4123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'Installment',
            is_migrated__c = true,
            Validated__c = true
         );
        insert actualInvoice;

        Invoice__c actualInvoice2 = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Additional_Charge_Line_Item__c = addChargeLineItem2.Id,
            Additional_Charges__c = custUnitOtherCharge2.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '3123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'Admin Fee',
            Validated__c = true
         );
        insert actualInvoice2;
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Credit_Amount_Number__c = 15000,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            Is_Migrated__c = true,
            Credit_Memo_Date__c = System.today().addDays(-11),
            Exchange_Rate__c = 1,
            Credit_Memo_Type__c = 'Fund Transfer',
            GL_Date__c = System.today(),
            Synch_Credit_Memo_to_Oracle__c = false,
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 500
        );
        insert invoiceItem;

        Invoice_Item__c invoiceItem2 = new Invoice_Item__c(
            Invoice__c = actualInvoice2.Id,
			Due_Amount_Number__c = 600
        );
        insert invoiceItem2;
       
        user u = [select id from User where email='testuser@test.com'];
        
        System.runAs(u){ 
            Test.startTest();
            String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleCreditMemoIntoInvoices());
            //SettleReceiptIntoInvoicesBatch batchJob = new SettleReceiptIntoInvoicesBatch(unitIds);
            SettleCreditMemoIntoInvoicesBatch batchJob1 = new SettleCreditMemoIntoInvoicesBatch(unitIds);
            //Database.executeBatch(batchJob);
            Database.executeBatch(batchJob1);
            Test.stopTest();
        }
    }
    
    @isTest
    static void testBatchExecutionAdditionalChargeInvoices2() {
        Customer_Unit__c custUnit = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);

        Other_Charges__c otherCharge= new Other_Charges__c(
            Charges_Name__c = 'Registration Fees',
            Charges_for_CRM__c = true,
            CRM_Process__c ='Assignment',
            Project__c = custUnit.Project__c
            );
        insert otherCharge;

        Other_Charges__c otherCharge2= new Other_Charges__c(
            Charges_Name__c = 'Administration Fees',
            Charges_for_CRM__c = true,
            CRM_Process__c ='Assignment',
            Project__c = custUnit.Project__c
            );
        insert otherCharge2;

        Customer_Unit_Other_Charges__c custUnitOtherCharge= new Customer_Unit_Other_Charges__c(
            Amount__c = 200,
            Other_Charge__c = otherCharge.Id,
            Customer_Unit__c = custUnit.Id
            );
        insert custUnitOtherCharge;

        Customer_Unit_Other_Charges__c custUnitOtherCharge2= new Customer_Unit_Other_Charges__c(
            Amount__c = 200,
            Other_Charge__c = otherCharge2.Id,
            Customer_Unit__c = custUnit.Id
            );
        insert custUnitOtherCharge2;

        Additional_Charge_Line_Item__c addChargeLineItem= new Additional_Charge_Line_Item__c(
            Amount__c = 200,
            Additional_Charges__c = custUnitOtherCharge.Id
            );
        insert addChargeLineItem;

        Additional_Charge_Line_Item__c addChargeLineItem2= new Additional_Charge_Line_Item__c(
            Amount__c = 200,
            Additional_Charges__c = custUnitOtherCharge2.Id
            );
        insert addChargeLineItem2;

        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Additional_Charge_Line_Item__c = addChargeLineItem.Id,
            Additional_Charges__c = custUnitOtherCharge.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '4123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'Installment',
            is_migrated__c = true
         );
        insert actualInvoice;

        Invoice__c actualInvoice2 = new Invoice__c(
            Customer_unit__c = custUnit.Id,
            Additional_Charge_Line_Item__c = addChargeLineItem2.Id,
            Additional_Charges__c = custUnitOtherCharge2.Id,
            Invoice_Category__c = 'Actual',
			OIC_Paas_Id__c = '3123',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'Oqood Fee',
            is_migrated__c = true,
            Validated__c = true
         );
        insert actualInvoice2;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 500
        );
        insert invoiceItem;

        Invoice_Item__c invoiceItem2 = new Invoice_Item__c(
            Invoice__c = actualInvoice2.Id,
			Due_Amount_Number__c = 600
        );
        insert invoiceItem2;
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = custUnit.Id,
            Credit_Amount_Number__c = 5,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            Is_Migrated__c = true,
            Credit_Memo_Date__c = System.today().addDays(-11),
            Exchange_Rate__c = 1,
            Credit_Memo_Type__c = 'Fund Transfer',
            GL_Date__c = System.today(),
            Synch_Credit_Memo_to_Oracle__c = false,
            Applied_Amount_Number__c = 0
        );
        insert creditMemo;
        
        user u = [select id from User where email='testuser@test.com'];
        
        System.runAs(u){ 
       
            Test.startTest();
            //SettleReceiptIntoInvoicesBatch batchJob = new SettleReceiptIntoInvoicesBatch(unitIds);
            String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new ScheduleSettleCreditMemoIntoInvoices());
            SettleCreditMemoIntoInvoicesBatch batchJob1 = new SettleCreditMemoIntoInvoicesBatch(unitIds);
            //Database.executeBatch(batchJob);
            Database.executeBatch(batchJob1);
            Test.stopTest();
        }
    }
}