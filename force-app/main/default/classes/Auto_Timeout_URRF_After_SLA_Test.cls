@isTest
public class Auto_Timeout_URRF_After_SLA_Test {
    @testSetup
    static void setupTestData() {
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        
        
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, false);
        sbList[0].URRF_Signed__c = false;
        sbList[0].URRF_Generated__c = true;
        sbList[0].URRF_Generation_Date__c = Datetime.now().addMinutes(-30);
        sbList[0].Due_Date_For_URRF_sign__c = Date.today().addDays(-2);
        sbList[0].URRF_Sent_For_Sign_Date__c = dateTime.now().addDays(-30);
        insert sbList;
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        invenList[0].User__c=UserInfo.getUserId();
        insert invenList;
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
    }

    @isTest
    static void testBatchExecution() {
        Test.startTest();
        AutoTimeoutURRF_Scheduler scheduler = new AutoTimeoutURRF_Scheduler();
        String jobId = System.schedule('Test AutoTimeoutURRF Job', '0 0 2 * * ?', scheduler);
        Test.stopTest();
    }

	@isTest
    static void testBatchCall() {
        List<Sales_Booking__c> salesbookingList = [SELECT Id, Name, Deal_Status__c, SPA_Status__c, URRF_Signed__c, URRF_Generated__c, URRF_Generation_Date__c, Due_Date_For_URRF_sign__c FROM Sales_Booking__c];
        Test.startTest();
			Auto_Timeout_URRF_After_SLA batch = new Auto_Timeout_URRF_After_SLA();
        	Database.executebatch(batch, 10);
        Test.stopTest();
    }
}