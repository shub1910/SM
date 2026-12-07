public with sharing class AssignmentResourceController {

    // Fetch current availability status based on UserId
    @AuraEnabled(cacheable=true)
    public static String getAvailability(Id userId) {
        Assignment_Resource__c resource = [
            SELECT Availibility__c 
            FROM Assignment_Resource__c 
            WHERE User__c = :userId
            LIMIT 1
        ];
        return resource.Availibility__c;
    }

    // Update availability status based on UserId
    @AuraEnabled
    public static void updateAvailability(Id userId, String availability) {
        system.debug('userId'+userId);
        Assignment_Resource__c resource = [
            SELECT Id, Availibility__c 
            FROM Assignment_Resource__c 
            WHERE User__c = :userId
            LIMIT 1
        ];
        resource.Availibility__c = availability;
        update resource;
    }
}