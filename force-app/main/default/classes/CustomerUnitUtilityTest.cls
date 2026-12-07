@isTest
public class CustomerUnitUtilityTest {
    
    @testSetup
    static void setupData() {
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        // Create BatchCounterSettings__c custom setting
        BatchCounterSettings__c setting = new BatchCounterSettings__c(
            Name = 'PDC',
            Batch_Number__c = 1000
        );
        insert setting;
        
        
        // Create test data
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        acc = acc;
        
        Project__c project = new Project__c(Name = 'Test Project',Project_Code__c = 'P001');
        insert project;
        project = project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Existing_Oracle_Sales_Booking_No__c = 'TEST-123',
            SPA_Execution_Date__c = Date.today()
        );
        insert salesBooking;
        salesBooking = salesBooking;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = acc.Id,
            Sales_Booking__c = salesBooking.Id,
            Project__c = project.Id,
            SPA_Execution_Date__c = Date.today(),
            Status__c ='Sold'
            
        );
        insert customerUnit;
        
        Buyer__c primaryBuyer = new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'John Doe',
            Primary_Party__c = true,
            Country_of_Residence__c = 'United Arab Emirates'
        );
        insert primaryBuyer;
        
        Buyer__c jointBuyer = new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'Jane Doe',
            Primary_Party__c = false
        );
        insert jointBuyer;
        
        // Create Other Charges
        Other_Charges__c oqoodCharge = new Other_Charges__c(
            Project__c = project.Id,
            Charges_Name__c = 'Oqood Transaction Fee',
            Price_Number__c = 1000
        );
        insert oqoodCharge;
        
        // Create Customer Unit Other Charges
        Customer_Unit_Other_Charges__c cuCharge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = customerUnit.Id,
            Amount__c = 500,
            Charges_Name__c = 'Test Charge'
        );
        insert cuCharge;
        cuCharge = cuCharge;
        
        // Create Payment Plan
        Payment_Plan__c paymentPlan =new Payment_Plan__c(
            Approval_Check__c = true,
            Approval_Step_Status__c = 'Approved by CEO',
            Bypass_Approval__c = true,
            Project__c  = project.Id);
        insert paymentPlan;
        paymentPlan = paymentPlan;
        
        Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = paymentPlan.Id,
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true
        );
        insert spp;
        spp = spp;
        
        
        
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 0; i < 2; i++) {
            receipts.add(new Receipt__c(
                Cheque_Type__c = 'PDC',
                Customer_Unit__c= customerUnit.id,
                Oracle_Receipt_Status__c = 'CLEARED',
                Cheque__c = 'Cheque' + i,
                Cheque_Date__c = Date.today().addDays(10),
                Receipt_Amount_Number__c = 1000 + i,
                Sync_Receipt_to_Oracle__c = true,
                Unidentified__c = true
                
            ));
        }
        receipts.add(new Receipt__c(
            
            Oracle_Receipt_Status__c = 'CLEARED',
            Customer_Unit__c= customerUnit.id,
            Receipt_Amount_Number__c = 1000 ,
            Sync_Receipt_to_Oracle__c = true,
            Unidentified__c = true
        ));
        insert receipts;

        String ApplicableRecordTypeID = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();        
        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Credit_Amount_Number__c = 500,
            VAT__c = 5,
            RecordTypeID=ApplicableRecordTypeID,
            VAT_Code__c = 'VAT123',
            GL_Date__c = Date.today()
        );
        insert creditMemo;
        
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Debit_Memo_Type__c ='Customer Refund',
            Debit_Amount_Number__c=50,
            GL_Date__c = System.today() 
        );
        insert testDebitMemo;
        Debit_Memo__c testDebitMemo1 = new Debit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Debit_Memo_Type__c ='Fund Transfer',
            Debit_Amount_Number__c=100,
            GL_Date__c = System.today()
        );
        insert testDebitMemo1;
        
    }
    
        
    @isTest
    static void testUpdateUnitRealizedCollection() {
       Customer_Unit__c cu = [select id from Customer_Unit__c limit 1];
        CustomerUnitUtility.UpdateUnitRealizedCollection(new list<String>{cu.id},true);
    }

    @isTest
    static void testBatchAndSchedule() {
        Test.startTest();
        CustomerUnitUtility utility = new CustomerUnitUtility();
        String cronExpr = '0 0 0 15 3 ? 2030';
        System.schedule('Test Schedule', cronExpr, utility);
        
        Database.executeBatch(utility);
        Test.stopTest();
    }
}