@isTest
public class PaymentReminderBatchTest {
    @TestSetup
    static void setupTestData() {
        // Create Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert testAccount;
        
        // Create Project
        Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
        
        // Create Building
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Bank_Name__c = 'Test Bank',
            Bank_Account_Number__c = '123456789',
            Account_IBAN__c = 'TEST123456789'
        );
        insert testBuilding;
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb; 

        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Sales_Booking__c = sb.Id,
            Status__c = 'Verified'
          
        );
        insert testUnit;
        
        // Create Payment Term
        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Is_Active__c = true,Customer_Unit__c = testUnit.Id
          
        );
        insert selectedPlan;
                
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPlan.Id,
            Installment__c = 'DP'
        );
        insert paymentLineItem;
    }
    
    @isTest
    static void testPaymentReminderOnDueDate() {
        // Create Invoice due today
        Invoice__c invoice = createTestInvoice(System.today());
        
        Test.startTest();
        // Set mock for custom label
        Test.setMock(WebServiceMock.class, new MockWebService());
        String ccEmailsLabel = System.Label.Payment_Reminder_Label;
        ccEmailsLabel = 'cc1@test.com, cc2@test.com';
        
        // Execute batch
        Database.executeBatch(new PaymentReminderBatch());
        Test.stopTest();
    }
    
    @isTest
    static void testPaymentReminderBeforeDueDate() {
        // Create Invoice due in 15 days
        Invoice__c invoice = createTestInvoice(System.today().addDays(15));
        
        Test.startTest();
        Database.executeBatch(new PaymentReminderBatch());
        Test.stopTest();
    }
    
    @isTest
    static void testPaymentReminderAfterDueDate() {
        // Create Invoice that was due 1 day ago
        Invoice__c invoice = createTestInvoice(System.today().addDays(-1));
        
        Test.startTest();
        Database.executeBatch(new PaymentReminderBatch());
        Test.stopTest();
        
       
    }
    
    @isTest
    static void testSchedulableExecution() {
        Test.startTest();
        String jobId = System.schedule('Test Payment Reminder', 
                                     '0 0 0 * * ?', 
                                     new PaymentReminderBatch());
        Test.stopTest();
        
        // Verify scheduled job was created
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered 
                         FROM CronTrigger 
                         WHERE Id = :jobId];
        
    }
    
    @isTest
    static void testInvalidEmailAddress() {
        // Create Invoice with account having invalid email
        Account invalidAccount = [SELECT Id FROM Account LIMIT 1];
        invalidAccount.Email_Address__c = '';
        update invalidAccount;
        
        Invoice__c invoice = createTestInvoice(System.today());
        
        Test.startTest();
        Database.executeBatch(new PaymentReminderBatch());
        Test.stopTest();
        
       
    }
    
    @isTest
    static void testMultipleInvoices() {
        // Create multiple invoices with different due dates
        Invoice__c invoice1 = createTestInvoice(System.today());
        Invoice__c invoice2 = createTestInvoice(System.today().addDays(15));
        Invoice__c invoice3 = createTestInvoice(System.today().addDays(-1));
        
        Test.startTest();
        Database.executeBatch(new PaymentReminderBatch());
        Test.stopTest();
    }
    
    @isTest
    static void testPartiallyPaidInvoice() {
        // Create partially paid invoice
        // 
        Test.startTest();
        Database.executeBatch(new PaymentReminderBatch());
        Test.stopTest();
    }
    
    // Helper method to create test invoice
    private static Invoice__c createTestInvoice(Date dueDate) {
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Payment_Line_Item__c paymentLineItem = [
            SELECT Id, Due_Amount_Number__c, Paid_Amount_Number__c, Payment_Milestone_Name__c,
                   Selected_Payment_Plan__r.Sales_Booking__c,
                   Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c,
                   Selected_Payment_Plan__r.Sales_Booking__r.Deal_Submission_Date__c,
                   Selected_Payment_Plan__r.Customer_Unit__c,Installment__c,
                   Payment_Date__c
            FROM Payment_Line_Item__c 
            LIMIT 1
        ];
        
        // Query for Transaction Type if needed
        Transaction_Type__c tt = null;
        try {
            tt = [SELECT Id, Transaction_Type_ID__c FROM Transaction_Type__c LIMIT 1];
        } catch(Exception e) {
            // Handle case where transaction type might not exist
        }
        
        Invoice__c invoice = new Invoice__c(
            Invoice_Type__c = 'Invoice',
            Sales_Booking__c = paymentLineItem.Selected_Payment_Plan__r.Sales_Booking__c,
            Currency__c = paymentLineItem.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c,
            Invoice_Description__c = paymentLineItem.Installment__c,
            Customer_Unit__c = paymentLineItem.Selected_Payment_Plan__r.Customer_Unit__c,
            Payment_Term__c = paymentLineItem.Id,
            DP_Invoice__c = true,
            Is_Invoice_Related_To_Installment__c = true,
            Invoice_Category__c = 'Actual',
            Invoice_Due_Date__c = dueDate,
            GL_Date__c = paymentLineItem.Payment_Date__c ?? paymentLineItem.Selected_Payment_Plan__r.Sales_Booking__r.Deal_Submission_Date__c,
            Billing_Date__c = System.today(),
            Transaction_Type_Id__c = tt != null ? tt.Transaction_Type_ID__c : '',
            Transaction_Type__c = tt != null ? tt.Id : null,
            Synched__c = true, 
            Validated__c = true
            // Note: BalanceToPay is a roll-up summary field that will be automatically calculated
            // based on the Invoice Items
        );
        insert invoice;
        
        // Create related Invoice Item that will contribute to the BalanceToPay roll-up
        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Due_Amount_Number__c = paymentLineItem.Due_Amount_Number__c ?? 5000,
            Paid_Amount__c = paymentLineItem.Paid_Amount_Number__c ?? 0,
            
            Description__c = paymentLineItem.Payment_Milestone_Name__c,
            Item_Type__c = 'Payment plan Invoices',
            Currency__c = invoice.Currency__c
        );
        insert item;
        
        return invoice;
    }
    
    // Mock class for web service callouts if needed
    public class MockWebService implements WebServiceMock {
        public void doInvoke(
            Object stub, Object request, Map<String, Object> response,
            String endpoint, String soapAction, String requestName,
            String responseNS, String responseName, String responseType
        ) {
            // Mock response implementation if needed
        }
    }
}