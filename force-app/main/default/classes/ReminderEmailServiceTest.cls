@IsTest
private class ReminderEmailServiceTest {
    
    @IsTest
    static void testSendPaymentReminderBatch_FullFlow() {
        Account acc = new Account(FirstName='Test', LastName='User', Email_Address__c='test@example.com', RecordTypeId=[SELECT Id FROM RecordType WHERE SObjectType='Account' AND Name='Person Account' LIMIT 1].Id);
        insert acc;
        Project__c proj = new Project__c(Name='Test Project'); insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(); insert sb;
        Date today = Date.today();
        upsert new GL_Period_Master__c(Name='Test Open GL', PeriodStartDate__c=today.addDays(-15), PeriodEndDate__c=today.addDays(15), Status__c='Open', Module__c='GL');
        Customer_Unit__c cu = new Customer_Unit__c(Name='Unit 101', Account__c=acc.Id, Project__c=proj.Id, Sales_Booking__c=sb.Id);
        insert cu;
        List<Invoice__c> invoices = new List<Invoice__c>();
        List<Id> invoiceIds = new List<Id>();
        invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(-5), Billing_Date__c=today.addDays(-30), TransactionType_Name__c='Payment plan invoices'));
        invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today, Billing_Date__c=today.addDays(-30), TransactionType_Name__c='Payment plan invoices'));
        insert invoices;
        List<Invoice_Item__c> invoiceItems = new List<Invoice_Item__c>();
        for (Invoice__c inv : invoices) {
            invoiceIds.add(inv.id);
            invoiceItems.add(new Invoice_Item__c(Invoice__c=inv.Id, Immediate_Registration_fees__c=2000, Due_Amount_Number__c=3000, Paid_Amount__c=0)); }
        insert invoiceItems;
        Receipt__c rec = new Receipt__c(Customer_Unit__c=cu.Id, Oracle_Receipt_Status__c='ALLOCATED', Cheque_Date__c =today.addDays(-15) ); insert rec;
        Test.startTest();
        SendPaymentReminderBatch batch = new SendPaymentReminderBatch(new Set<Id>(invoiceIds));
        Database.executeBatch(batch, 50);
    }
    
    @IsTest
    static void testSendPaymentReminderBatch_FullFlow2() {
        Account acc = new Account(FirstName='Test', LastName='User', Email_Address__c='test@example.com', RecordTypeId=[SELECT Id FROM RecordType WHERE SObjectType='Account' AND Name='Person Account' LIMIT 1].Id);
        insert acc;
        Project__c proj = new Project__c(Name='Test Project'); insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(); insert sb;
        Date today = Date.today();
        upsert new GL_Period_Master__c(Name='Test Open GL', PeriodStartDate__c=today.addDays(-15), PeriodEndDate__c=today.addDays(15), Status__c='Open', Module__c='GL');
        Customer_Unit__c cu = new Customer_Unit__c(Name='Unit 101', Account__c=acc.Id, Project__c=proj.Id, Sales_Booking__c=sb.Id );
        insert cu;
        List<Invoice__c> invoices = new List<Invoice__c>();
        List<Id> invoiceIds = new List<Id>();
        invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(-5), Billing_Date__c=today.addDays(0), TransactionType_Name__c='Payment plan invoices' ));
        invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(-7), Billing_Date__c=today.addDays(-7), TransactionType_Name__c='Payment plan invoices'));
		invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(-14), Billing_Date__c=today.addDays(-14), TransactionType_Name__c='Payment plan invoices'));
        insert invoices;
        List<Invoice_Item__c> invoiceItems = new List<Invoice_Item__c>();
        for (Invoice__c inv : invoices) {
            invoiceIds.add(inv.id);
            invoiceItems.add(new Invoice_Item__c(Invoice__c=inv.Id, Immediate_Registration_fees__c=2000, Due_Amount_Number__c=300000, Paid_Amount__c=1000)); }
        insert invoiceItems;
        Receipt__c rec = new Receipt__c(Customer_Unit__c=cu.Id, Oracle_Receipt_Status__c='ALLOCATED', Cheque_Date__c =today.addDays(-15) ); insert rec;
        Test.startTest();
        SendPaymentReminderBatch batch = new SendPaymentReminderBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();
    }
    
@IsTest
static void testSchedulerExecutesBatch() {
    Test.startTest();
    SendPaymentReminderSchd scheduler = new SendPaymentReminderSchd();
    scheduler.execute(null); 
    Test.stopTest();
}


@IsTest
    static void testSendPaymentReminderBatch_FullFlow3() {
        Account acc = new Account(FirstName='Test', LastName='User', Email_Address__c='', RecordTypeId=[SELECT Id FROM RecordType WHERE SObjectType='Account' AND Name='Person Account' LIMIT 1].Id);
        insert acc;
        Project__c proj = new Project__c(Name='Test Project'); insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(); insert sb;
        Date today = Date.today();
        upsert new GL_Period_Master__c(Name='Test Open GL', PeriodStartDate__c=today.addDays(-20), PeriodEndDate__c=today.addDays(20), Status__c='Open', Module__c='GL');
        Customer_Unit__c cu = new Customer_Unit__c(Name='Unit 101', Account__c=acc.Id, Project__c=proj.Id, Sales_Booking__c=sb.Id );
        insert cu;
        List<Invoice__c> invoices = new List<Invoice__c>();
        List<Id> invoiceIds = new List<Id>();
        invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(-5), Billing_Date__c=today.addDays(-5), TransactionType_Name__c='Payment plan invoices' ));
        invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(+7), Billing_Date__c=today.addDays(+7), TransactionType_Name__c='Payment plan invoices'));
		invoices.add(new Invoice__c(Customer_Unit__c=cu.Id, Sales_Booking__c=sb.Id, Reversal_Invoice__c=false, Invoice_Category__c='Actual', GL_Date__c=today, Invoice_Due_Date__c=today.addDays(+14), Billing_Date__c=today.addDays(+18), TransactionType_Name__c='Payment plan invoices'));
        insert invoices;
        List<Invoice_Item__c> invoiceItems = new List<Invoice_Item__c>();
        for (Invoice__c inv : invoices) {
            invoiceIds.add(inv.id);
            invoiceItems.add(new Invoice_Item__c(Invoice__c=inv.Id, Immediate_Registration_fees__c=2000, Due_Amount_Number__c=300000, Paid_Amount__c=1000)); }
        insert invoiceItems;
        Receipt__c rec = new Receipt__c(Customer_Unit__c=cu.Id, Oracle_Receipt_Status__c='ALLOCATED', Cheque_Date__c =today.addDays(-15) ); insert rec;
        Test.startTest();
        SendPaymentReminderBatch batch = new SendPaymentReminderBatch(new Set<Id>(invoiceIds));
        Database.executeBatch(batch, 50);
        Test.stopTest();
    }  
}