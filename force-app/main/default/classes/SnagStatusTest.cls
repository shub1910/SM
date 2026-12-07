@isTest
public class SnagStatusTest {
    
    @isTest static void testCaptureSnagStatus() {
        
        List<Account> accounts = TestDataFactoryClass.CreateAccountRecord(1, true);
        Account testAccount = accounts[0];
        
        List<Project__c> projects = TestDataFactoryClass.createProjectRecord(1, true);
        Project__c testProject = projects[0];
        
        List<Building__c> buildings = TestDataFactoryClass.createBuildingRecord(1, testProject.Id, true);
        Building__c testBuilding = buildings[0];
        
        List<Inventory__c> inventories = TestDataFactoryClass.createInventoryRecords(1, testProject.Id, testBuilding.Id, true);
        Inventory__c testInventory = inventories[0];

		List<Sales_Booking__c> sb = TestDataFactoryClass.createSalesBookingRecord(null, testAccount.Id, testProject.Id, 1, true);
        Sales_Booking__c testSalesBooking = sb[0];
        
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();//= TestDataFactoryClass.createUnitRecord(testAccount.Id, testProject.Id, testBuilding.Id, testInventory.Id, testSalesBooking.Id, 1, true);
        for (Integer i=0; i <= 1 ; i++) {
            Customer_Unit__c unit = new Customer_Unit__c();
            unit.Name = 'test unit';
            unit.Account__c = testAccount.Id;
            unit.Building__c = testBuilding.Id;
            unit.Project__c = testProject.Id;
            unit.Inventory__c = testInventory.Id;
            unit.Sales_Booking__c = testSalesBooking.Id;
            customerUnits.add(unit);
        }
        Insert customerUnits;
        Customer_Unit__c testCustomerUnit = customerUnits[0];
        System.debug('thedebug: testCustomerUnit: '+testCustomerUnit);
        
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestUri = '/services/apexrest/UnitInspection/';
        req.httpMethod = 'POST';
        
        req.addParameter('OnsiteHODate', '2024-06-01');
        req.addParameter('ViewingStat', 'Scheduled');
        req.addParameter('RevCompDate', '2024-07-01');
        req.addParameter('ThirdViewDate', '2024-08-01');
        req.addParameter('UnitName', testCustomerUnit.Name);
        req.addParameter('SnagStat', 'Open');
        req.addParameter('SnagCompletionTargetDate', '2024-09-01');
        req.addParameter('TotalSnags', '10');
        req.addParameter('OpenSnags', '5');
        req.addParameter('ClosedSnags', '5');
        req.addParameter('VerifiedSnags', '3');
        req.addParameter('FirstViewingDate', '2024-05-01');
        req.addParameter('SecondViewingDate', '2024-06-01');
        req.addParameter('ThirdViewingDate', '2024-07-01');
        req.addParameter('HE1', 'Executive 1');
        req.addParameter('HE2', 'Executive 2');
        req.addParameter('HE3', 'Executive 3');
        req.addParameter('Remarks', 'Some remarks');
        req.addParameter('ResubTrgetDate', '2024-10-01');
        req.addParameter('ActlCompDate', '2024-11-01');
        req.addParameter('RRFId', 'RRF12345');
        
        RestContext.request = req;
        RestContext.response = res;
        
        
        SnagStatus.CaptureSnagStatus(
            '2024-06-01', 'Scheduled', '2024-07-01', '2024-08-01', 
            testCustomerUnit.Name, 'Open', '2024-09-01', 
            10, 5, 5, '3', '2024-05-01',
            '2024-06-01', '2024-07-01', 'Executive 1', 'Executive 2', 'Executive 3', 
            'Some remarks', '2024-10-01', '2024-11-01', 'RRF12345'
        );
        
        
        //ResponseWrapper responseWrapper = (ResponseWrapper)JSON.deserialize(RestContext.response.responseBody.toString(), ResponseWrapper.class);
        //System.assertEquals('Snag Details Updated Successfully', ResponseWrapper.status);
        //System.assertEquals('200', ResponseWrapper.statusCode);
        
       
        Customer_Unit__c updatedUnit = [SELECT Snag_Received__c, Snags_Completed__c, Snag_Status__c, Total_Snags__c, Total_Snags_Open__c, Total_Snags_Closed__c, Handover_Executive_1__c, Handover_Executive_2__c, Revised_Snag_Completion_Date__c, First_Viewing_Date__c, Second_Viewing_Date__c, Third_Unit_Viewing_Date__c, Snag_Completion_Date__c, Actual_Snag_Completion_Date__c, Snag_Remarks__c FROM Customer_Unit__c WHERE Id = :testCustomerUnit.Id];
        
        // System.assertEquals(true, updatedUnit.Snag_Received__c);
        System.assertEquals(false, updatedUnit.Snags_Completed__c);
        System.assertEquals('Open', updatedUnit.Snag_Status__c);
        System.assertEquals(10, updatedUnit.Total_Snags__c);
        System.assertEquals(5, updatedUnit.Total_Snags_Open__c);
        System.assertEquals(5, updatedUnit.Total_Snags_Closed__c);
        System.assertEquals('Executive 1', updatedUnit.Handover_Executive_1__c);
        System.assertEquals('Executive 2', updatedUnit.Handover_Executive_2__c);
        System.assertEquals(Date.valueOf('2024-07-01'), updatedUnit.Revised_Snag_Completion_Date__c);
        System.assertEquals(Date.valueOf('2024-05-01'), updatedUnit.First_Viewing_Date__c);
        System.assertEquals(Date.valueOf('2024-06-01'), updatedUnit.Second_Viewing_Date__c);
        System.assertEquals(Date.valueOf('2024-08-01'), updatedUnit.Third_Unit_Viewing_Date__c);
        System.assertEquals(Date.valueOf('2024-09-01'), updatedUnit.Snag_Completion_Date__c);
        System.assertEquals(Date.valueOf('2024-11-01'), updatedUnit.Actual_Snag_Completion_Date__c);
        System.assertEquals('Some remarks', updatedUnit.Snag_Remarks__c);
    }
}