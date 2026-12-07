@isTest
public with sharing class SyncReceiptToOracleBatchTest {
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

        // Create Account
        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
           Project__c = testProject.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking;
        
        Transaction_Type__c testTransType = new Transaction_Type__c(
            Project__c = testProject.Id,
            Usage_Type__c = 'Residential',
            VAT_Rate__c = 5,
            Memo_Line_Name__c = 'Registration Fees',
            Billing_Line__c = 'Installment'
        );
        insert testTransType;

        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = testProject.Id,
            Status__c = 'Sold',
            Account__c = acc.Id
        );
        insert customerUnit;

        
        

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

        // Create Proforma Invoice
        Invoice__c actualInvoice = new Invoice__c(
            Customer_unit__c = customerUnit.Id,
            Payment_Term__c = paymentLineItem.Id,
            Invoice_Category__c = 'Actual',
			Currency__c = 'AED',
            Auto_created_by_Batch__c = true,
            Invoice_Description__c = 'DP',
            Validated__c = true,
            Transaction_Type__c = testTransType.Id
         );
        insert actualInvoice;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = actualInvoice.Id,
			Due_Amount_Number__c = 1000,
            VAT__c = 5
        );
        insert invoiceItem;

        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
          	Receipt_Amount_Number__c = 2000,
            Receipt_Date__c = System.today(),
            Applied_Amount_Number__c = 0,
			Exchange_Rate__c = 1,
			Is_Converted_To_Identified__c = true,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt;
	}

    @isTest
    static void testCreateTransactionRecordFromLWC() {
		
        Test.startTest();
        String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new SyncReceiptToOracleBatch());
        Database.executeBatch(new SyncReceiptToOracleBatch(), 1);
        Test.stopTest();
    }
}