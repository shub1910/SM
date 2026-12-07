public class BuyerTriggerHandler implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) { }
    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id,SObject> newMap) {}
    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap) {}
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap) {
        afterUpdate((List<Buyer__c>) newList, (Map<Id, Buyer__c>) oldMap);
    }
    public void executeBeforeDeleteTrigger(Map<Id,SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id,SObject> oldMap) {}


    public static void afterUpdate(List<Buyer__c> newList, Map<Id, Buyer__c> oldMap){   
        handleKycStatusSync(newList, oldMap);
    }

    private static void handleKycStatusSync(List<Buyer__c> newList, Map<Id, Buyer__c> oldMap) {

        try {     
        // Collect buyers whose status has changed to 'KYC Rejected'
        List<Buyer__c> rejectedBuyers = new List<Buyer__c>();
        List<String> buyerStatuses = new List<String>{'KYC Approved', 'KYC Rejected', 'KYC On Hold'};
        for (Buyer__c buyer : newList) {
            Buyer__c oldBuyer = oldMap.get(buyer.Id);
            if(buyerStatuses.contains(buyer.KYC_Approval_Status__c)){
                if (buyer.KYC_Approval_Status__c != oldBuyer.KYC_Approval_Status__c ) {
                    rejectedBuyers.add(buyer);
                }
            }
        }

        if (rejectedBuyers.isEmpty()) {
            return; // No relevant buyers to process
        }

        // Step 1: Get related Sales Booking IDs for the rejected buyers
        Set<Id> salesBookingIds = new Set<Id>();
        for (Buyer__c buyer : rejectedBuyers) {
            if (buyer.Sales_Booking__c != null) {
                salesBookingIds.add(buyer.Sales_Booking__c);
            }
        }

        // Step 2: Query related Booking Batches
        Map<Id, Id> salesBookingToBatchMap = new Map<Id, Id>();
        for (Sales_Booking__c salesBooking : [
            SELECT Id, Booking_Batch__c 
            FROM Sales_Booking__c 
            WHERE Id IN :salesBookingIds
        ]) {
            if (salesBooking.Booking_Batch__c != null) {
                salesBookingToBatchMap.put(salesBooking.Id, salesBooking.Booking_Batch__c);
            }
        }

        if (salesBookingToBatchMap.isEmpty()) {
            return; // No booking batches related to the rejected buyers
        }

        // Step 3: Find all Sales Bookings related to the booking batches
        Set<Id> allSalesBookingIds = new Set<Id>();
        for (Sales_Booking__c salesBooking : [
            SELECT Id 
            FROM Sales_Booking__c 
            WHERE Booking_Batch__c IN :salesBookingToBatchMap.values()
        ]) {
            allSalesBookingIds.add(salesBooking.Id);
        }

        // Step 4: Find all Buyers related to the Sales Bookings
        Map<Id, List<Buyer__c>> salesBookingToBuyersMap = new Map<Id, List<Buyer__c>>();
        for (Buyer__c buyer : [
            SELECT Id, Sales_Booking__c, KYC_Approval_Status__c , Email__c
            FROM Buyer__c 
            WHERE Sales_Booking__c IN :allSalesBookingIds
        ]) {
            if (!salesBookingToBuyersMap.containsKey(buyer.Sales_Booking__c)) {
                salesBookingToBuyersMap.put(buyer.Sales_Booking__c, new List<Buyer__c>());
            }
            salesBookingToBuyersMap.get(buyer.Sales_Booking__c).add(buyer);
        }

        // Step 5: Update statuses of related buyers
        List<Buyer__c> buyersToUpdate = new List<Buyer__c>();
        for (Id salesBookingId : salesBookingToBuyersMap.keySet()) {
            List<Buyer__c> relatedBuyers = salesBookingToBuyersMap.get(salesBookingId);
            for (Buyer__c buyer : relatedBuyers) {
                for (Buyer__c rejectedBuyer : rejectedBuyers) {
                    if (buyer.Email__c == rejectedBuyer.Email__c) { 
                        buyer.KYC_Approval_Status__c = rejectedBuyer.KYC_Approval_Status__c;
                        buyersToUpdate.add(buyer);
                        break;
                    }
                }
            }
        }

        // Update the related buyers
        if (!buyersToUpdate.isEmpty()) {
            update buyersToUpdate;
        }

    } catch (Exception e) {
        System.debug('Error at line: ' + e.getLineNumber() + ' Message: ' + e.getMessage());
        Logger.createLog('EXCEPTION', null, e, null,null, 'Failure',null);
        throw e;
    }

    }
}