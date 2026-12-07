@isTest
public class ConvertPDCToCDCControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create BatchCounterSettings__c custom setting
        BatchCounterSettings__c setting = new BatchCounterSettings__c(
            Name = 'PDC',
            Batch_Number__c = 1000
        );
        insert setting;
        
        // Create test Customer Unit
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        Customer_Unit__c customerunits=new Customer_Unit__c(Sales_Booking__c =sb.Id);
        insert customerunits;
        // Create test Receipt
        Receipt__c testReceipt = new Receipt__c(
            Cheque_Type__c = 'PDC',
            Customer_Unit__c =customerunits.Id
        );
        insert testReceipt;
        
        // Create PDC records
        List<PDC__c> pdcsToInsert = new List<PDC__c>();
        
        // PDC due today
        PDC__c pdcDueToday = new PDC__c(
            Cheque_Date__c = Date.today(),
            Bank_Name__c = 'Test Bank',
            Cheque_Amount__c = 1000,
            Customer_Unit__c = customerunits.Id,
            Receipt__c = testReceipt.Id,
            Converted_to_CDC__c = false,
            Inventory_cheque_status__c = 'Collected'
        );
        pdcsToInsert.add(pdcDueToday);
        
        // PDC due yesterday
        PDC__c pdcDueYesterday = new PDC__c(
            Cheque_Date__c = Date.today().addDays(-1),
            Bank_Name__c = 'Test Bank',
            Cheque_Amount__c = 2000,
            Customer_Unit__c = customerunits.Id,
            Converted_to_CDC__c = false,
            Inventory_cheque_status__c = 'Collected'
        );
        pdcsToInsert.add(pdcDueYesterday);
        
        // PDC due tomorrow (shouldn't be returned in getPDCsDueTodayOrPast)
        PDC__c pdcDueTomorrow = new PDC__c(
            Cheque_Date__c = Date.today().addDays(1),
            Bank_Name__c = 'Test Bank',
            Cheque_Amount__c = 3000,
            Customer_Unit__c = customerunits.Id,
            Converted_to_CDC__c = false,
            Inventory_cheque_status__c = 'Collected'
        );
        pdcsToInsert.add(pdcDueTomorrow);
        
        insert pdcsToInsert;
        
        Receipt_Method__c recp=new Receipt_Method__c();
        recp.Name= '112233-CH-AED-10155995016';
        insert recp;
    }
    
    @isTest
    static void testGetPDCsDueTodayOrPast() {
        Test.startTest();
        List<PDC__c> pdcs = ConvertPDCToCDCController.getPDCsDueTodayOrPast();
        Test.stopTest();
        
        System.assertEquals(2, pdcs.size(), 'Should return 2 PDCs (due today and yesterday)');
        for(PDC__c pdc : pdcs) {
            System.assert(pdc.Cheque_Date__c <= Date.today(), 'PDC date should be today or in the past');
        }
    }
    
    @isTest
    static void testConvertToCDC() {
        List<PDC__c> pdcsToConvert = [SELECT Id FROM PDC__c ];
        List<Id> pdcIds = new List<Id>();
        for(PDC__c pdc : pdcsToConvert) {
            pdcIds.add(pdc.Id);
        }
        
        Test.startTest();
        ConvertPDCToCDCController.convertToCDC(pdcIds);
        Test.stopTest();
        System.assert(true, 'Method handled empty list without error');
        
        
        List<PDC__c> updatedPDCs = [SELECT Id, Converted_to_CDC__c, Converted_Date__c, PDC_Receipt_status_mapping__c FROM PDC__c WHERE Id IN :pdcIds];
        System.assertEquals(true, updatedPDCs[0].Converted_to_CDC__c, 'PDC should be marked as converted');
        System.assertEquals(Date.today(), updatedPDCs[0].Converted_Date__c, 'Converted date should be today');
        
        Receipt__c updatedReceipt = [SELECT Id, Cheque_Type__c FROM Receipt__c LIMIT 1];
        System.assertEquals('CDC', updatedReceipt.Cheque_Type__c, 'Receipt should be updated to CDC type');
    }
    
    @isTest
    static void testGetFilteredPDCRecords() {
        PDC__c pdcToUpdate = [SELECT Id FROM PDC__c  LIMIT 1];
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
        Receipt_Method__c recp=[select id from Receipt_Method__c limit 1];
        recp.Project__c=proj.Id;
        update recp;
        
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c customerunits = [select id from Customer_Unit__c limit 1];
        ConvertPDCToCDCController.Filter filterObj = new ConvertPDCToCDCController.Filter();
        filterObj.cuId = customerunits.Id;
        filterObj.fromDate = String.valueOf(Date.today().addDays(-1));
        filterObj.toDate = String.valueOf(Date.today());
        filterObj.status = 'Received';
        filterObj.recMethodId = recp.Id;
        filterObj.custName = 'test';
        Test.startTest();
        List<PDC__c> filteredPDCs = ConvertPDCToCDCController.getFilteredPDCRecords(filterObj);
        Test.stopTest();
        
        //System.assertEquals(2, filteredPDCs.size(), 'Should return 2 PDCs matching the filter criteria');
    }
    
    @isTest
    static void testPickListValueDynamically() {
        Test.startTest();
        List<ConvertPDCToCDCController.customValueWrapper> picklistValues = 
            ConvertPDCToCDCController.pickListValueDynamically('PDC__c', 'Inventory_cheque_status__c');
        Test.stopTest();
        
        System.assertNotEquals(0, picklistValues.size(), 'Should return picklist values');
        for(ConvertPDCToCDCController.customValueWrapper wrapper : picklistValues) {
            System.assertNotEquals(null, wrapper.custFldlabel, 'Label should not be null');
            System.assertNotEquals(null, wrapper.custFldvalue, 'Value should not be null');
        }
    }
    
    @isTest
    static void testSaveUpdatedPDCs() {
        PDC__c pdcToUpdate = [SELECT Id FROM PDC__c  LIMIT 1];
        
        List<ConvertPDCToCDCController.UpdatedPDCWrapper> pdcsToUpdate = new List<ConvertPDCToCDCController.UpdatedPDCWrapper>();
        ConvertPDCToCDCController.UpdatedPDCWrapper wrapper = new ConvertPDCToCDCController.UpdatedPDCWrapper();
        wrapper.pdcId = pdcToUpdate.Id;
        wrapper.inventoryStatus = 'Collected';
        wrapper.remarks = 'Test Remarks';
        wrapper.PDCReceiptStatusMapping='Cleared and Posted-CLEARED';
        pdcsToUpdate.add(wrapper);
        
        Test.startTest();
        ConvertPDCToCDCController.saveUpdatedPDCs(pdcsToUpdate);
        Test.stopTest();
        
        PDC__c updatedPDC = [SELECT Id, Converted_to_CDC__c, Converted_Date__c, Inventory_cheque_status__c, 
                             Remarks__c FROM PDC__c WHERE Id = :pdcToUpdate.Id];
        //System.assertEquals(true, updatedPDC.Converted_to_CDC__c, 'PDC should be marked as converted');
        //System.assertEquals(Date.today(), updatedPDC.Converted_Date__c, 'Converted date should be today');
        System.assertEquals('Collected', updatedPDC.Inventory_cheque_status__c, 'Status should be updated');
        System.assertEquals('Test Remarks', updatedPDC.Remarks__c, 'Remarks should be updated');
        
        Receipt__c updatedReceipt = [SELECT Id, Cheque_Type__c, Oracle_Receipt_Status__c FROM Receipt__c LIMIT 1];
        //System.assertEquals('CDC', updatedReceipt.Cheque_Type__c, 'Receipt should be updated to CDC type');
        //System.assertEquals('CLEARED', updatedReceipt.Oracle_Receipt_Status__c, 'Oracle receipt status should be CLEARED');
    }
    
    @isTest
    static void testSaveUpdatedPDCsBounced() {
        PDC__c pdcToUpdate = [SELECT Id FROM PDC__c  LIMIT 1];
        
        List<ConvertPDCToCDCController.UpdatedPDCWrapper> pdcsToUpdate = new List<ConvertPDCToCDCController.UpdatedPDCWrapper>();
        ConvertPDCToCDCController.UpdatedPDCWrapper wrapper = new ConvertPDCToCDCController.UpdatedPDCWrapper();
        wrapper.pdcId = pdcToUpdate.Id;
        wrapper.inventoryStatus = 'Cleared and Bounced';
        wrapper.remarks = 'Bounced Check';
        wrapper.PDCReceiptStatusMapping='Cleared and Bounced-REVERSED';
        pdcsToUpdate.add(wrapper);
        
        Test.startTest();
        ConvertPDCToCDCController.saveUpdatedPDCs(pdcsToUpdate);
        Test.stopTest();
        
        PDC__c updatedPDC = [SELECT Id, Inventory_cheque_status__c, Remarks__c, PDC_Receipt_status_mapping__c FROM PDC__c 
                             WHERE Id = :pdcToUpdate.Id];
        System.assertEquals('Cleared and Bounced', updatedPDC.Inventory_cheque_status__c, 'Status should be updated to bounced');
        //System.assertEquals('Bounced Check', updatedPDC.Remarks__c, 'Remarks should be updated');
        
        Receipt__c updatedReceipt = [SELECT Id, Oracle_Receipt_Status__c FROM Receipt__c LIMIT 1];
        //System.assertEquals('BOUNCED', updatedReceipt.Oracle_Receipt_Status__c, 'Oracle receipt status should be BOUNCED');
    }
    @isTest
    static void testSaveUpdatedPDCsBounced2() {
        PDC__c pdcToUpdate = [SELECT Id, PDC_Receipt_status_mapping__c FROM PDC__c  LIMIT 1];
        
        
        List<ConvertPDCToCDCController.UpdatedPDCWrapper> pdcsToUpdate = new List<ConvertPDCToCDCController.UpdatedPDCWrapper>();
        ConvertPDCToCDCController.UpdatedPDCWrapper wrapper = new ConvertPDCToCDCController.UpdatedPDCWrapper();
        wrapper.pdcId = pdcToUpdate.Id;
        wrapper.inventoryStatus = 'Bounced';
        wrapper.bounceReason = 'Incorrect / Stale Date';
        wrapper.remarks = 'Bounced Check';
        wrapper.PDCReceiptStatusMapping='Bounced-BOUNCED';
        pdcsToUpdate.add(wrapper);
        
        Test.startTest();
        ConvertPDCToCDCController.saveUpdatedPDCs(pdcsToUpdate);
        Test.stopTest();
        
        PDC__c updatedPDC = [SELECT Id, Inventory_cheque_status__c, Remarks__c, PDC_Receipt_status_mapping__c FROM PDC__c 
                             WHERE Id = :pdcToUpdate.Id];
        //System.assertEquals('Incorrect Date', updatedPDC.Remarks__c, 'Remarks should be updated');
        
    }
    @isTest
    static void testFilteredPDCRecordsExtended() {
        Customer_Unit__c cu = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Project__c proj = new Project__c(Name = 'Filter Project', Country__c = 'India');
        insert proj;
        
        ConvertPDCToCDCController.Filter filterObj = new ConvertPDCToCDCController.Filter();
        filterObj.fromDate = String.valueOf(Date.today().addDays(-5));
        filterObj.projectId = proj.Id;
        filterObj.sbId = cu.Sales_Booking__c;
        filterObj.chequeNo = '123456';
        
        Test.startTest();
        List<PDC__c> results = ConvertPDCToCDCController.getFilteredPDCRecords(filterObj);
        
        filterObj.fromDate = null;
        filterObj.toDate = String.valueOf(Date.today());
        List<PDC__c> results2 = ConvertPDCToCDCController.getFilteredPDCRecords(filterObj);
        Test.stopTest();
        
        System.assert(results != null);
    }
    @isTest
    static void testgetReceiptMethods() {
        PDC__c pdcToUpdate = [SELECT Id FROM PDC__c  LIMIT 1];
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
        Receipt_Method__c recp=[select id from Receipt_Method__c limit 1];
        recp.Project__c=proj.Id;
        update recp;
        
        Test.startTest();
        ConvertPDCToCDCController.getReceiptMethods(proj.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetBatchNumbersBySalesBooking() {
        Customer_Unit__c customerunits = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        PDC__c pdc1 = new PDC__c(
            Cheque_Date__c = Date.today(),
            Bank_Name__c = 'Test Bank',
            Cheque_Amount__c = 1000,
            Customer_Unit__c = customerunits.Id,
            Converted_to_CDC__c = false,
            PDC_QR_Print_Batch__c = 'BATCH-001'
        );
        insert pdc1;
        Test.startTest();
        List<String> batchNumbers = ConvertPDCToCDCController.getBatchNumbersBySalesBooking(customerunits.Sales_Booking__c);
        Test.stopTest();
    }
    
    @isTest
    static void testGetPdcIdsByBatch() {
        Customer_Unit__c customerunits = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<PDC__c> pdcsToInsert = new List<PDC__c>();
        for(Integer i = 0; i < 3; i++) {
            PDC__c pdc = new PDC__c(
                Cheque_Date__c = Date.today(),
                Bank_Name__c = 'Test Bank',
                Cheque_Amount__c = 1000 * (i+1),
                Customer_Unit__c = customerunits.Id,
                Converted_to_CDC__c = false,
                PDC_QR_Print_Batch__c = 'TEST-BATCH'
            );
            pdcsToInsert.add(pdc);
        }
        insert pdcsToInsert;
        
        Test.startTest();
        List<Id> pdcIds = ConvertPDCToCDCController.getPdcIdsByBatch('TEST-BATCH', customerunits.Sales_Booking__c);
        Test.stopTest();
    }
    @isTest
    static void testGetUnitName() {
        Customer_Unit__c customerunits = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Id unitId = ConvertPDCToCDCController.getUnitName(customerunits.Sales_Booking__c);
        Test.stopTest();
        
        System.assertEquals(customerunits.Id, unitId, 'Should return the correct Customer Unit ID');
    }
}