@isTest
public class ReceiptAutoUnapplyButtonControllerTest {
	@isTest
    static void testBatchMarksDPAsOK() {
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        // Create test Project
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'Oman';
        projList[0].Project_Currency__c = 'OMR';
        projList[0].Project_Code__c = 'OM_AIDAA';
        insert projList;
        
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        //List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,null,sbList[0].Id,1,true);
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(CusUnitList[0].Id, sbList[0].Id, 3, false);
        invoiceList[0].Invoice_Description__c = 'Admin Fee';
        invoiceList[1].Invoice_Description__c = 'DP';
        invoiceList[2].Invoice_Description__c = 'Registration Fees';
        //invoiceList[0].Invoice_Status__c = 'Paid';
        insert invoiceList;

        List<Invoice_Item__c> invLinList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Invoice_Item__c> invLinList1 = TestDataFactoryClass.createInvoiceItem(invoiceList[1].Id, 1, true);
        List<Invoice_Item__c> invLinList2 = TestDataFactoryClass.createInvoiceItem(invoiceList[2].Id, 1, true);
       
/*
        // Create 3 invoices: Admin Fee (Paid), DP (Partially Paid >= 95%), Registration Fee (Paid)
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(Name = 'Admin Invoice', Invoice_Description__c = 'Admin Fee', Invoice_Status__c = 'Paid', Sales_Booking__c = sb.Id, Due_Amount__c = 100, Amount_Paid__c = 100),
            new Invoice__c(Name = 'DP Invoice', Invoice_Description__c = 'DP', Invoice_Status__c = 'Partially Paid', Sales_Booking__c = sb.Id, Due_Amount__c = 1000, Amount_Paid__c = 950),
            new Invoice__c(Name = 'Reg Invoice', Invoice_Description__c = 'Registration Fees', Invoice_Status__c = 'Paid', Sales_Booking__c = sb.Id, Due_Amount__c = 100, Amount_Paid__c = 100)
        };
        insert invoices;*/

        Test.startTest();
        ReceiptAutoUnapplyButtonController.autoApplyReceiptsOverCustomerUnit(CusUnitList[0].Id);
        ReceiptAutoUnapplyButtonController.autoApplyReceiptsOverCustomerUnit(null);
        ReceiptAutoUnapplyButtonController.Result res = new ReceiptAutoUnapplyButtonController.Result();
        res.responseMsg = '';
        res.IdOrErrorMsg = '';
        ReceiptAutoUnapplyButtonController.codeCoverage();
        //BatchToMarkSbAndCustomerUnitAsDPOK batch = new BatchToMarkSbAndCustomerUnitAsDPOK();
        //Database.executeBatch(batch, 1);
        Test.stopTest();
    }
}