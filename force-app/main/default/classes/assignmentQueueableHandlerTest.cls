@isTest
public class assignmentQueueableHandlerTest {
    
    @testSetup
    static void setupData() { 
        
        
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        Operating_Units__c testOU =new Operating_Units__c();
        insert testOU;
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Operating_Unit__c = testOU.Id
        );
        insert testProject;
        
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Status__c = 'Closed',
            Head_Of_sales__c = UserInfo.GetUserId()
            
        );
        insert testBooking;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Sales_Booking__c = testBooking.Id,
            Project__c = testProject.Id
        );
        insert testUnit;
        
        
        
        // Create test data for Invoice, Case, and related records
        Invoice__c testInvoice = new Invoice__c(Cancelled__c = false, Customer_Unit__c = testUnit.id );
        insert testInvoice;
        
        Case testCase = new Case(
            Sales_Booking__c = testBooking.id, 
            New_Sales_Booking__c = testBooking.id, 
            New_Customer_Unit__c = testUnit.id, 
            Existing_Customer_Unit__c = testUnit.id,
            ownerId = userInfo.getUserId(),
			RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Fund Transfer').getRecordTypeId(),
			Status = 'New'            
        );
        insert testCase;
        Task newTask = new Task(
            Subject = 'Test Task',
            OwnerId = UserInfo.getUserId(),  // Assign the current user as the owner
            WhatId = testCase.Id,  // Link it to the test case
            Status = 'Not Started'
        );
        insert newTask;

        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(Paid_Amount__c = 100, Immediate_Registration_fees__c = 100, Invoice__c = testInvoice.id);
        insert testInvoiceItem;
        
        RecordType applicableRecordType = [SELECT Id FROM RecordType WHERE DeveloperName = 'Applicable' LIMIT 1];
        
        // Create a Credit Memo record that meets the SOQL criteria
        Credit_Memo__c testCreditMemo = new Credit_Memo__c(
            Applied_Amount_Number__c = 100,  // Example applied amount
            Sales_Booking__c = testBooking.Id,
            Credit_Memo_Type__c = 'Refund',  // Ensure it's not 'Discount'
            RecordTypeId = applicableRecordType.Id,  // Use the 'Applicable' record type
            //Credit_Amount_inclusive_vat__c = 300,  // Make sure this value is large enough
            Fund_Transfer_Amount__c = 50,  // Some fund transfer amount
            Refund_Amount__c = 50,  // Some refund amount
            Credit_Amount_Number__c =300
           // VAT_Amount__c =10
        );
        insert testCreditMemo;
        
        // Create Transaction__c, Receipt__c, Credit_Memo__c, Debit_Memo__c, and Invoice_Item__c
        Transaction__c trn1 = new Transaction__c(Amount_Number__c = 100, Invoice_Item__c = testInvoiceItem.id);
        Transaction__c trn2 = new Transaction__c(Amount_Number__c = 200, Credit_Memo__c = testCreditMemo.id);
        insert new List<Transaction__c>{ trn1, trn2 };
            
            GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        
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
            Sales_Booking__c = testBooking.Id,
            Customer_Unit__c = customerUnit.Id,
            Receipt_Amount_Number__c = 2000,
            Receipt_Date__c = System.today(),
            Applied_Amount_Number__c = 0,
            OIC_Paas_Id__c = '123',
            Exchange_Rate__c = 1,
            Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED',
            Refund_Amount__c =10   ,
            Fund_Transfer_Amount__c =10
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
        
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(Applied_Amount_Number__c = 100);
        insert testDebitMemo;
        
        
    }
    
    @isTest
    static void testAssignmentQueueableHandler() {
        // Query the necessary data
        Invoice__c testInvoice = [SELECT Id FROM Invoice__c LIMIT 1];
        Case testCase = [SELECT Id,Sales_Booking__c,Existing_Customer_Unit__c,Sales_Booking__r.Name,New_Sales_Booking__c,New_Customer_Unit__c,Excess_Fund__c FROM Case LIMIT 1];
        
        // Create instance of assignmentQueueableHandler
        
        // Test the Queueable execution
        Test.startTest();
        try{
        	System.enqueueJob(new assignmentQueueableHandler(testCase));
        }catch(Exception ex){
            
        }
        Test.stopTest();
        
        List<Invoice_Item__c> invoiceItems = [SELECT Id, Paid_Amount__c FROM Invoice_Item__c WHERE Paid_Amount__c = 100];
        //System.assertEquals(1, invoiceItems.size(), 'Invoice Item should be updated with correct paid amount.');
    }
    
    @isTest
    static void testCreateResaleFTCase() {
        
        Test.startTest();
        Case testCase = [SELECT Id,RecordTypeId, New_Sales_Booking__c,Sales_Booking__r.Name,Existing_Customer_Unit__c,New_Customer_Unit__c,Excess_Fund__c FROM Case LIMIT 1];
        try{
        	assignmentQueueableHandler.createResaleFTCase(testCase);
        }catch(Exception ex){
            
        }
        Test.stopTest();
        
        // Assert that a new Case record has been created for Resale FT
        List<Case> resaleCases = [SELECT Id,New_Sales_Booking__c,Existing_Customer_Unit__c, Status FROM Case WHERE Parent_Case__c = :testCase.Id AND RecordType.Name = 'Fund Transfer'];
        //System.assertEquals(1, resaleCases.size(), 'A Fund Transfer case should have been created.');
    }
}