public without sharing class LeadQueryUtilDirectSales {
    
    // Constants for queues
    public static final String DEFAULT_QUEUE = 'Default_Queue';
    public static final String DUPLICATE_QUEUE = 'Duplicate_Queue';

    // Constants for filtering
    private static final Set<String> EXCLUDED_RECORD_TYPES = new Set<String>{ 'Person_Lead', 'Business_Lead' };
    private static final Set<String> VALID_STATUSES = new Set<String>{ 'New' };

    public static final Set<String> RR_LEAD_SOURCE = new Set<String>( Label.RR_LEAD_Source.split(',') );



    public static List<Lead> getExistingLeads(Set<String> phoneList, Set<String> countryCodeList, Set<String> emailList) {
        if (phoneList.isEmpty() && emailList.isEmpty()) {
            return new List<Lead>();
        }

        DateTime thirtyDaysAgo = System.now().addDays(-30);

        String query = 
            'SELECT Id, MobilePhone, Email, Lead_Age__c, Status, OwnerId, Duplicate_Lead__c ' +
            'FROM Lead ' +
            'WHERE (Mobile_Country_Code__c IN :countryCodeList ' +
            'AND MobilePhone IN :phoneList ' +
            'AND Email IN :emailList) ' +
            'AND RecordType.DeveloperName NOT IN :EXCLUDED_RECORD_TYPES ' +
            'AND Status IN :VALID_STATUSES ' +
            'AND Duplicate_Lead__c = FALSE ' +
            'AND CreatedDate >= :thirtyDaysAgo';

        return Database.query(query);
    }
}