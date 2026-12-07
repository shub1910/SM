@isTest
public class HideInventoryCreationTest {
    @TestSetup
    static void setupTestData() {
        // Create Business Hours
       Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
        
        // Create Inventory
        Inventory__c inventory = new Inventory__c(
            Project__c = proj.Id
        );
        insert inventory;
        
        // Create Sales Booking
        Sales_Booking__c booking = new Sales_Booking__c(
        );
        insert booking;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            Inventory__c = inventory.Id
        );
        insert customerUnit;
    }
    
    @isTest
    static void testCreateHideInventory() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create request
        HideInventoryCreation.HideInventoryRequest request = new HideInventoryCreation.HideInventoryRequest();
        request.salesBookingId = booking.Id;
        request.minutesToAdd = 60;
        request.reasonToHide = 'Finance Rejected';
        
        Test.startTest();
        HideInventoryCreation.createHideInventories(new List<HideInventoryCreation.HideInventoryRequest>{request});
        Test.stopTest();
        
        // Verify results
        List<Hide_Inventory__c> hideInventories = [
            SELECT Id, Reason_for_Hiding__c, User__c 
            FROM Hide_Inventory__c
        ];
        System.assertEquals(1, hideInventories.size(), 'Should create one hide inventory record');
        System.assertEquals('Finance Rejected', hideInventories[0].Reason_for_Hiding__c, 'Reason should match');
        System.assertEquals(UserInfo.getUserId(), hideInventories[0].User__c, 'User should match current user');
    }
    
    @isTest
    static void testUpdateExistingHideInventory() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        // Create initial hide inventory
        Hide_Inventory__c initialHide = new Hide_Inventory__c(
            Inventory__c = inventory.Id,
            User__c = UserInfo.getUserId(),
            Reason_for_Hiding__c = 'Finance Rejected',
            Due_Date__c = System.now()
        );
        insert initialHide;
        
        // Create request
        HideInventoryCreation.HideInventoryRequest request = new HideInventoryCreation.HideInventoryRequest();
        request.salesBookingId = booking.Id;
        request.minutesToAdd = 120;
        request.reasonToHide = 'Finance Rejected';
        
        Test.startTest();
        HideInventoryCreation.createHideInventories(new List<HideInventoryCreation.HideInventoryRequest>{request});
        Test.stopTest();
        
        // Verify results
        List<Hide_Inventory__c> hideInventories = [
            SELECT Id, Reason_for_Hiding__c 
            FROM Hide_Inventory__c
        ];
        System.assertEquals(1, hideInventories.size(), 'Should still have one record');
        System.assertEquals('Finance Rejected', hideInventories[0].Reason_for_Hiding__c, 'Reason should be updated');
    }
    
    @isTest
    static void testMultipleRequests() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create multiple requests
        List<HideInventoryCreation.HideInventoryRequest> requests = new List<HideInventoryCreation.HideInventoryRequest>();
        
        HideInventoryCreation.HideInventoryRequest request1 = new HideInventoryCreation.HideInventoryRequest();
        request1.salesBookingId = booking.Id;
        request1.minutesToAdd = 60;
        request1.reasonToHide = 'Finance Rejected';
        requests.add(request1);
        
        HideInventoryCreation.HideInventoryRequest request2 = new HideInventoryCreation.HideInventoryRequest();
        request2.salesBookingId = booking.Id;
        request2.minutesToAdd = 120;
        request2.reasonToHide = 'Finance Rejected';
        requests.add(request2);
        
        Test.startTest();
        HideInventoryCreation.createHideInventories(requests);
        Test.stopTest();
        
        // Verify results
        List<Hide_Inventory__c> hideInventories = [
            SELECT Id 
            FROM Hide_Inventory__c
        ];
        // Should still create only one record per inventory since we're upserting
        System.assertEquals(1, hideInventories.size(), 'Should have one hide inventory record');
    }
    
    @isTest
    static void testBusinessHoursCalculation() {
        // Get test data
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create request
        HideInventoryCreation.HideInventoryRequest request = new HideInventoryCreation.HideInventoryRequest();
        request.salesBookingId = booking.Id;
        request.minutesToAdd = 60;
        request.reasonToHide = 'Finance Rejected';
        
        Test.startTest();
        HideInventoryCreation.createHideInventories(new List<HideInventoryCreation.HideInventoryRequest>{request});
        Test.stopTest();
        
        // Verify results
        Hide_Inventory__c hideInventory = [
            SELECT Id, Due_Date__c 
            FROM Hide_Inventory__c 
            LIMIT 1
        ];
        System.assertNotEquals(null, hideInventory.Due_Date__c, 'Due date should be set');
        System.assert(hideInventory.Due_Date__c > System.now(), 'Due date should be in the future');
    }

}