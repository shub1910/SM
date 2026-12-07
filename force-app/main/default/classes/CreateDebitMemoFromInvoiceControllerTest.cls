@isTest
public class CreateDebitMemoFromInvoiceControllerTest {
@TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'USD'
        );
        insert proj;

        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;

        Sales_Booking__c sb=new Sales_Booking__c();
        insert sb;
        // Create test Customer Unit
        Customer_Unit__c custUnit = new Customer_Unit__c(
            Sales_Booking__c =sb.Id,
            Name = 'Test Customer Unit',
            Project__c = proj.Id
        );
        insert custUnit;
        
        // Create test Invoice
        Invoice__c inv = new Invoice__c(
             Customer_Unit__c = custUnit.Id,
            Currency__c = 'USD',
            Adjusted__c = false
        );
        insert inv;
        
        // Create test Invoice Items
        List<Invoice_Item__c> invItems = new List<Invoice_Item__c>();
        invItems.add(new Invoice_Item__c(
           Invoice__c = inv.Id,
            Due_Amount_Number__c = 1000,
           Item_Type__c = 'Service',
            Description__c = 'Test Description',
            VAT__c = 10
        ));
        invItems.add(new Invoice_Item__c(
            Invoice__c = inv.Id,
            Due_Amount_Number__c = 2000,
            Item_Type__c = 'Product',
            Description__c = 'Test Description 2',
            VAT__c = 10
        ));
        insert invItems;
    }
    
    @isTest
    static void testGetInvoiceLineItemByInvoiceId() {
        // Get test invoice
        Invoice__c inv = [SELECT Id FROM Invoice__c  LIMIT 1];
        
        Test.startTest();
        List<CreateDebitMemoFromInvoiceController.InvoiceLineItemWrapper> result = 
            CreateDebitMemoFromInvoiceController.getInvoiceLineItemByInvoiceId(inv.Id);
        Test.stopTest();
        
        // Verify results
        System.assertEquals(2, result.size(), 'Should return 2 invoice line items');
        System.assertNotEquals(null, result[0].invoiceItemId, 'Invoice Item Id should not be null');
        System.assertNotEquals('Test Invoice', result[0].invoiceName, 'Invoice name should match');
        System.assertEquals('USD', result[0].projCurrency, 'Currency should match');
    }
    
    @isTest
    static void testCreateDebitMemo() {
        // Get test invoice and invoice items
        Invoice__c inv = [SELECT Id FROM Invoice__c LIMIT 1];
        List<Invoice_Item__c> invItems = [SELECT Id FROM Invoice_Item__c WHERE Invoice__c = :inv.Id];
        
        // Prepare test data
        List<CreateDebitMemoFromInvoiceController.resInvoiceListWrapper> invData = 
            new List<CreateDebitMemoFromInvoiceController.resInvoiceListWrapper>();
        
        CreateDebitMemoFromInvoiceController.resInvoiceListWrapper wrapper = 
            new CreateDebitMemoFromInvoiceController.resInvoiceListWrapper();
        wrapper.itemId = invItems[0].Id;
        wrapper.adjAmount = 500;
        invData.add(wrapper);
        
        Test.startTest();
        String result = CreateDebitMemoFromInvoiceController.createDebitMemo(inv.Id, invData, 500);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals('Error', result, 'Debit Memo creation should not return error');
        
        // Verify Debit Memo creation
        Debit_Memo__c debitMemo = [SELECT Id, Debit_Amount_Number__c, Applied_Amount_Number__c, 
                                  Invoice__c, Vat__c 
                                  FROM Debit_Memo__c 
                                  WHERE Id = :result];
        System.assertEquals(500, debitMemo.Debit_Amount_Number__c, 'Debit amount should match');
        System.assertEquals(inv.Id, debitMemo.Invoice__c, 'Invoice reference should match');
        
        // Verify Invoice Item updates
        Invoice_Item__c updatedItem = [SELECT Id, Adjust_Amount__c 
                                     FROM Invoice_Item__c 
                                     WHERE Id = :invItems[0].Id];
        System.assertEquals(500, updatedItem.Adjust_Amount__c, 'Adjust amount should be updated');
        
        // Verify Invoice update
        Invoice__c updatedInv = [SELECT Id, Adjusted__c 
                                FROM Invoice__c 
                                WHERE Id = :inv.Id];
        System.assertEquals(true, updatedInv.Adjusted__c, 'Invoice should be marked as adjusted');
    }
    
    @isTest
    static void testCreateDebitMemoError() {
        Test.startTest();
        try {
            // Test with invalid Invoice Id
            List<CreateDebitMemoFromInvoiceController.resInvoiceListWrapper> invData = 
                new List<CreateDebitMemoFromInvoiceController.resInvoiceListWrapper>();
            String result = CreateDebitMemoFromInvoiceController.createDebitMemo(
                'invalidId', invData, 500);
            System.assert(false, 'Should throw an exception');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testInvoiceLineItemWrapper() {
        Invoice_Item__c invItem = [SELECT Id, Name, Due_Amount_Number__c, Description__c,
                                  Invoice__r.Customer_Unit__r.Project__r.Project_Currency__c,
                                  Invoice__c, Invoice__r.Name, BalanceToPay__c, Item_Type__c,
                                  Status__c, Invoice__r.Invoice_Due_Date__c, VAT_Amount__c
                                  FROM Invoice_Item__c 
                                  LIMIT 1];
        
        Test.startTest();
        CreateDebitMemoFromInvoiceController.InvoiceLineItemWrapper wrapper = 
            new CreateDebitMemoFromInvoiceController.InvoiceLineItemWrapper(invItem);
        Test.stopTest();
        
        // Verify wrapper values
        System.assertEquals(invItem.Id, wrapper.invoiceItemId, 'Invoice Item Id should match');
        System.assertEquals(invItem.Name, wrapper.invoiceItemName, 'Invoice Item Name should match');
        System.assertEquals(invItem.BalanceToPay__c, wrapper.dueAmount, 'Due Amount should match');
        System.assertEquals(invItem.Status__c, wrapper.status, 'Status should match');
        System.assertEquals(invItem.Invoice__r.Name, wrapper.invoiceName, 'Invoice Name should match');
        System.assertEquals(invItem.Item_Type__c, wrapper.itemType, 'Item Type should match');
        System.assertEquals(invItem.Description__c, wrapper.description, 'Description should match');
    }

    @IsTest
    static void testGetInvoicesByCustomerUnit() {
        // Get an existing Customer Unit that has invoices
        Id existingCustomerUnitId = [
            SELECT Customer_Unit__c 
            FROM Invoice__c 
            WHERE Customer_Unit__c != null 
            LIMIT 1
        ].Customer_Unit__c;

        // Call the method
        List<Map<String, String>> result = CreateDebitMemoFromInvoiceController.getInvoicesByCustomerUnit(existingCustomerUnitId);

        // Assert that results are returned
        System.assertNotEquals(0, result.size(), 'Expected some invoices to be returned for the existing Customer Unit.');
        System.assertNotEquals(null, result[0].get('label'), 'Invoice label should not be null.');
        System.assertNotEquals(null, result[0].get('value'), 'Invoice value should not be null.');
    }
}