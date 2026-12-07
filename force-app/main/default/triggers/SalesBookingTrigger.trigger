trigger SalesBookingTrigger on Sales_Booking__c(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerDispatcher.run(new SalesBookingHandler(), 'Sales_Booking__c');
}