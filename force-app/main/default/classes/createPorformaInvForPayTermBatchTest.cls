@isTest
public class createPorformaInvForPayTermBatchTest {
    
    @TestSetup
    static void setupTestData() {
        // Create Payment Call Filter Custom Metadata
        List<Payment_Call_Filter__mdt> paymentMdtDetails = [SELECT Id, Label, Project_Codes__c, Next_30_days__c, Days_Before__c FROM Payment_Call_Filter__mdt WHERE Label = 'porforma invoice generation' LIMIT 1];
        
        Date nextDate ;
        String projCode ='';
        System.debug(' paymentMdtDetails'+paymentMdtDetails);
        if(!paymentMdtDetails.isEmpty()){
            Integer daysBeforeProforma = (Integer)paymentMdtDetails[0].Days_Before__c;
            System.debug('Inside daysBeforeProforma '+daysBeforeProforma);
            if(daysBeforeProforma != null && daysBeforeProforma > 0){
                nextDate = System.today().addDays(daysBeforeProforma);
            }
            projCode = paymentMdtDetails[0].Project_Codes__c;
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
            Project_Currency__c = 'AED',
            Allow_Auto_Invoice_Generation__c=true
        );
        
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
        /* Task verificationTask = new Task(
Subject = 'Token Payment Verification by finance team',
Status = 'Completed',
Sales_Booking__c = salesBooking.Id,
WhatId = salesBooking.Id
);
insert verificationTask;*/
        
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
            paymentLineItem.Payment_Date__c = System.today();
        }
        insert paymentLineItem;
        
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = customerUnit.Id,
           Invoice_Category__c='Proforma',
            Currency__c = 'OMR',
            Payment_Term__c = paymentLineItem.Id,
            Synched__c = false
        );
        insert invoice;

        Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            
            Due_Amount_Number__c = 100.000,
            Paid_Amount__c = 50.000,
            Item_Type__c = 'Installment',
            VAT__c = 5.000
        );
        
    }
    
    
    @isTest
    static void testBatchExecutionWithoutInvoice() {
        // Create Payment Line Item without Invoice
        //   Payment_Line_Item__c paymentLineItem = createPaymentLineItem(true);
        Selected_Payment_Plan__c paymentPlan  = [Select id from  Selected_Payment_Plan__c ];
        Payment_Line_Item__c paymentLineItem = [Select id from Payment_Line_Item__c];
        
        Test.startTest();
        createPorformaInvoiceForPaymentTermBatch batchJob = new createPorformaInvoiceForPaymentTermBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        // Verify results
        List<Invoice__c> createdInvoices = [SELECT Id, Invoice_Category__c FROM Invoice__c WHERE Payment_Term__c = :paymentLineItem.Id];
        System.Debug('RN createdInvoices '+createdInvoices);
        //System.assertNotEquals(0, createdInvoices.size(), 'Invoice should be created');
    }
    
    @isTest
    static void testScheduledExecution() {
        Test.startTest();
        String jobId = System.schedule('Test Create Proforma Invoice Batch', 
                                       '0 0 23 * * ?', 
                                       new createPorformaInvoiceForPaymentTermBatch());
        Test.stopTest();
        
        // Verify scheduled job
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression, TimesTriggered 
                                          FROM CronTrigger 
                                          WHERE Id = :jobId];
        System.assertEquals(1, cronTriggers.size(), 'Scheduled job should be created');
    }
    
    
}