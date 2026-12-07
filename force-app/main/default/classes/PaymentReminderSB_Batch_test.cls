/**
*
* See the Apex Language Reference for more information about Testing and Code Coverage.
*/
@isTest
private class PaymentReminderSB_Batch_test {
    
    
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
        sb.Flag_for_script__c=true;
        insert sb; 
        
        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Sales_Booking__c = sb.Id,
            Status__c = 'SPA Executed'
            
        );
        insert testUnit;
        
        // Create Payment Term
        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Is_Active__c = true,Customer_Unit__c = testUnit.Id
            
        );
        insert selectedPlan;
        
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPlan.Id,
            Installment__c = 'DP',
            Due_Amount_Number__c=40000,
            Paid_Amount_Number__c=200
            
        );
        insert paymentLineItem;
    }
    
    @isTest
    static void testPaymentReminderOnDueDate() {
        Sales_Booking__c sb2 =[select id from Sales_Booking__c limit 1];
        // Create Invoice due today
        Invoice__c invoice = createTestInvoice(System.today());
        invoice.Invoice_Due_Date__c = Date.today().addDays(-10);
        invoice.Invoice_Description__c='DP';
        invoice.Sales_Booking__c=sb2.id;
        update invoice;
        
        Test.startTest();
        // Set mock for custom label
        //Test.setMock(WebServiceMock.class, new MockWebService());
        String ccEmailsLabel = System.Label.Payment_Reminder_Label;
        ccEmailsLabel = 'cc1@test.com, cc2@test.com';
        
        // Execute batch
        Database.executeBatch(new PaymentReminderSB_Batch());
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testMethod2() {
         Sales_Booking__c sb1 =[select id from Sales_Booking__c limit 1];
        
        // Create Invoice due today
        Invoice__c invoice = createTestInvoice(System.today());
        invoice.Invoice_Due_Date__c = Date.today().addDays(-10);
        invoice.Invoice_Description__c='DP';
        invoice.Sales_Booking__c=sb1.id;
        update invoice;
        
        Test.startTest();
        String ccEmailsLabel = System.Label.Payment_Reminder_Label;
        ccEmailsLabel = 'cc1@test.com, cc2@test.com';
        
        List<Invoice__c> invLst= [select id, BalanceToPay__c,Invoice_Description__c, Invoice_Status__c from Invoice__c];
        PaymentReminderSB_Batch.selectTemplateName(invLst);
        
        String query =  ' select id ,name,Deal_Submission_Date__c , '+ 
            ' (select id, BalanceToPay__c, Invoice_Status__c,Invoice_Description__c,Invoice_Due_Date__c from Invoices__r   ),'+
            ' (select id,name,Account__r.Email_Address__c,Account__r.Mobile_Number__c,Account__r.Mobile_Country_Code__c,Account__r.Name,Project__r.Name,Project__r.Address_1__c,Project__r.Address_Line_2__c from Customer_Units__r) from Sales_Booking__c ';
        System.debug('query==>'+query);
        
        List<Sales_Booking__c> sbList = Database.query(query);   
        
        PaymentReminderSB_Batch.mainMethod(sbList);
        
        for(Sales_Booking__c sb:sbList){
            PaymentReminderSB_Batch.createEmailContent('templateContent', sb, sb.Customer_Units__r) ;
            PaymentReminderSB_Batch.createEmail(sb.Customer_Units__r, 'htmlBody', new List<String>{'abc.xyz@gmail.com'},'createEmail');
            PaymentReminderSB_Batch.selectTemplateName(sb.Invoices__r);
        }
        
        (new PaymentReminderSB_Batch()).execute(null);
        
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
            Invoice_Due_Date__c = Date.today().addDays(-10),
            GL_Date__c = paymentLineItem.Payment_Date__c ?? paymentLineItem.Selected_Payment_Plan__r.Sales_Booking__r.Deal_Submission_Date__c,
            Billing_Date__c = System.today(),
            Transaction_Type_Id__c = tt != null ? tt.Transaction_Type_ID__c : '',
            Transaction_Type__c = tt != null ? tt.Id : null,
            Synched__c = true
            // Note: BalanceToPay is a roll-up summary field that will be automatically calculated
            // based on the Invoice Items
        );
        insert invoice;
        
        // Create related Invoice Item that will contribute to the BalanceToPay roll-up
        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c = invoice.Id,
            Due_Amount_Number__c = paymentLineItem.Due_Amount_Number__c >0?paymentLineItem.Due_Amount_Number__c : 5000,
            Paid_Amount__c = paymentLineItem.Paid_Amount_Number__c>0 ?paymentLineItem.Paid_Amount_Number__c: 100,
            
            Description__c = paymentLineItem.Payment_Milestone_Name__c,
            Item_Type__c = 'Payment plan Invoices',
            Currency__c = invoice.Currency__c
        );
        insert item;
        
        return invoice;
    }
    
    
}