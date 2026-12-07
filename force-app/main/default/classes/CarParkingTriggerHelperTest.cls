@isTest
private class CarParkingTriggerHelperTest {
    @testSetup
    static void setupData() {
        Project__c project = new Project__c(
            Name = 'Parking Charge Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert project;
        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = project.Id,
            Deal_Status__c = 'Active'
        );
        insert booking;
        insert new Customer_Unit__c(
            Name = 'Parking Charge Test CU',
            Project__c = project.Id,
            Sales_Booking__c = booking.Id,
            Selling_Price_Number__c = 50000
        );
    }

    private static Customer_Unit__c getUnit() {
        return [
            SELECT Id, Project__c, Sales_Booking__c, Selling_Price_Number__c
            FROM Customer_Unit__c
            WHERE Name = 'Parking Charge Test CU'
            LIMIT 1
        ];
    }

    private static Car_Parking__c newParking(Customer_Unit__c unit, Decimal listPrice) {
        return new Car_Parking__c(
            Project__c = unit.Project__c,
            Sales_Booking__c = unit.Sales_Booking__c,
            Customer_Unit__c = unit.Id,
            Parking_Category__c = 'Regular',
            Parking_Classification__c = 'Standard',
            Parking_Status__c = 'Allocated',
            List_Price__c = listPrice
        );
    }

    @isTest
    static void testSoldCreatesActiveUnitParking() {
        Customer_Unit__c unit = getUnit();
        Car_Parking__c parking = newParking(unit, 30000);
        insert parking;

        Test.startTest();
        update new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Sold');
        Test.stopTest();

        Unit_Parking__c allocation = [SELECT Id, Customer_Unit__c, Amount_Excl_VAT__c,
            Parking_Classification__c, Car_Parking_Status__c, Is_Active__c
            FROM Unit_Parking__c WHERE Car_Parking__c = :parking.Id];
        System.assertEquals(unit.Id, allocation.Customer_Unit__c);
        System.assertEquals(30000, allocation.Amount_Excl_VAT__c);
        System.assertEquals('Standard', allocation.Parking_Classification__c);
        System.assertEquals('Sold', allocation.Car_Parking_Status__c);
        System.assertEquals(true, allocation.Is_Active__c);
    }

    @isTest
    static void testBulkSoldSyncAndOrdinaryEditDoNotDuplicateAllocations() {
        Customer_Unit__c unit = getUnit();
        List<Car_Parking__c> parkings = new List<Car_Parking__c>{newParking(unit, 30000), newParking(unit, 40000)};
        for (Car_Parking__c parking : parkings) {
            parking.Parking_Classification__c = 'Standard';
        }
        insert parkings;
        List<Car_Parking__c> soldUpdates = new List<Car_Parking__c>();
        Test.startTest();
        for (Car_Parking__c parking : parkings) {
            soldUpdates.add(new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Sold'));
        }
        update soldUpdates;
        update new Car_Parking__c(Id = parkings[0].Id, Parking_Classification__c = 'Additional');
        Test.stopTest();
        List<Unit_Parking__c> allocations = [SELECT Car_Parking__c, Amount_Excl_VAT__c, Is_Active__c
            FROM Unit_Parking__c WHERE Car_Parking__c IN :parkings];
        System.assertEquals(2, allocations.size());
        for (Unit_Parking__c allocation : allocations) {
            System.assertEquals(true, allocation.Is_Active__c);
            System.assertEquals(allocation.Car_Parking__c == parkings[0].Id ? 30000 : 40000,
                allocation.Amount_Excl_VAT__c, 'Ordinary edits must not recreate the allocation.');
        }
    }

    @isTest
    static void testCancelledBinDeactivatesUnitParking() {
        Customer_Unit__c unit = getUnit();
        Car_Parking__c parking = newParking(unit, 30000);
        parking.Parking_Classification__c = 'Standard';
        insert parking;
        update new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Sold');
        Test.startTest();
        update new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Cancelled Bin');
        Test.stopTest();
        Unit_Parking__c allocation = [SELECT Car_Parking_Status__c, Is_Active__c, Cancellation_Date__c
            FROM Unit_Parking__c WHERE Car_Parking__c = :parking.Id];
        System.assertEquals('Cancelled Bin', allocation.Car_Parking_Status__c);
        System.assertEquals(false, allocation.Is_Active__c);
        System.assertEquals(Date.today(), allocation.Cancellation_Date__c);
    }

    @isTest
    static void testSoldWithoutCustomerUnitIsBlocked() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        parking.Customer_Unit__c = null;
        insert parking;
        Test.startTest();
        Database.SaveResult result = Database.update(
            new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Sold'), false);
        Test.stopTest();
        System.assertEquals(false, result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('both Sales Booking and Customer Unit'));
        System.assertEquals('Allocated', [SELECT Parking_Status__c FROM Car_Parking__c WHERE Id = :parking.Id].Parking_Status__c);
        System.assertEquals(0, [SELECT COUNT() FROM Unit_Parking__c WHERE Car_Parking__c = :parking.Id]);
    }

    @isTest
    static void testPricingEditOnAllocatedParkingIsBlocked() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        insert parking;
        Test.startTest();
        Database.SaveResult result = Database.update(
            new Car_Parking__c(Id = parking.Id, List_Price__c = 31000), false);
        Test.stopTest();
        System.assertEquals(false, result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('Pricing update is not allowed'));
        System.assertEquals(30000, [SELECT List_Price__c FROM Car_Parking__c WHERE Id = :parking.Id].List_Price__c);
    }

    @isTest
    static void testUnreleasedParkingCannotBecomeSold() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        parking.Parking_Status__c = 'Unreleased';
        insert parking;
        Test.startTest();
        Database.SaveResult result = Database.update(
            new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Sold'), false);
        Test.stopTest();
        System.assertEquals(false, result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('all required approvals'));
        System.assertEquals(0, [SELECT COUNT() FROM Unit_Parking__c WHERE Car_Parking__c = :parking.Id]);
    }

    @isTest
    static void testManualPricingPreparesApprovalAndPreservesOriginalPrices() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        parking.Parking_Status__c = 'Available';
        parking.Minimum_Selling_Price__c = 20000;
        insert parking;
        Car_Parking__c previous = [SELECT Id, Sales_Booking__c, Customer_Unit__c, Inventory__c, Parking_Status__c, List_Price__c,
            Minimum_Selling_Price__c, Approval_Status__c, Under_Approval__c,
            Approval_Process_For__c FROM Car_Parking__c WHERE Id = :parking.Id];
        Decimal configuredMinimum = ParkingUploadController.getDefaultMinPrice();
        Decimal newMinimum = configuredMinimum == null || configuredMinimum < 25000 ? 25000 : configuredMinimum;
        Car_Parking__c changed = previous.clone(true, false, false, false);
        changed.Minimum_Selling_Price__c = newMinimum;
        changed.List_Price__c = newMinimum + 10000;

        Test.startTest();
        CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{changed},
            new Map<Id, Car_Parking__c>{previous.Id => previous});
        Test.stopTest();

        System.assertEquals(false, changed.hasErrors());
        System.assertEquals(previous.List_Price__c, changed.Old_List_Price__c);
        System.assertEquals(previous.Minimum_Selling_Price__c, changed.Old_Minimum_Selling_Price__c);
        System.assertEquals('Available', changed.Previous_Parking_Status__c);
        System.assertEquals(true, changed.Under_Approval__c);
        System.assertEquals('Car Parking Pricing Upload', changed.Approval_Process_For__c);
    }

    @isTest
    static void testManualPricingRejectsInvalidAmounts() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        parking.Parking_Status__c = 'Available';
        parking.Minimum_Selling_Price__c = 20000;
        insert parking;
        Car_Parking__c previous = [SELECT Id, Sales_Booking__c, Customer_Unit__c, Inventory__c, Parking_Status__c, List_Price__c,
            Minimum_Selling_Price__c, Approval_Status__c, Under_Approval__c,
            Approval_Process_For__c FROM Car_Parking__c WHERE Id = :parking.Id];
        Decimal configuredMinimum = ParkingUploadController.getDefaultMinPrice();
        Decimal validMinimum = configuredMinimum == null || configuredMinimum < 20000 ? 20000 : configuredMinimum;
        List<Car_Parking__c> invalidChanges = new List<Car_Parking__c>();
        List<String> expectedMessages = new List<String>();
        Car_Parking__c zeroPrice = previous.clone(true, false, false, false);
        zeroPrice.List_Price__c = 0;
        invalidChanges.add(zeroPrice);
        expectedMessages.add('List Price must be greater than zero');
        Car_Parking__c missingMinimum = previous.clone(true, false, false, false);
        missingMinimum.List_Price__c = validMinimum + 10000;
        missingMinimum.Minimum_Selling_Price__c = null;
        invalidChanges.add(missingMinimum);
        expectedMessages.add('Minimum Selling Price is required');
        Car_Parking__c excessiveMinimum = previous.clone(true, false, false, false);
        excessiveMinimum.List_Price__c = validMinimum;
        excessiveMinimum.Minimum_Selling_Price__c = validMinimum + 1;
        invalidChanges.add(excessiveMinimum);
        expectedMessages.add('Minimum Selling Price cannot be greater than List Price');
        if (configuredMinimum != null) {
            Car_Parking__c belowMinimum = previous.clone(true, false, false, false);
            belowMinimum.List_Price__c = validMinimum + 10000;
            belowMinimum.Minimum_Selling_Price__c = configuredMinimum - 1;
            invalidChanges.add(belowMinimum);
            expectedMessages.add('Minimum Selling Price cannot be less than');
        }

        Test.startTest();
        for (Integer i = 0; i < invalidChanges.size(); i++) {
            Car_Parking__c changed = invalidChanges[i];
            CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{changed},
                new Map<Id, Car_Parking__c>{previous.Id => previous});
            System.assertEquals(true, changed.hasErrors());
            System.assert(changed.getErrors()[0].getMessage().contains(expectedMessages[i]),
                changed.getErrors()[0].getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testPricingChangesBlockedDuringRejectedAndPendingApprovals() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        parking.Parking_Status__c = 'Available';
        insert parking;
        Car_Parking__c stored = [SELECT Id, Sales_Booking__c, Parking_Status__c, List_Price__c,
            Minimum_Selling_Price__c, Approval_Status__c, Under_Approval__c, Approval_Process_For__c
            FROM Car_Parking__c WHERE Id = :parking.Id];
        List<String> statuses = new List<String>{'Rejected', 'Pending Approval', 'In-Progress'};
        List<String> messages = new List<String>{
            'Inventory Upload approval was rejected', 'currently pending approval', 'active approval process'
        };
        Test.startTest();
        for (Integer i = 0; i < statuses.size(); i++) {
            Car_Parking__c previous = stored.clone(true, false, false, false);
            previous.Approval_Status__c = statuses[i];
            previous.Approval_Process_For__c = null;
            previous.Under_Approval__c = i > 0;
            Car_Parking__c changed = previous.clone(true, false, false, false);
            changed.List_Price__c = 31000;
            CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{changed},
                new Map<Id, Car_Parking__c>{previous.Id => previous});
            System.assertEquals(true, changed.hasErrors());
            System.assert(changed.getErrors()[0].getMessage().contains(messages[i]),
                changed.getErrors()[0].getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testRejectedApprovalRestoresOldOrUnreleasedStatus() {
        List<String> oldStatuses = new List<String>{'Available', null};
        Test.startTest();
        for (String oldStatus : oldStatuses) {
            Car_Parking__c previous = new Car_Parking__c(Parking_Status__c = oldStatus);
            Car_Parking__c changed = previous.clone(false, false, false, false);
            changed.Approval_Status__c = 'Rejected';
            CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{changed},
                new Map<Id, Car_Parking__c>{null => previous});
            System.assertEquals(oldStatus == null ? 'Unreleased' : oldStatus, changed.Parking_Status__c);
        }
        Car_Parking__c blankPrevious = new Car_Parking__c();
        Car_Parking__c inProgress = new Car_Parking__c(
            Parking_Status__c = 'Available', Approval_Status__c = 'In-Progress');
        CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{inProgress},
            new Map<Id, Car_Parking__c>{null => blankPrevious});
        System.assertEquals('Available', inProgress.Previous_Parking_Status__c);
        Test.stopTest();
    }

    @isTest
    static void testPricingUploadContextDoesNotStartManualApproval() {
        Car_Parking__c parking = newParking(getUnit(), 30000);
        insert parking;
        Test.startTest();
        CarParkingTriggerHelper.isPricingUploadContext = true;
        try {
            update new Car_Parking__c(Id = parking.Id, List_Price__c = 31000);
        } finally {
            CarParkingTriggerHelper.isPricingUploadContext = false;
        }
        Test.stopTest();
        Car_Parking__c updated = [SELECT List_Price__c, Under_Approval__c, Approval_Process_For__c
            FROM Car_Parking__c WHERE Id = :parking.Id];
        System.assertEquals(31000, updated.List_Price__c);
        System.assertNotEquals(true, updated.Under_Approval__c);
        System.assertNotEquals('Car Parking Pricing Upload', updated.Approval_Process_For__c);
    }

    @isTest
    static void testApprovalStoresStatusAndRejectionRestoresIt() {
        Car_Parking__c oldParking = new Car_Parking__c(Parking_Status__c = 'Allocated');
        Car_Parking__c pending = oldParking.clone(false, true, false, false);
        pending.Under_Approval__c = true;
        pending.Approval_Status__c = 'Pending Approval';
        CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{pending},
            new Map<Id, Car_Parking__c>{null => oldParking});
        System.assertEquals('Allocated', pending.Previous_Parking_Status__c);
        Car_Parking__c rejected = pending.clone(false, true, false, false);
        rejected.Parking_Status__c = 'Unreleased';
        rejected.Approval_Status__c = 'Rejected';
        CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>{rejected},
            new Map<Id, Car_Parking__c>{null => pending});
        System.assertEquals('Allocated', rejected.Parking_Status__c);
    }

    @isTest
    static void testSpaCountRecalculatesOnInsertAndDelete() {
        Customer_Unit__c unit = getUnit();
        Car_Parking__c spa = newParking(unit, 30000);
        spa.Additional_Car_Parking_in_SPA__c = 'Additional Car Parking in SPA';
        Car_Parking__c ordinary = newParking(unit, 40000);
        insert new List<Car_Parking__c>{spa, ordinary};
        System.assertEquals(1, [SELECT SPA_Parking_Count__c FROM Sales_Booking__c
            WHERE Id = :unit.Sales_Booking__c].SPA_Parking_Count__c);
        Test.startTest();
        delete spa;
        Test.stopTest();
        Sales_Booking__c booking = [SELECT SPA_Parking_Count__c, Additional_Car_Parking_No__c
            FROM Sales_Booking__c WHERE Id = :unit.Sales_Booking__c];
        System.assertEquals(0, booking.SPA_Parking_Count__c);
        System.assertEquals('1', booking.Additional_Car_Parking_No__c);
    }

    @isTest
    static void testInventoryAllocationMoveAndDeleteRecalculateSlots() {
        Customer_Unit__c unit = getUnit();
        List<Inventory__c> inventories = new List<Inventory__c>{
            new Inventory__c(Project__c = unit.Project__c, Inventory_Status__c = 'Available'),
            new Inventory__c(Project__c = unit.Project__c, Inventory_Status__c = 'Available')
        };
        insert inventories;
        Car_Parking__c first = newParking(unit, 35000);
        first.Inventory__c = inventories[0].Id;
        Car_Parking__c second = newParking(unit, 40000);
        second.Inventory__c = inventories[0].Id;
        insert new List<Car_Parking__c>{ first, second };
        Inventory__c initial = [SELECT Parking_slot__c FROM Inventory__c WHERE Id = :inventories[0].Id];
        System.assertEquals(2, initial.Parking_slot__c);

        Test.startTest();
        update new Car_Parking__c(Id = first.Id, Inventory__c = inventories[1].Id);
        Map<Id, Inventory__c> moved = new Map<Id, Inventory__c>([
            SELECT Parking_slot__c FROM Inventory__c WHERE Id IN :inventories
        ]);
        System.assertEquals(1, moved.get(inventories[0].Id).Parking_slot__c);
        System.assertEquals(1, moved.get(inventories[1].Id).Parking_slot__c);
        delete first;
        Test.stopTest();

        Inventory__c afterDelete = [SELECT Parking_slot__c FROM Inventory__c WHERE Id = :inventories[1].Id];
        System.assertEquals(0, afterDelete.Parking_slot__c);
        System.assertEquals(false, CarParkingTriggerHelper.isExecutingInventory);
        System.assertEquals(false, InventoryTriggerHandler.byPassInventoryTrigger);
    }

    @isTest
    static void testCancelledParkingReleaseClearsLinksAndBookingAmounts() {
        Customer_Unit__c unit = getUnit();
        Inventory__c inventory = new Inventory__c(
            Project__c = unit.Project__c, Inventory_Status__c = 'Available'
        );
        insert inventory;
        update new Sales_Booking__c(Id = unit.Sales_Booking__c, Additional_Car_Parking_Amount__c = 50000);
        Car_Parking__c parking = newParking(unit, 35000);
        parking.Inventory__c = inventory.Id;
        parking.Parking_Status__c = 'Cancelled Bin';
        insert parking;

        Test.startTest();
        update new Car_Parking__c(Id = parking.Id, Parking_Status__c = 'Available');
        Test.stopTest();

        Car_Parking__c released = [
            SELECT Customer_Unit__c, Inventory__c, Sales_Booking__c, Parking_Status__c
            FROM Car_Parking__c WHERE Id = :parking.Id
        ];
        System.assertEquals('Available', released.Parking_Status__c);
        System.assertEquals(null, released.Customer_Unit__c);
        System.assertEquals(null, released.Inventory__c);
        System.assertEquals(null, released.Sales_Booking__c);
        Sales_Booking__c booking = [
            SELECT Additional_Car_Parking_No__c, Additional_Car_Parking_Amount__c
            FROM Sales_Booking__c WHERE Id = :unit.Sales_Booking__c
        ];
        System.assertEquals(null, booking.Additional_Car_Parking_No__c);
        System.assertEquals(0, booking.Additional_Car_Parking_Amount__c);
        System.assertEquals(false, CarParkingTriggerHelper.isExecuting);
    }

    @isTest
    static void testRemovingBookingFromSoldParkingMakesItAvailable() {
        Customer_Unit__c unit = getUnit();
        Inventory__c inventory = new Inventory__c(
            Project__c = unit.Project__c, Inventory_Status__c = 'Available'
        );
        insert inventory;
        Car_Parking__c parking = newParking(unit, 35000);
        parking.Inventory__c = inventory.Id;
        parking.Parking_Status__c = 'Sold';
        insert parking;

        Test.startTest();
        update new Car_Parking__c(Id = parking.Id, Sales_Booking__c = null);
        Test.stopTest();

        Car_Parking__c released = [
            SELECT Customer_Unit__c, Inventory__c, Sales_Booking__c, Parking_Status__c
            FROM Car_Parking__c WHERE Id = :parking.Id
        ];
        System.assertEquals('Available', released.Parking_Status__c);
        System.assertEquals(null, released.Customer_Unit__c);
        System.assertEquals(null, released.Inventory__c);
        System.assertEquals(null, released.Sales_Booking__c);
    }

    @isTest
    static void testMovingParkingRecalculatesBothBookings() {
        Customer_Unit__c unit = getUnit();
        Sales_Booking__c secondBooking = new Sales_Booking__c(
            Project__c = unit.Project__c, Deal_Status__c = 'Active'
        );
        insert secondBooking;
        Car_Parking__c parking = newParking(unit, 35000);
        insert parking;

        Test.startTest();
        update new Car_Parking__c(Id = parking.Id, Sales_Booking__c = secondBooking.Id);
        Test.stopTest();

        Map<Id, Sales_Booking__c> bookings = new Map<Id, Sales_Booking__c>([
            SELECT Additional_Car_Parking_No__c FROM Sales_Booking__c
            WHERE Id IN :new Set<Id>{ unit.Sales_Booking__c, secondBooking.Id }
        ]);
        System.assertEquals(null, bookings.get(unit.Sales_Booking__c).Additional_Car_Parking_No__c);
        System.assertEquals('1', bookings.get(secondBooking.Id).Additional_Car_Parking_No__c);
    }

    @isTest
    static void testEmptyInputsAndRecursionGuardsDoNotPerformDml() {
        Customer_Unit__c unit = getUnit();
        Inventory__c inventory = new Inventory__c(
            Project__c = unit.Project__c, Inventory_Status__c = 'Available'
        );
        insert inventory;
        Test.startTest();
        Integer queryCount = Limits.getQueries();
        Integer dmlCount = Limits.getDmlStatements();
        CarParkingTriggerHelper.handleBeforeUpdate(null, null);
        CarParkingTriggerHelper.handleBeforeUpdate(new List<Car_Parking__c>(), null);
        CarParkingTriggerHelper.handleAfterInsert(null);
        CarParkingTriggerHelper.handleAfterInsert(new List<Car_Parking__c>());
        CarParkingTriggerHelper.handleAfterUpdate(null, null);
        CarParkingTriggerHelper.handleAfterUpdate(new List<Car_Parking__c>(), null);
        CarParkingTriggerHelper.handleAfterDelete((Map<Id, Car_Parking__c>)null);
        CarParkingTriggerHelper.handleAfterDelete(new Map<Id, Car_Parking__c>());
        CarParkingTriggerHelper.handleAfterDelete((List<Car_Parking__c>)null);
        CarParkingTriggerHelper.recalculateSalesBookings(null);
        CarParkingTriggerHelper.recalculateSalesBookings(new Set<Id>());
        CarParkingTriggerHelper.recalculateInventoryParkingSlots(null);
        CarParkingTriggerHelper.recalculateInventoryParkingSlots(new Set<Id>());
        CarParkingTriggerHelper.recalculateInventoryParkingSlots(new Set<Id>{ null });
        CarParkingTriggerHelper.submitPricingApproval(null);
        CarParkingTriggerHelper.submitPricingApproval(new Set<Id>());
        CarParkingTriggerHelper.isExecuting = true;
        CarParkingTriggerHelper.isExecutingInventory = true;
        try {
            CarParkingTriggerHelper.recalculateSalesBookings(new Set<Id>{ unit.Sales_Booking__c });
            CarParkingTriggerHelper.recalculateInventoryParkingSlots(new Set<Id>{ inventory.Id });
            System.assertEquals(queryCount, Limits.getQueries());
            System.assertEquals(dmlCount, Limits.getDmlStatements());
            System.assertEquals(true, CarParkingTriggerHelper.isExecuting);
            System.assertEquals(true, CarParkingTriggerHelper.isExecutingInventory);
        } finally {
            CarParkingTriggerHelper.isExecuting = false;
            CarParkingTriggerHelper.isExecutingInventory = false;
        }
        Test.stopTest();
    }

}
