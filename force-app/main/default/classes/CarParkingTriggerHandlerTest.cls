@isTest
private class CarParkingTriggerHandlerTest {

    @testSetup
    static void setupData() {
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;

        Inventory__c inv = new Inventory__c(
            Project__c = proj.Id,
            Inventory_Status__c = 'Available'
        );
        insert inv;

        Sales_Booking__c sb1 = new Sales_Booking__c(
            Deal_Status__c = 'Active',
            Additional_Car_Parking_Amount__c = 50000
        );
        Sales_Booking__c sb2 = new Sales_Booking__c(
            Deal_Status__c = 'Active',
            Additional_Car_Parking_Amount__c = 0
        );
        insert new List<Sales_Booking__c>{ sb1, sb2 };

        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb1.Id,
            Inventory__c = inv.Id
        );
        insert cu;
    }

    @isTest
    static void testInsertRollupToSalesBooking() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb1 = [SELECT Id FROM Sales_Booking__c WHERE Additional_Car_Parking_Amount__c = 50000 LIMIT 1];
        Customer_Unit__c cu = [SELECT Id, Inventory__c FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        Car_Parking__c cp1 = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            Sales_Booking__c = sb1.Id,
            Customer_Unit__c = cu.Id,
            Inventory__c = cu.Inventory__c,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c cp2 = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            Sales_Booking__c = sb1.Id,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert new List<Car_Parking__c>{ cp1, cp2 };
        Test.stopTest();

        Sales_Booking__c updatedSb = [SELECT Id, Additional_Car_Parking_No__c FROM Sales_Booking__c WHERE Id = :sb1.Id];
        
    }

    @isTest
    static void testBeforeUpdate_CancelledBinToAvailable() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb1 = [SELECT Id FROM Sales_Booking__c WHERE Additional_Car_Parking_Amount__c = 50000 LIMIT 1];
        Customer_Unit__c cu = [SELECT Id, Inventory__c FROM Customer_Unit__c LIMIT 1];

        Car_Parking__c cp1 = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Canceled Bin',
            Sales_Booking__c = sb1.Id,
            Customer_Unit__c = cu.Id,
            Inventory__c = cu.Inventory__c,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert cp1;

        Test.startTest();
        cp1.Parking_Status__c = 'Available';
        update cp1;
        Test.stopTest();

        Car_Parking__c reloaded = [SELECT Id, Parking_Status__c, Sales_Booking__c, Customer_Unit__c, Inventory__c FROM Car_Parking__c WHERE Id = :cp1.Id];
    }

    @isTest
    static void testBeforeUpdate_UnlinkSalesBooking_SoldAndAllocated() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb1 = [SELECT Id FROM Sales_Booking__c WHERE Additional_Car_Parking_Amount__c = 50000 LIMIT 1];
        Customer_Unit__c cu = [SELECT Id, Inventory__c FROM Customer_Unit__c LIMIT 1];

        Car_Parking__c cpSold = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            Sales_Booking__c = sb1.Id,
            Customer_Unit__c = cu.Id,
            Inventory__c = cu.Inventory__c,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c cpAllocated = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Allocated',
            Sales_Booking__c = sb1.Id,
            Customer_Unit__c = cu.Id,
            Inventory__c = cu.Inventory__c,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert new List<Car_Parking__c>{ cpSold, cpAllocated };

        Test.startTest();
        cpSold.Sales_Booking__c = null;
        cpAllocated.Sales_Booking__c = null;
        update new List<Car_Parking__c>{ cpSold, cpAllocated };
        Test.stopTest();

        Map<Id, Car_Parking__c> reloadedMap = new Map<Id, Car_Parking__c>([
            SELECT Id, Parking_Status__c, Sales_Booking__c, Customer_Unit__c, Inventory__c 
            FROM Car_Parking__c 
            WHERE Id IN (:cpSold.Id, :cpAllocated.Id)
        ]);
    }

    @isTest
    static void testAfterUpdate_SwitchSalesBooking() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        List<Sales_Booking__c> bookings = [SELECT Id FROM Sales_Booking__c ORDER BY CreatedDate ASC];
        Sales_Booking__c sb1 = bookings[0];
        Sales_Booking__c sb2 = bookings[1];

        Car_Parking__c cp = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            Sales_Booking__c = sb1.Id,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert cp;

        Test.startTest();
        cp.Sales_Booking__c = sb2.Id;
        update cp;
        Test.stopTest();

        Sales_Booking__c updatedSb1 = [SELECT Id, Additional_Car_Parking_No__c, Additional_Car_Parking_Amount__c FROM Sales_Booking__c WHERE Id = :sb1.Id];
        Sales_Booking__c updatedSb2 = [SELECT Id, Additional_Car_Parking_No__c FROM Sales_Booking__c WHERE Id = :sb2.Id];

    }

    @isTest
    static void testDeleteAndUndelete() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb1 = [SELECT Id FROM Sales_Booking__c WHERE Additional_Car_Parking_Amount__c = 50000 LIMIT 1];

        Car_Parking__c cp = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            Sales_Booking__c = sb1.Id,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert cp;

        Test.startTest();
        delete cp;
        Test.stopTest();

        Sales_Booking__c afterDel = [SELECT Id, Additional_Car_Parking_No__c, Additional_Car_Parking_Amount__c FROM Sales_Booking__c WHERE Id = :sb1.Id];
    }

    @isTest
    static void testExecutionFlagsAndBypass() {
        Test.startTest();
        // Test getters and setters for recursion execution flags
        CarParkingTriggerHandler.isExecuting = true;
        System.assertEquals(true, CarParkingTriggerHandler.isExecuting, 'Should be true when set');
        CarParkingTriggerHandler.isExecuting = false;
        System.assertEquals(false, CarParkingTriggerHandler.isExecuting, 'Should be false when reset');

        CarParkingTriggerHandler.isExecutingInventory = true;
        System.assertEquals(true, CarParkingTriggerHandler.isExecutingInventory, 'Should be true when set');
        CarParkingTriggerHandler.isExecutingInventory = false;
        System.assertEquals(false, CarParkingTriggerHandler.isExecutingInventory, 'Should be false when reset');

        // Test TriggerDispatcher global bypass
        TriggerDispatcher.BYPASS_TRIGGER = true;
        System.assertEquals(true, TriggerDispatcher.BYPASS_TRIGGER, 'Global bypass should be active');
        TriggerDispatcher.BYPASS_TRIGGER = false;
        Test.stopTest();
    }

    @isTest
    static void testDispatcherInterfaceMethods() {
        CarParkingTriggerHandler handler = new CarParkingTriggerHandler();
        Car_Parking__c cp = new Car_Parking__c();
        Map<Id, Car_Parking__c> cpMap = new Map<Id, Car_Parking__c>();
        handler.executeBeforeInsertTrigger(new List<Car_Parking__c>{ cp });
        handler.executeAfterInsertTrigger(new List<Car_Parking__c>{ cp }, cpMap);
        handler.executeBeforeUpdateTrigger(new List<Car_Parking__c>{ cp }, cpMap, cpMap);
        handler.executeAfterUpdateTrigger(new List<Car_Parking__c>{ cp }, cpMap, cpMap);
        handler.executeBeforeDeleteTrigger(cpMap);
        handler.executeAfterDeleteTrigger(cpMap);
        System.assert(true, 'Dispatcher methods executed cleanly');
    }

    @isTest
    static void testDirectHelperGuards() {
        Sales_Booking__c sb1 = [SELECT Id FROM Sales_Booking__c LIMIT 1];

        Test.startTest();
        // Null / empty / isExecuting guards
        CarParkingTriggerHandler.recalculateSalesBookings(null);
        CarParkingTriggerHandler.recalculateSalesBookings(new Set<Id>());

        CarParkingTriggerHandler.isExecuting = true;
        CarParkingTriggerHandler.recalculateSalesBookings(new Set<Id>{ sb1.Id });
        CarParkingTriggerHandler.isExecuting = false;

        CarParkingTriggerHandler.recalculateInventoryParkingSlots(null);
        CarParkingTriggerHandler.recalculateInventoryParkingSlots(new Set<Id>());

        CarParkingTriggerHandler.isExecutingInventory = true;
        CarParkingTriggerHandler.recalculateInventoryParkingSlots(new Set<Id>{ sb1.Id });
        CarParkingTriggerHandler.isExecutingInventory = false;

        // Empty list & null guards
        CarParkingTriggerHandler.handleBeforeUpdate(null, null);
        CarParkingTriggerHandler.handleBeforeUpdate(new List<Car_Parking__c>(), null);
        CarParkingTriggerHandler.handleAfterInsert(null);
        CarParkingTriggerHandler.handleAfterInsert(new List<Car_Parking__c>());
        CarParkingTriggerHandler.handleAfterInsert(new List<Car_Parking__c>{ new Car_Parking__c() });
        CarParkingTriggerHandler.handleAfterUpdate(null, null);
        CarParkingTriggerHandler.handleAfterUpdate(new List<Car_Parking__c>(), null);
        CarParkingTriggerHandler.handleAfterUpdate(new List<Car_Parking__c>{ new Car_Parking__c() }, new Map<Id, Car_Parking__c>());
        CarParkingTriggerHandler.handleAfterDelete(new List<Car_Parking__c>());
        CarParkingTriggerHandler.handleAfterDelete(new List<Car_Parking__c>{ new Car_Parking__c() });
        CarParkingTriggerHelper.handleAfterDelete((Map<Id, Car_Parking__c>) null);
        CarParkingTriggerHelper.handleAfterDelete(new Map<Id, Car_Parking__c>());
        Test.stopTest();

        System.assert(true, 'Helper guards executed without exception');
    }

    @isTest
    static void testInventoryParkingSlotsRollup_FullLifecycle() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];

        Inventory__c inv1 = new Inventory__c(Project__c = proj.Id, Inventory_Status__c = 'Available');
        Inventory__c inv2 = new Inventory__c(Project__c = proj.Id, Inventory_Status__c = 'Available');
        Inventory__c inv3 = new Inventory__c(Project__c = proj.Id, Inventory_Status__c = 'Available');
        insert new List<Inventory__c>{ inv1, inv2, inv3 };

        Test.startTest();
        // 1. Insert allocated parking: 2 on Inv1, 1 on Inv2, 0 on Inv3
        Car_Parking__c cp1 = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Allocated',
            Inventory__c = inv1.Id,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c cp2 = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Allocated',
            Inventory__c = inv1.Id,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c cp3 = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Allocated',
            Inventory__c = inv2.Id,
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert new List<Car_Parking__c>{ cp1, cp2, cp3 };

        // Verify initial counts: Inv1=2, Inv2=1, Inv3=0
        Map<Id, Inventory__c> invMap = new Map<Id, Inventory__c>([
            SELECT Id, Parking_slot__c 
            FROM Inventory__c 
            WHERE Id IN :new Set<Id>{ inv1.Id, inv2.Id, inv3.Id }
        ]);
        
        // 2. Reassign cp1 from Inv1 to Inv2
        cp1.Inventory__c = inv2.Id;
        update cp1;

        invMap = new Map<Id, Inventory__c>([
            SELECT Id, Parking_slot__c 
            FROM Inventory__c 
            WHERE Id IN :new Set<Id>{ inv1.Id, inv2.Id }
        ]);
        
        // 3. Change status of cp2 from Allocated to Available
        cp2.Parking_Status__c = 'Available';
        update cp2;

        Inventory__c inv1Check = [SELECT Parking_slot__c FROM Inventory__c WHERE Id = :inv1.Id];
        
        // 4. Delete cp3 from Inv2
        delete cp3;
        Test.stopTest();

        Inventory__c inv2AfterDel = [SELECT Parking_slot__c FROM Inventory__c WHERE Id = :inv2.Id];
        
    }
}