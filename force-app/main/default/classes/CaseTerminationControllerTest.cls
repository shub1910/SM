@isTest
public class CaseTerminationControllerTest {
	@testSetup
    static void setupTestData() {
        Lead lead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);

        // Create test Calling List
        Calling_List__c callingList = new Calling_List__c();
        insert callingList;

        // Create test Case
		Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = csuList[0].Id,
            Calling_List__c = callingList.Id,
            Sales_Booking__c = sbList[0].Id,
            Status = 'Terminated'
        );
        insert testCase;
    }

    @isTest
    static void testUpdateCaseRemarks() {
        // Retrieve the test case
        Case testCase = [SELECT Id, Existing_Customer_Unit__c, Calling_List__c, Sales_Booking__c 
                         FROM Case LIMIT 1];
        
        Test.startTest();
        
        // Call the method
        CaseTerminationController.updateCaseRemarks(testCase.Id, 'Case Closed');
        
        Test.stopTest();
        
        // Verify the case status and remarks
        testCase = [SELECT Id, Status, Calling_List__c, Sales_Booking__c, Existing_Customer_Unit__c, Termination_Remarks__c FROM Case WHERE Id = :testCase.Id];
        System.assertEquals('Terminated', testCase.Status, 'Case status should be updated to Terminated');
        System.assertEquals('Case Closed', testCase.Termination_Remarks__c, 'Remarks should be updated');

        // Verify the Customer Unit update
        if (testCase.Existing_Customer_Unit__c != null) {
            Customer_Unit__c customerUnit = [SELECT Id, Status__c FROM Customer_Unit__c WHERE Id = :testCase.Existing_Customer_Unit__c];
            System.assertEquals('Terminated', customerUnit.Status__c, 'Customer Unit status should be updated');
        }

        // Verify Calling List update
        if (testCase.Calling_List__c != null) {
            Calling_List__c callingList = [SELECT Id, Call_Outcome__c FROM Calling_List__c WHERE Id = :testCase.Calling_List__c];
            System.assertEquals('Terminated', callingList.Call_Outcome__c, 'Calling List outcome should be updated');
        }

        // Verify Sales Booking update
        if (testCase.Sales_Booking__c != null) {
            Sales_Booking__c salesBooking = [SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id = :testCase.Sales_Booking__c];
            System.assertEquals('Terminated', salesBooking.Deal_Status__c, 'Sales Booking deal status should be updated');
        }
    }
}