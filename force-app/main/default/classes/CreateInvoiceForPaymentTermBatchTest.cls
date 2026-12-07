@isTest
public class CreateInvoiceForPaymentTermBatchTest {
    
    @testSetup
    static void setup() {
        Project__c project = new Project__c(Name='Test Project', Project_Currency__c='USD');
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c=project.Id, 
            Token_Acknowledgement__c=true, 
            Deal_Status__c = 'Sold'
        );
        insert salesBooking;
        
        Customer_Unit__c unit = new Customer_Unit__c(
            Name='Test Unit', 
            Sales_Booking__c=salesBooking.Id, 
            Status__c='Sold'
        );
        insert unit;
        
        Payment_Plan__c plan = new Payment_Plan__c(Name='Test Plan');
        insert plan;
        
        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c=plan.Id,
            Is_Active__c = true, 
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert selectedPlan;

        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;

        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Type__c='Date Based', 
            Event_Type__c='Months', 
            Days__c=10, 
            Months__c=1
        );
        insert milestone;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c=selectedPlan.Id,
            Payment_Date__c=System.today(),
            Installment__c='1',
            VAT__c=50,
            Percent__c =10,
            VAT_Rate__c=5,
            Due_Amount_Number__c=1050,
            Paid_Amount_Number__c=0,
            Milestone__c=milestone.Id,
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false
        );
        insert pli;

        Invoice__c inv = new Invoice__c(
            Payment_Term__c = pli.Id, 
            Customer_Unit__c = unit.Id, 
            Sales_Booking__c = salesBooking.Id
        );
        insert inv;
        
        Invoice_Item__c invItm = new Invoice_Item__c(
            Invoice__c = inv.Id, 
            Due_Amount_Number__c = 1000, 
            Paid_Amount__c = 1000
        );
        Insert invItm;
        
        upsert new Customer_Unit_Other_Charges__c(
        Sales_Booking__c = salesBooking.Id,
        Customer_Unit__c = unit.Id,
        Type__c = 'Amount',
        Rate__c = 0,
        Charges_Name__c = 'Registration Fees',
        Amount__c = 5000,
        VAT_Rate__c = 0
    );
    }
    
    
    @isTest
    static void testBatchExecution() {
        Test.startTest();
        
        CreateInvoiceForPaymentTermBatch batch = new CreateInvoiceForPaymentTermBatch();
        Id batchId = Database.executeBatch(batch);
        
        Test.stopTest();
        
        List<AsyncApexJob> jobs = [SELECT Status FROM AsyncApexJob WHERE Id = :batchId];
        System.assertEquals('Completed', jobs[0].Status);
    }
    
    
    @isTest
    static void testFinishMethod() {
        
        CreateInvoiceForPaymentTermBatch batch = new CreateInvoiceForPaymentTermBatch();
        batch.finish(null);
    }
    
    @isTest
    static void testScduleExecuteMethod() {
        CreateInvoiceForPaymentTermBatch batch = new CreateInvoiceForPaymentTermBatch();
        batch.execute(null);
    }
    
    
    @isTest
    static void testExecuteMethod() {
        
        test.startTest();
        List<Payment_Line_Item__c> paymentTermList = [SELECT Id, Final_Amount__c,isProformaInvoiceGenerated__c,Invoice_Generated__c,Balance_to_Pay__c FROM Payment_Line_Item__c];
        CreateInvoiceForPaymentTermBatch batch = new CreateInvoiceForPaymentTermBatch();
        batch.execute(null, paymentTermList);
        test.stopTest();
    }
}