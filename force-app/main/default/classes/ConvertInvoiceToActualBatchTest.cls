@isTest
public class ConvertInvoiceToActualBatchTest {
 @TestSetup
    static void setupTestData() {
        // Create Payment Call Filter Custom Metadata
        Payment_Call_Filter__mdt mockPaymentMdt = [SELECT Id, Label, Project_Codes__c, DueDate__c, oracleSynch__c FROM Payment_Call_Filter__mdt WHERE Label = 'Actual Invoice Generation' LIMIT 1];
         
        Date nextDate = mockPaymentMdt.DueDate__c;      
        Date dueDate = System.today();
        if(label.InvoiceCreationFixedDate != 'null'){
            List<String> dueDateList = label.InvoiceCreationFixedDate.split('-');
            dueDate = Date.newInstance(Integer.ValueOF(dueDateList[0]),Integer.ValueOF(dueDateList[1]),Integer.ValueOF(dueDateList[2]));
        }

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
            Project_Currency__c = 'AED'
        );

        String projCode = mockPaymentMdt.Project_Codes__c;
        if (String.isNotBlank(projCode)) {
            List<String> projectCodeList = projCode.split(',');
            testProject.Project_Code__c = projectCodeList[0];
        }else {
            testProject.Project_Code__c = 'TEST001';
        }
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
        
        // Create Task for Token Payment Verification
        Task verificationTask = new Task(
            Subject = 'Token Payment Verification by finance team',
            Status = 'Completed',
            Sales_Booking__c = salesBooking.Id,
            WhatId = salesBooking.Id
        );
        insert verificationTask;
        
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Milestone__c = milestone.Id,
            Payment_Date__c = System.today(),
            VAT__c = 5,
            Installment__c = 'I0001',
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false
        );
        if (nextDate != null) {
            paymentLineItem.Payment_Date__c = nextDate;
        }else {
            paymentLineItem.Payment_Date__c = dueDate;
        }
        insert paymentLineItem;
     
    }
    
    @isTest
    static void testBatchExecutionWithoutInvoice() {
        // Create Payment Line Item without Invoice
     //   Payment_Line_Item__c paymentLineItem = createPaymentLineItem(true);
        Selected_Payment_Plan__c paymentPlan  = [Select id from  Selected_Payment_Plan__c ];
        Payment_Line_Item__c paymentLineItem = [Select id from Payment_Line_Item__c];
        
        Test.startTest();
        ConvertInvoiceToActualBatch batchJob = new ConvertInvoiceToActualBatch();
        Database.executeBatch(batchJob); 
        Test.stopTest();
        
        // Verify results
        List<Invoice__c> createdInvoices = [SELECT Id, Invoice_Category__c FROM Invoice__c WHERE Payment_Term__c = :paymentLineItem.Id];
        //System.assertNotEquals(0, createdInvoices.size(), 'Invoice should be created');
    }
    
    @isTest
    static void testBatchExecutionWithProformaInvoice() {
        // Create Payment Line Item with Proforma Invoice
      //  Payment_Line_Item__c paymentLineItem = createPaymentLineItem(true);
       Payment_Line_Item__c paymentLineItem = [Select id from Payment_Line_Item__c];
        Customer_unit__c cu =[Select id from Customer_unit__c];
        // Create Proforma Invoice
        Invoice__c proformaInvoice = new Invoice__c(
            Customer_unit__c = cu.Id,
            Payment_Term__c = paymentLineItem.Id,
            //Invoice_Category__c = 'Actual',
            Invoice_Category__c = 'Proforma',
            Auto_created_by_Batch__c = true
         );
        insert proformaInvoice;
        paymentLineItem.isProformaInvoiceGenerated__c = true;
        update paymentLineItem;
        
        Test.startTest();
        //Database.executeBatch(new createPorformaInvoiceForPaymentTermBatch());
        
        ConvertInvoiceToActualBatch batchJob = new ConvertInvoiceToActualBatch();
        Database.executeBatch(batchJob);
        
        
        Test.stopTest();
        
        // Verify results
        List<Invoice__c> updatedInvoices = [SELECT Id, Invoice_Category__c FROM Invoice__c WHERE Id = :proformaInvoice.Id];
        System.assertEquals('Actual', updatedInvoices[0].Invoice_Category__c, 'Invoice should be converted to Actual');
    }
    
    @isTest
    static void testScheduledExecution() {
        Test.startTest();
        String jobId = System.schedule('Test Convert Invoice Batch', 
                                     '0 0 23 * * ?', 
                                     new ConvertInvoiceToActualBatch());
        Test.stopTest();
        
        // Verify scheduled job
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression, TimesTriggered 
                                         FROM CronTrigger 
                                         WHERE Id = :jobId];
        System.assertEquals(1, cronTriggers.size(), 'Scheduled job should be created');
    }
    
   /* @isTest
    static void testBatchWithFixedDate() {
        // Set fixed date in custom label
        Test.setFixedSearchResults(new List<String>{'2024-01-07'});
        
        // Create Payment Line Item
       // Payment_Line_Item__c paymentLineItem = createPaymentLineItem(true);
         Payment_Line_Item__c paymentLineItem = [Select id from Payment_Line_Item__c];
        Test.startTest();
        ConvertInvoiceToActualBatch batchJob = new ConvertInvoiceToActualBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify results
        List<Invoice__c> createdInvoices = [SELECT Id FROM Invoice__c WHERE Payment_Term__c = :paymentLineItem.Id];
        System.assertNotEquals(0, createdInvoices.size(), 'Invoice should be created with fixed date');
    }*/
    
    // Helper method to create Payment Line Item
    private static Payment_Line_Item__c createPaymentLineItem(Boolean isProformaGenerated) {
        Selected_Payment_Plan__c paymentPlan = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        Payment_Milestones__c milestone = [SELECT Id FROM Payment_Milestones__c LIMIT 1];
        
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Milestone__c = milestone.Id,
            Payment_Date__c = System.today(),
           VAT__c = 5,
            Installment__c = 'DP',
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = isProformaGenerated
        );
        insert paymentLineItem;
        return paymentLineItem;
    }
    
   
}