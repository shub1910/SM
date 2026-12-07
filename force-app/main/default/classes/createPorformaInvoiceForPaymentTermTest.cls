@isTest
public class createPorformaInvoiceForPaymentTermTest {
    
    @testSetup
    static void setup() {
        Lead lead = TestDataFactoryClass.getLead();
        
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        
        for(Project__c pro : projList){ 
  			pro.Allow_Auto_Invoice_Generation__c =true;          
        }
        update projList;
        
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
                
        Payment_Plan__c testPlan = new Payment_Plan__c(
            Name = 'Test Plan'
        );
        insert testPlan;
        
        for(Sales_Booking__c sb: sbList){
            sb.Token_Acknowledgement__c=true;
            sb.Deal_Status__c='Sold';
        }
        update sbList;
        for(Customer_Unit__c cu: csuList){
            cu.Status__c='Sold';
        }
        update csuList;

        
        Selected_Payment_Plan__c testSelectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c = testPlan.Id,
            Customer_Unit__c = csuList[0].Id,
            Sales_Booking__c = sbList[0].Id,
            Is_Active__c = true,
            Version__c = 1
        );
        insert testSelectedPlan;
        
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Payment_Date__c = System.today().addDays(10),
            Installment__c = 'I001',
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false,
            Selected_Payment_Plan__c = testSelectedPlan.id
        );
        insert paymentLineItem;
        
        
        Payment_Line_Item__c paymentLineItem2 = new Payment_Line_Item__c(
            Payment_Date__c = System.today().addDays(30),
            Installment__c = 'I002',
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false,
            Selected_Payment_Plan__c = testSelectedPlan.id
        );
        insert paymentLineItem2;
        
             
      //  (SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c,Invoice_Category__c,Auto_created_by_Batch__c,Payment_Term__r.Payment_Date__c,Due_Amount_Inclusive_VAT__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\')
    
    }
    
    
    @isTest
    static void testBatchExecution() {
        Test.startTest();
        
        
        createPorformaInvoiceForPaymentTermBatch batch = new createPorformaInvoiceForPaymentTermBatch();
        Id batchId = Database.executeBatch(batch);
        
        convertInvoiceToActualBatch batch1 = new convertInvoiceToActualBatch();
        Id batchId1 = Database.executeBatch(batch1);
        
        Test.stopTest();
        
        List<AsyncApexJob> jobs = [SELECT Status FROM AsyncApexJob WHERE Id = :batchId];
        System.assertEquals('Completed', jobs[0].Status);
    }
    
    
    @isTest
    static void testFinishMethod() {
        
        createPorformaInvoiceForPaymentTermBatch batch = new createPorformaInvoiceForPaymentTermBatch();
        batch.finish(null);
    }
    
    @isTest
    static void testScduleExecuteMethod() {
    createPorformaInvoiceForPaymentTermBatch batch = new createPorformaInvoiceForPaymentTermBatch();
                    
       //batch.execute(null);
    }
    
    
    @isTest
    static void testExecuteMethod() {
        Lead lead = TestDataFactoryClass.getLead();
        LEAD.EMAIL = 'JP@GAIM.COM';
        LEAD.PHONE = '282828282';
        UPDATE LEAD;
        
        
            Project__c project = new Project__c();
            project.Name = 'Test Project testing';
            project.Project_Code__c = 'XYLnml testing';
            project.Master_Developer__c = 'Business Bay LLC';
            project.Project_Code__c = 'OM_AIDAA testing';
            project.Country__c = 'Oman';
            project.Allow_Auto_Invoice_Generation__c =true; 
        
        insert project;
        List<Project__c> projList = new List<Project__c>();
        projList.add(project);
          
        List<Account> accList = [select id, name from account];//'TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
                
        Payment_Plan__c testPlan = new Payment_Plan__c(
            Name = 'Test Plan'
        );
        insert testPlan;
        
        Selected_Payment_Plan__c testSelectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c = testPlan.Id,
            Customer_Unit__c = csuList[0].Id,
            Sales_Booking__c = sbList[0].Id,
            Is_Active__c = true,
            Version__c = 1
        );
        insert testSelectedPlan;
        
        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Payment_Date__c = System.today().addDays(30),
            Installment__c = 'Admin Fee',
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false,
            Selected_Payment_Plan__c = testSelectedPlan.id
        );
       
        insert paymentLineItem;
        
        test.startTest();
        List<project__c> prolist = [select id , Allow_Auto_Invoice_Generation__c from project__c where Allow_Auto_Invoice_Generation__c=true];
        List<Payment_Line_Item__c> paymentTermList = [SELECT Id, Final_Amount__c,isProformaInvoiceGenerated__c,Invoice_Generated__c,Balance_to_Pay__c FROM Payment_Line_Item__c WHERE Id = :paymentLineItem.Id];
        createPorformaInvoiceForPaymentTermBatch batch = new createPorformaInvoiceForPaymentTermBatch();
       batch.execute(null, prolist);
        
        System.assertEquals(0, batch.successPtIds.size());
        test.stopTest();
    }
}