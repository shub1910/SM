@isTest
public class PDCStatusBatchTest {
    
    @testSetup
    static void setupData() {
        // Create Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id);
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;
        
        // Create PDC__c record
        PDC__c pdc = new PDC__c(
            Customer_Unit__c = cu.Id,
            Inventory_Cheque_Status__c = 'Collected'
        );
        insert pdc;
    }
       
    @isTest
    static void testPDCStatusBatch() {
        PDC__c pdc = [SELECT Id, Inventory_cheque_status__c, Hold_till_date__c FROM PDC__c LIMIT 1];
        
        pdc.Hold_till_date__c = system.Today().addDays(-2);
        pdc.Inventory_cheque_status__c = 'Hold';
        pdc.Bank_Name__c = 'test';
        update pdc;
        
        Test.startTest();
        PDCStatusBatch batch = new PDCStatusBatch();
        Id batchId = Database.executeBatch(batch, 1);
        Test.stopTest(); 
        
        System.assertNotEquals(null, batchId, 'Batch should be Executed');
    }
    
    @isTest
    static void testPDCStatusBatchExecution() {
        PDC__c pdc = [SELECT Id, Inventory_cheque_status__c, Hold_till_date__c FROM PDC__c LIMIT 1];
        
        pdc.Hold_till_date__c = system.Today().addDays(-2);
        pdc.Inventory_cheque_status__c = 'Hold';
        pdc.Bank_Name__c = 'test';
        update pdc;
        
        PDCStatusBatch.testHistories = new List<PDCStatusBatch.PDC_Hist>{
            new PDCStatusBatch.PDC_Hist('Inventory_cheque_status__c', 'Collected', 'Hold')
        };
            
		Test.startTest();
        PDCStatusBatch batch = new PDCStatusBatch();
        batch.execute(null, new List<PDC__c>{pdc});
        Test.stopTest();
        
        PDC__c updatedPdc = [SELECT Id, Inventory_cheque_status__c, Hold_till_date__c FROM PDC__c WHERE Id =: pdc.Id];
        System.assertEquals('Collected', updatedPdc.Inventory_cheque_status__c,'Expected PDC record to revert status to Collected');
        System.assertEquals(null, updatedPdc.Hold_till_date__c,'Expected PDC record Hold_till_date__c should be Null');
    }
}