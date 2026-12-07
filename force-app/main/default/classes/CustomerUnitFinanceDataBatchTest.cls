@isTest
public class CustomerUnitFinanceDataBatchTest {
    
    @TestSetup
    static void makeData(){
        Project__c proj = new Project__c(
            Project_Code__c = 'TV',
            Project_Currency__c = 'AED'
        );
        insert proj;
        
        Building__c bld = new Building__c(Project__c = proj.Id);
        insert bld;
        
        Floor__c fl = new Floor__c(Building__c = bld.Id,Floor_Code__c ='0012');
        insert fl;
        
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
        
        Inventory__c inv = new Inventory__c(
            Building__c = bld.Id,
            Floor__c = fl.Id,
            Unit_Price_Number__c = 55,
            Inventory_Status__c = 'Reserved'
        );
        insert inv;
        
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(
            First_Name__c = 'Test Booking',
            Email__c = 'test@example.com',
            KYC_Done__c = false,
            
            Project__c = proj.Id
            
        );
        insert testSalesBooking;
        
        Customer_Unit__c cu = new Customer_Unit__c(
            Inventory__c = inv.Id,
            Project__c = proj.Id,
            Sales_Booking__c = testSalesBooking.Id
        );
        insert cu;
        
        
        
        Transaction_Type__c testTransactionType = new Transaction_Type__c(
            Project__c = proj.Id,
            Usage_Type__c = 'All',
            VAT_Code__c = 'OMAN ZERO PC',
            VAT_Rate__c = 5,
            Billing_Line__c = 'Regis Fees',
            Memo_Line_Name__c = 'Registration Fees'
        );
        insert testTransactionType;
        
        Other_Charges__c testOrtherCharges = new Other_Charges__c(
            Project__c = proj.Id,
            Charges_Name__c = 'Registration Fees',
            Calculation_Type__c = '% of Basic',
            Rate__c = 4,
            Default_Flag__c = true
        );
        insert testOrtherCharges;
        
        Invoice__c testInvoice = new Invoice__c(
            Invoice_Description__c = 'Registration Fees',
            Sales_Booking__c = testSalesBooking.Id,
            Customer_Unit__c = cu.Id,
            Invoice_Due_Date__c = Date.today().addDays(-40),
            GL_Date__c = System.today(),
            Validated__c = true,
            Invoice_Category__c='Actual',
            Synched__c= true,
            LPF_Created__c = false
        );
        insert testInvoice;
        
        Invoice_Item__c testInvoiceItem = new Invoice_Item__c(
            Paid_Amount__c = 10000,
            Due_Amount_Number__c = 50000,
            Invoice__c = testInvoice.Id
        );
        insert testInvoiceItem;
        
        
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = cu.Id,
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
            Customer_Unit__c = cu.Id,
            Receipt_Amount_Number__c = 24000,
            Receipt_Date__c = System.today().addDays(-10),
            Applied_Amount_Number__c = 0,
            OIC_Paas_Id__c = '123',
            Exchange_Rate__c = 1,
            Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt1;
        
        
        Transaction__c testTransaction1 = new Transaction__c(
            Receipt__c = receipt.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = 500,
            OIC_Paas_Id__c = null
        );
        insert testTransaction1;
        
        Transaction__c testTransaction2 = new Transaction__c(
            Receipt__c = receipt.Id,
            Invoice_Item__c = testInvoiceItem.Id,
            Type__c ='Refund',
            Amount_Number__c = 500,
            OIC_Paas_Id__c = null
            //Credit_Memo__c = creditMemo.Id
        );
        insert testTransaction2;
        
        Transaction__c testTransaction3 = new Transaction__c(
            Receipt__c = receipt1.Id,
            Type__c ='Fund Transfer',
            Invoice_Item__c = testInvoiceItem.Id,
            Amount_Number__c = 500,
            OIC_Paas_Id__c = null
        );
        insert testTransaction3;
        
        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = cu.Id,
            Invoice__c=testInvoice.id,
            Credit_Amount_Number__c = 5,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            GL_Date__c = Date.today()
        );
        insert creditMemo;
        
    }
    
    @isTest
    static void testExecute(){
        
        Test.startTest();
        CustomerUnitFinanceDataBatch scheduler = new CustomerUnitFinanceDataBatch();
        
        // Schedule the job with a CRON expression (runs once in test context)
        String cronExp = '0 0 0 15 3 ? 2027'; // 15th March 2025 at midnight
        System.schedule('Test Scheduled Job', cronExp, scheduler);
        
        Test.stopTest();
    }
     @isTest
    static void testBatchExecute(){
        
        Test.startTest();
        CustomerUnitFinanceDataBatch batch = new CustomerUnitFinanceDataBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();
    }
    
    @isTest
    static void testupdateReceipstDetail() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CustomerUnitFinanceDataBatch.updateReceipstDetail(new List<ID>{custUnit.Id});
        Test.stopTest();
    }
    @isTest
    static void testupdateInvoicesDetail() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CustomerUnitFinanceDataBatch.updateInvoicesDetail(new List<ID>{custUnit.Id});
        Test.stopTest();
    }
     @isTest
    static void testupdateInvoicesAdjustDetail() {
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CustomerUnitFinanceDataBatch.updateInvoicesAdjustDetail(new List<ID>{custUnit.Id});
        Test.stopTest();
    }
    
}