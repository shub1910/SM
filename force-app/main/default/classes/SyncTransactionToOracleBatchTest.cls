@isTest
public class SyncTransactionToOracleBatchTest {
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
	}

	@isTest
    static void testBatchExecutionVATInvoices() {
        Test.startTest();
        user u = [select id from User where email='testuser@test.com'];
        
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
		List<Id> unitIds = new List<Id>();
		unitIds.add(custUnit.Id);
        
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

        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = custUnit.Id,
          	Receipt_Amount_Number__c = 2000,
            Receipt_Date__c = System.today(),
            Applied_Amount_Number__c = 0,
			OIC_Paas_Id__c = '123',
			Exchange_Rate__c = 1,
			Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt;

        // Create test invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = custUnit.Id
        );
        insert testInvoice;

        // Create test invoice item
        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Due_Amount_Number__c = 1000
        );
        insert testInvoiceItem;

        Transaction__c testTransaction = new Transaction__c(
            Receipt__c = receipt.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = 500,
            OIC_Paas_Id__c = null,
            Credit_Memo__c = creditMemo.Id
        );
        insert testTransaction;
       
        
        System.runAs(u) {

            String jobId = System.schedule('Test Schedule Job', '0 0 0 ? * MON', new SyncTransactionToOracleBatch());
            SyncTransactionToOracleBatch batchJob1 = new SyncTransactionToOracleBatch();
            Database.executeBatch(batchJob1);

        }
        
                    Test.stopTest();
        
    }
}