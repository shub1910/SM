trigger CarParkingTrigger on Car_Parking__c (before insert, after insert, before update, after update, before delete, after delete) {
    TriggerDispatcher.run(new CarParkingTriggerHandler(), 'Car_Parking__c'); 
}