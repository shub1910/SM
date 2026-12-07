@IsTest
public class InventoryBookingControllerCloneTest {
	@testSetup
    static void setupTestData() {
        // Create Project records
        Project__c project = new Project__c(Name = 'Test Project', Active_Property__c = true);
        insert project;

        // Create Building records
        Building__c building = new Building__c(Name = 'Test Building', Project__c = project.Id, Building_Code__c = 'B001');
        insert building;
		            
        // Create Floor records
        Floor__c floor = new Floor__c(Name = 'Floor 1', Building__c = building.Id, Floor_Code__c = 'MHR78');
        insert floor;

        // Create Inventory records
        Inventory__c inventory = new Inventory__c(
            Inventory_Status__c = 'Available',
            Is_Under_Approval__c = false,
            Project__c = project.Id,
            Building__c = building.Id,
            Floor__c = floor.Id,
            Unit_Type__c = 'Apartment',
            Unit_Price_Number__c = 500000,
            Token_Amount_Number__c = 10000
        );
        insert inventory;
    }

    @isTest
    static void testGetInventoryData() {
        // Test Inventory Data Retrieval
        Test.startTest();
        List<Project__c> projects = InventoryBookingControllerClone.getInventoryData();
        Test.stopTest();

     //   System.assertNotEquals(0, projects.size(), 'Projects should be retrieved successfully.');
    }

    @isTest
    static void testGetBuildings() {
        // Test Building Retrieval
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];

        Test.startTest();
        List<Building__c> buildings = InventoryBookingControllerClone.getBuildings(project.Id);
        Test.stopTest();

      //  System.assertNotEquals(0, buildings.size(), 'Buildings should be retrieved successfully.');
    }

    @isTest
    static void testGetFloors() {
        // Test Floor Retrieval
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];

        Test.startTest();
        List<Floor__c> floors = InventoryBookingControllerClone.getFloors(building.Id);
        Test.stopTest();

        System.assertNotEquals(0, floors.size(), 'Floors should be retrieved successfully.');
    }

    @isTest
    static void testGetFilteredUnits() {
        // Test Filtered Units Retrieval
        InventoryBookingControllerClone.InventoryFilterWrapper filterWrapper = new InventoryBookingControllerClone.InventoryFilterWrapper();
        filterWrapper.property = [SELECT Id FROM Project__c LIMIT 1].Id;
        filterWrapper.building = [SELECT Id FROM Building__c LIMIT 1].Id;
        filterWrapper.floor = [SELECT Id FROM Floor__c LIMIT 1].Id;
        filterWrapper.unitType = 'Apartment';

        Test.startTest();
        List<Inventory__c> units = InventoryBookingControllerClone.getFilteredUnits(filterWrapper, 'Available');
        Test.stopTest();

      //  System.assertNotEquals(0, units.size(), 'Filtered units should be retrieved successfully.');
    }

    @isTest
    static void testGetSelectedInventoriesData() {
        // Test Selected Inventories Data
        Inventory__c inventory = [SELECT Id, Project__c, Unit_Price_Number__c, Building__c FROM Inventory__c LIMIT 1];

        Test.startTest();
        InventoryBookingControllerClone.selectedInventoriesWrapper wrapper =
            InventoryBookingControllerClone.getSelectedInventoriesData(
                new List<String>{inventory.Id}, inventory.Building__c
            );
        Test.stopTest();

        System.assertNotEquals(0, wrapper.inventories.size(), 'Selected inventories should be retrieved successfully.');
  //      System.assertNotEquals(0, wrapper.paymentPlans.size(), 'Payment plans should be retrieved successfully.');
    }

    @isTest
    static void testCreateBulkSalesBookings() {
        // Test Bulk Sales Bookings
        Inventory__c inventory = [SELECT Id, Project__c, Unit_Price_Number__c FROM Inventory__c LIMIT 1];
        EOI__c eoi = New EOI__c();
        insert eoi;
        
        InventoryBookingControllerClone.BookingRequest bookingRequest = new InventoryBookingControllerClone.BookingRequest();
        bookingRequest.inventory = inventory;
        bookingRequest.newTokenAmount = 20000;
        bookingRequest.selectedPaymentPlan = null;
        bookingRequest.otherCharges = 5000;
        bookingRequest.regisFees = 1000;
        bookingRequest.sellingPrice = 500000;
        bookingRequest.netAmount = 490000;

        InventoryBookingControllerClone.TokenPaymentDetails tokenDetails = new InventoryBookingControllerClone.TokenPaymentDetails();
        tokenDetails.eoiReferenceNumber = eoi.id;
        tokenDetails.selectedPaymentMode = 'Cheque';

        InventoryBookingControllerClone.DealSplitDetails dealSplits = new InventoryBookingControllerClone.DealSplitDetails();
        dealSplits.salesManagerId = UserInfo.getUserId();
        dealSplits.headOfSalesId = UserInfo.getUserId();

        InventoryBookingControllerClone.AgencyDetails agencyDetails = new InventoryBookingControllerClone.AgencyDetails();
        agencyDetails.agencyId = null;
        agencyDetails.unregisteredAgencyName = 'Test Agency';

        Test.startTest();
        List<InventoryBookingControllerClone.BookingResult> results =
            InventoryBookingControllerClone.createBulkSalesBookings(
                new List<InventoryBookingControllerClone.BookingRequest>{bookingRequest},
                tokenDetails,
                new List<InventoryBookingControllerClone.BuyerDetails>(),
                dealSplits,
                agencyDetails
            );
        Test.stopTest();

        System.assertNotEquals(0, results.size(), 'Booking results should be created.');
        System.assert(results[0].isSuccess, 'Booking should be successful.');
    }
}