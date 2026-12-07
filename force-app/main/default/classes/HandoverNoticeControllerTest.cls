@isTest
public class HandoverNoticeControllerTest {
	@testSetup
    static void setupTestData() {
        // Create a Project record
        Lead lead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        // Create a Customer_Unit__c record linked to the Project
       List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
    }
    
    @isTest
    static void testGenerateHandoverNoticeCU() {
        // Retrieve the test Customer_Unit__c record
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Mock CreateDrawloopDoc class if needed (ensure it does not perform actual document generation in test context)
        Test.startTest();
        String result = HandoverNoticeController.generateHandoverNoticeCU(cu.Id);
        Test.stopTest();
        
        // Validate the result
        System.assertEquals('success', result, 'Handover Notice generation should return success');
    }
    
    @isTest
    static void testGenerateHandoverNoticeCU_Exception() {
        Test.startTest();
    String result;
    try {
        result = HandoverNoticeController.generateHandoverNoticeCU(null);
    } catch (AuraHandledException e) {
        System.assert(e.getMessage() != null, 'Exception message should not be null');
        return;
    }
    Test.stopTest();
    
    }
}