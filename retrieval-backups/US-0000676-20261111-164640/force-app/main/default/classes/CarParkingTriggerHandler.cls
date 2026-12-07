public class CarParkingTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    @testVisible public static Boolean isExecuting {
        get { return CarParkingTriggerHelper.isExecuting; }
        set { CarParkingTriggerHelper.isExecuting = value; }
    }
    @testVisible public static Boolean isExecutingInventory {
        get { return CarParkingTriggerHelper.isExecutingInventory; }
        set { CarParkingTriggerHelper.isExecutingInventory = value; }
    }

    public void executeBeforeInsertTrigger(List<SObject> newList) {}

    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id, SObject> newMap) {
        CarParkingTriggerHelper.handleAfterInsert((List<Car_Parking__c>) newList);
    }

    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        CarParkingTriggerHelper.handleBeforeUpdate((List<Car_Parking__c>) newList, (Map<Id, Car_Parking__c>) oldMap);
    }

    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id, SObject> newMap, Map<Id, SObject> oldMap) {
        CarParkingTriggerHelper.handleAfterUpdate((List<Car_Parking__c>) newList, (Map<Id, Car_Parking__c>) oldMap);
    }

    public void executeBeforeDeleteTrigger(Map<Id, SObject> oldMap) {}

    public void executeAfterDeleteTrigger(Map<Id, SObject> oldMap) {
        if (oldMap != null) {
            CarParkingTriggerHelper.handleAfterDelete((List<Car_Parking__c>) oldMap.values());
        }
    }

    public static void handleBeforeUpdate(List<Car_Parking__c> newList, Map<Id, Car_Parking__c> oldMap) {
        CarParkingTriggerHelper.handleBeforeUpdate(newList, oldMap);
    }

    public static void handleAfterInsert(List<Car_Parking__c> newList) {
        CarParkingTriggerHelper.handleAfterInsert(newList);
    }

    public static void handleAfterUpdate(List<Car_Parking__c> newList, Map<Id, Car_Parking__c> oldMap) {
        CarParkingTriggerHelper.handleAfterUpdate(newList, oldMap);
    }

    public static void handleAfterDelete(List<Car_Parking__c> oldList) {
        CarParkingTriggerHelper.handleAfterDelete(oldList);
    }

    public static void recalculateSalesBookings(Set<Id> bookingIds) {
        CarParkingTriggerHelper.recalculateSalesBookings(bookingIds);
    }

    public static void recalculateInventoryParkingSlots(Set<Id> inventoryIds) {
        CarParkingTriggerHelper.recalculateInventoryParkingSlots(inventoryIds);
    }
}