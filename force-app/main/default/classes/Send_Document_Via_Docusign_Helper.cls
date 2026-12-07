public with sharing class Send_Document_Via_Docusign_Helper {

    @AuraEnabled(cacheable=true)
    public static String getBuyerType(Id bookingId) { 
        
        if (bookingId == null) {
            return null;
        }
        
        List<Buyer__c> buyers = [
            SELECT Buyer_Type__c
            FROM Buyer__c
            WHERE Sales_Booking__c = :bookingId
            LIMIT 1
        ];

        if (buyers.isEmpty()) {
            return 'Unknown';
        }
        return buyers[0].Buyer_Type__c;
    }
}