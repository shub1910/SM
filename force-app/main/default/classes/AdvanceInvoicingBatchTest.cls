@isTest
public class AdvanceInvoicingBatchTest {
    @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId(),
            FirstName = 'John',
            LastName = 'Doe',
            Mobile_Number__c = '501234567',
            Email_Address__c = 'john.doe@test.com',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'P123456',
            Passport_Expiry_Date__c = Date.today().addYears(5)
        );
        insert testAccount;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Deal_Status__c = 'Booking Under Approval',
            KYC_Done__c = false,
            Token_Acknowledgement__c = true
        );
        insert salesBooking;
        
        Buyer__c buyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Email__c = 'john.doe@test.com',
            Mobile__c = '501234567',
            Primary_Party__c = true,
            Sales_Booking__c = salesBooking.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'P123456',
            Passport_Expiry_Date__c = Date.today().addYears(5)
        );
        insert buyer;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Status__c = 'Pending SPA Generation',
            Unapplied_Receipt_Amount__c = 6000
        );
        insert customerUnit;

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
            VAT__c = 5,
            Percent__c=5,
            Installment__c = 'I0001',
            Invoice_Generated__c = false,
            Payment_Date__c = System.today(),
            Due_Amount_Number__c = 1000,
            isProformaInvoiceGenerated__c = false
        );
        insert paymentLineItem;

        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Refund_Amount__c = 0,
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = System.today().addDays(-8),
            Applied_Amount_Number__c = 0,
            Fund_Transfer_Amount__c = 0,
            OIC_Paas_Id__c = '123',
            Exchange_Rate__c = 1,
            Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt;
    }

    @isTest
    static void testUnAppliedAmountInvoiceGenScheBatch() {
        Test.startTest();
        AdvanceInvoicingBatch batch = new AdvanceInvoicingBatch(new List<Id>{[select id from Customer_Unit__c limit 1].Id});
        Database.executeBatch(batch, 1);
        Test.stopTest(); 
    }

    @isTest
    static void testUnAppliedAmountInvoiceGenScheBatch1() {
        Test.startTest();
        AdvanceInvoicingBatch batch = new AdvanceInvoicingBatch(new List<Id>());
        Database.executeBatch(batch, 1);
        Test.stopTest(); 
    }

    @isTest
    static void testAdvanceInvoicingSchedulable() {
        Test.startTest();
        AdvanceInvoicingBatch schedulableBatch = new AdvanceInvoicingBatch();
        String cronExp = '0 0 12 * * ?';
        System.schedule('Test Advance Invoicing Batch', cronExp, schedulableBatch);
        Test.stopTest(); 
    }

    @isTest
    static void testAdvanceInvoicingQueueable() {
        Test.startTest();
        AdvanceInvoicingBatch queueableBatch = new AdvanceInvoicingBatch();
        queueableBatch.execute((QueueableContext)null);
        Test.stopTest(); 
    }

    @isTest
    static void testAdvanceInvoicingResaleContext() {
        Case resaleCase = new Case(Subject = 'Test Resale Case');
        insert resaleCase;
        List<Id> unitIds = new List<Id>{[select id from Customer_Unit__c limit 1].Id};
        
        Test.startTest();
        // Test 3-arg constructor
        AdvanceInvoicingBatch batch3Arg = new AdvanceInvoicingBatch(unitIds, resaleCase, 5);
        
        // Test 4-arg constructor with FT Resale Context = true
        AdvanceInvoicingBatch batch4Arg = new AdvanceInvoicingBatch(unitIds, resaleCase, 5, true);
        
        // Execute batch to cover isFTResaleContext logic in start and execute
        Database.executeBatch(batch4Arg, 1);
        Test.stopTest();
    }
}