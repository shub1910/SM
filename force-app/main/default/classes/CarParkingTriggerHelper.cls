public without sharing class CarParkingTriggerHelper {

    @testVisible public static Boolean isExecuting = false;
    @testVisible public static Boolean isExecutingInventory = false;

    public static void handleBeforeUpdate(List<Car_Parking__c> newList, Map<Id, Car_Parking__c> oldMap) {
        if (newList == null) {
            return;
        }
        for (Car_Parking__c cp : newList) {
            Car_Parking__c oldCp = (oldMap != null) ? oldMap.get(cp.Id) : null;
            if (oldCp != null) {
                Boolean wasInCancelledBin = (oldCp.Parking_Status__c == 'Cancelled Bin' || oldCp.Parking_Status__c == 'Canceled Bin');
                Boolean nowAvailable = (cp.Parking_Status__c == 'Available');

                if (wasInCancelledBin && nowAvailable) {
                    cp.Inventory__c = null;
                    cp.Customer_Unit__c = null;
                    cp.Sales_Booking__c = null;
                }

                if (oldCp.Sales_Booking__c != null && cp.Sales_Booking__c == null) {
                    if (cp.Parking_Status__c == 'Sold' || cp.Parking_Status__c == 'Allocated') {
                        cp.Parking_Status__c = 'Available';
                    }
                    cp.Customer_Unit__c = null;
                    cp.Inventory__c = null;
                }
            }
        }
    }

    public static void handleAfterInsert(List<Car_Parking__c> newList) {
        if (newList == null || newList.isEmpty()) {
            return;
        }
        Set<Id> bookingIds = new Set<Id>();
        Set<Id> inventoryIds = new Set<Id>();
        for (Car_Parking__c cp : newList) {
            if (cp.Sales_Booking__c != null) {
                bookingIds.add(cp.Sales_Booking__c);
            }
            if (cp.Inventory__c != null) {
                inventoryIds.add(cp.Inventory__c);
            }
        }
        recalculateSalesBookings(bookingIds);
        recalculateInventoryParkingSlots(inventoryIds);
    }

    public static void handleAfterUpdate(List<Car_Parking__c> newList, Map<Id, Car_Parking__c> oldMap) {
        if (newList == null || newList.isEmpty()) {
            return;
        }
        Set<Id> bookingIds = new Set<Id>();
        Set<Id> inventoryIds = new Set<Id>();
        List<Car_Parking__c> newlySoldParkings = new List<Car_Parking__c>();
        List<Car_Parking__c> newlyCancelledParkings = new List<Car_Parking__c>();
        for (Car_Parking__c cp : newList) {
            Car_Parking__c oldCp = (oldMap != null) ? oldMap.get(cp.Id) : null;
            if (oldCp != null && oldCp.Parking_Status__c != 'Sold' && cp.Parking_Status__c == 'Sold'
                && cp.Parking_Classification__c == 'Additional') {
                newlySoldParkings.add(cp);
            }
            if (oldCp != null && oldCp.Parking_Status__c == 'Sold'
                && cp.Parking_Status__c == 'Canceled Bin') {
                newlyCancelledParkings.add(cp);
            }
            Id oldBookingId = (oldCp != null) ? oldCp.Sales_Booking__c : null;
            Id newBookingId = cp.Sales_Booking__c;

            if (oldBookingId != newBookingId) {
                if (oldBookingId != null) {
                    bookingIds.add(oldBookingId);
                }
                if (newBookingId != null) {
                    bookingIds.add(newBookingId);
                }
            }

            Id oldInvId = (oldCp != null) ? oldCp.Inventory__c : null;
            Id newInvId = cp.Inventory__c;
            String oldStatus = (oldCp != null) ? oldCp.Parking_Status__c : null;
            String newStatus = cp.Parking_Status__c;

            if (oldInvId != newInvId) {
                if (oldInvId != null) {
                    inventoryIds.add(oldInvId);
                }
                if (newInvId != null) {
                    inventoryIds.add(newInvId);
                }
            } else if (oldStatus != newStatus) {
                if (oldInvId != null) {
                    inventoryIds.add(oldInvId);
                }
            }
        }
        cancelParkingInvoices(newlyCancelledParkings);
        createAdditionalParkingCharges(newlySoldParkings);
        recalculateSalesBookings(bookingIds);
        recalculateInventoryParkingSlots(inventoryIds);
    }

    private static void cancelParkingInvoices(List<Car_Parking__c> parkings) {
        if (parkings.isEmpty()) {
            return;
        }
        Set<Id> bookingIds = new Set<Id>();
        for (Car_Parking__c cp : parkings) {
            if (cp.Sales_Booking__c != null) {
                bookingIds.add(cp.Sales_Booking__c);
            }
        }
        Map<Id, Sales_Booking__c> bookings = new Map<Id, Sales_Booking__c>([
            SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id IN :bookingIds
        ]);
        Map<Id, Car_Parking__c> eligibleParkings = new Map<Id, Car_Parking__c>();
        for (Car_Parking__c cp : parkings) {
            Sales_Booking__c booking = bookings.get(cp.Sales_Booking__c);
            if (booking != null && booking.Deal_Status__c != 'Cancelled') {
                eligibleParkings.put(cp.Id, cp);
            }
        }
        if (eligibleParkings.isEmpty()) {
            return;
        }
        for (Invoice__c invoice : [
            SELECT Id, Additional_Charges__r.Car_Parking__c
            FROM Invoice__c
            WHERE Additional_Charges__r.Car_Parking__c IN :eligibleParkings.keySet()
            AND Additional_Charges__r.Charges_Name__c = 'Additional Car Parking Fees'
            AND Invoice_Item_type__c = 'Car Park Invoice'
            AND Cancelled__c = false
        ]) {
            InvoiceCancellationController.Result result = InvoiceCancellationController.cancelInvoice(invoice.Id);
            if (result.responseMsg != 'success') {
                eligibleParkings.get(invoice.Additional_Charges__r.Car_Parking__c)
                    .addError('Unable to cancel Car Park Invoice: ' + result.IdOrErrorMsg);
            }
        }
    }

    private static void createAdditionalParkingCharges(List<Car_Parking__c> parkings) {
        if (parkings.isEmpty()) {
            return;
        }

        Set<Id> customerUnitIds = new Set<Id>();
        Set<Id> parkingIds = new Set<Id>();
        for (Car_Parking__c cp : parkings) {
            parkingIds.add(cp.Id);
            if (cp.Customer_Unit__c != null) {
                customerUnitIds.add(cp.Customer_Unit__c);
            }
        }
        Map<Id, Customer_Unit__c> customerUnits = new Map<Id, Customer_Unit__c>([
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Id IN :customerUnitIds
        ]);

        Map<String, Customer_Unit_Other_Charges__c> existingCharges = new Map<String, Customer_Unit_Other_Charges__c>();
        for (Customer_Unit_Other_Charges__c charge : [
            SELECT Id, Car_Parking__c, Customer_Unit__c, Amount__c
            FROM Customer_Unit_Other_Charges__c
            WHERE Car_Parking__c IN :parkingIds AND Customer_Unit__c IN :customerUnitIds
            AND Charges_Name__c = 'Additional Car Parking Fees'
            ORDER BY CreatedDate DESC, Id DESC
        ]) {
            String key = charge.Car_Parking__c + '_' + charge.Customer_Unit__c;
            if (!existingCharges.containsKey(key)) {
                existingCharges.put(key, charge);
            }
        }
        List<Customer_Unit_Other_Charges__c> charges = new List<Customer_Unit_Other_Charges__c>();
        List<Customer_Unit_Other_Charges__c> chargesToInsert = new List<Customer_Unit_Other_Charges__c>();
        List<Customer_Unit_Other_Charges__c> chargesToUpdate = new List<Customer_Unit_Other_Charges__c>();
        for (Car_Parking__c cp : parkings) {
            Customer_Unit__c unit = customerUnits.get(cp.Customer_Unit__c);
            // Require the source values needed to create the charge.
            if (unit == null || cp.List_Price__c == null) {
                cp.addError('Customer Unit and Car Parking List Price are required to mark parking as Sold.');
                continue;
            }
            String key = cp.Id + '_' + unit.Id;
            Customer_Unit_Other_Charges__c existingCharge = existingCharges.get(key);
            if (existingCharge != null) {
                if (existingCharge.Amount__c != cp.List_Price__c) {
                    existingCharge.Amount__c = cp.List_Price__c;
                    existingCharge.Immediate_Registration_fees__c = (cp.List_Price__c * 0.04).setScale(2, RoundingMode.HALF_UP);
                    chargesToUpdate.add(existingCharge);
                }
                charges.add(existingCharge);
                continue;
            }
            Customer_Unit_Other_Charges__c newCharge = new Customer_Unit_Other_Charges__c(
                Car_Parking__c = cp.Id,
                Customer_Unit__c = unit.Id,
                Sales_Booking__c = unit.Sales_Booking__c,
                Charges_Name__c = 'Additional Car Parking Fees',
                Exclude_Payable_VAT_Rate_on_Other_Charge__c = true,
                Amount__c = cp.List_Price__c,
                Immediate_Registration_fees__c = (cp.List_Price__c * 0.04).setScale(2, RoundingMode.HALF_UP),
                VAT_Rate__c = 5,
                Type__c = 'Amount'
            );
            chargesToInsert.add(newCharge);
            charges.add(newCharge);
        }
        if (!chargesToInsert.isEmpty()) {
            insert chargesToInsert;
        }
        if (!chargesToUpdate.isEmpty()) {
            update chargesToUpdate;
        }
        if (!charges.isEmpty()) {
            List<CreateInvoiceController.OtherChargeWrapper> invoiceRequests = new List<CreateInvoiceController.OtherChargeWrapper>();
            Map<Id, CreateInvoiceController.OtherChargeWrapper> requestsByUnit = new Map<Id, CreateInvoiceController.OtherChargeWrapper>();
            for (Customer_Unit_Other_Charges__c charge : charges) {
                if (!requestsByUnit.containsKey(charge.Customer_Unit__c)) {
                    CreateInvoiceController.OtherChargeWrapper request = new CreateInvoiceController.OtherChargeWrapper();
                    request.customerUnitId = charge.Customer_Unit__c;
                    request.chargeType = 'Additional Car Parking Fees';
                    request.category = 'Actual';
                    request.description = 'Additional Car Parking Fees';
                    request.otherChargeIds = new Set<Id>();
                    requestsByUnit.put(charge.Customer_Unit__c, request);
                    invoiceRequests.add(request);
                }
                requestsByUnit.get(charge.Customer_Unit__c).otherChargeIds.add(charge.Id);
            }
            CreateInvoiceController.Result invoiceResult = CreateInvoiceController.invoiceCreationForOtherCharges(invoiceRequests);
            if (invoiceResult.responseMsg != 'success') {
                for (Car_Parking__c cp : parkings) {
                    cp.addError('Unable to create Car Park Invoice: ' + invoiceResult.IdOrErrorMsg);
                }
            }
        }
    }

    public static void handleAfterDelete(Map<Id, Car_Parking__c> oldMap) {
        if (oldMap != null) {
            handleAfterDelete(oldMap.values());
        }
    }

    public static void handleAfterDelete(List<Car_Parking__c> oldList) {
        if (oldList == null || oldList.isEmpty()) {
            return;
        }
        Set<Id> bookingIds = new Set<Id>();
        Set<Id> inventoryIds = new Set<Id>();
        for (Car_Parking__c cp : oldList) {
            if (cp.Sales_Booking__c != null) {
                bookingIds.add(cp.Sales_Booking__c);
            }
            if (cp.Inventory__c != null) {
                inventoryIds.add(cp.Inventory__c);
            }
        }
        recalculateSalesBookings(bookingIds);
        recalculateInventoryParkingSlots(inventoryIds);
    }

    public static void recalculateSalesBookings(Set<Id> bookingIds) {
        if (bookingIds == null || bookingIds.isEmpty() || isExecuting) {
            return;
        }

        isExecuting = true;
        try {
            Map<Id, Integer> bookingSlotCountMap = new Map<Id, Integer>();
            for (Id sbId : bookingIds) {
                bookingSlotCountMap.put(sbId, 0);
            }

            for (AggregateResult ar : [
                SELECT Sales_Booking__c sbId, COUNT(Id) cnt 
                FROM Car_Parking__c 
                WHERE Sales_Booking__c IN :bookingIds 
                GROUP BY Sales_Booking__c
            ]) {
                bookingSlotCountMap.put((Id)ar.get('sbId'), (Integer)ar.get('cnt'));
            }

            List<Sales_Booking__c> bookingsToUpdate = new List<Sales_Booking__c>();
            for (Sales_Booking__c sb : [
                SELECT Id, Additional_Car_Parking_No__c, Additional_Car_Parking_Amount__c 
                FROM Sales_Booking__c 
                WHERE Id IN :bookingIds
            ]) {
                Integer actualCount = bookingSlotCountMap.containsKey(sb.Id) ? bookingSlotCountMap.get(sb.Id) : 0;
                String newNoVal = (actualCount > 0) ? String.valueOf(actualCount) : null;

                Boolean isChanged = false;
                if (sb.Additional_Car_Parking_No__c != newNoVal) {
                    sb.Additional_Car_Parking_No__c = newNoVal;
                    isChanged = true;
                }
                if (actualCount == 0 && (sb.Additional_Car_Parking_Amount__c != 0 && sb.Additional_Car_Parking_Amount__c != null)) {
                    sb.Additional_Car_Parking_Amount__c = 0;
                    isChanged = true;
                }

                if (isChanged) {
                    bookingsToUpdate.add(sb);
                }
            }

            if (!bookingsToUpdate.isEmpty()) {
                update bookingsToUpdate;
            }
        } finally {
            isExecuting = false;
        }
    }

    public static void recalculateInventoryParkingSlots(Set<Id> inventoryIds) {
        if (inventoryIds == null || inventoryIds.isEmpty() || isExecutingInventory) {
            return;
        }

        isExecutingInventory = true;
        try {
            Map<Id, Integer> invSlotCountMap = new Map<Id, Integer>();
            for (Id invId : inventoryIds) {
                if (invId != null) {
                    invSlotCountMap.put(invId, 0);
                }
            }

            if (invSlotCountMap.isEmpty()) {
                return;
            }

            for (AggregateResult ar : [
                SELECT Inventory__c invId, COUNT(Id) cnt 
                FROM Car_Parking__c 
                WHERE Inventory__c IN :invSlotCountMap.keySet() 
                  AND Parking_Status__c = 'Allocated' 
                GROUP BY Inventory__c
            ]) {
                invSlotCountMap.put((Id)ar.get('invId'), (Integer)ar.get('cnt'));
            }

            List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();
            for (Inventory__c inv : [
                SELECT Id, Parking_slot__c 
                FROM Inventory__c 
                WHERE Id IN :invSlotCountMap.keySet()
            ]) {
                Integer actualCount = invSlotCountMap.containsKey(inv.Id) ? invSlotCountMap.get(inv.Id) : 0;
                if (inv.Parking_slot__c != actualCount) {
                    inv.Parking_slot__c = actualCount;
                    inventoriesToUpdate.add(inv);
                }
            }

            if (!inventoriesToUpdate.isEmpty()) {
                try {
                    InventoryTriggerHandler.byPassInventoryTrigger = true;
                    update inventoriesToUpdate;
                } finally {
                    InventoryTriggerHandler.byPassInventoryTrigger = false;
                }
            }
        } finally {
            isExecutingInventory = false;
        }
    }
}
