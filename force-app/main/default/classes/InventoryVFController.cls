public class InventoryVFController {
    public String recordId { get; set; }

    // Constructor to capture the record ID from the URL
    public InventoryVFController() {
        // Retrieve the 'id' parameter from the Visualforce page URL
        recordId = ApexPages.currentPage().getParameters().get('id');
        System.debug('Record ID: ' + recordId);

        // Optionally, query the record using the ID (if needed)
        if (recordId != null) {
            // Example: Fetch record details
            // YourObject__c obj = [SELECT Id, Name FROM YourObject__c WHERE Id = :recordId LIMIT 1];
            // System.debug('Queried Record: ' + obj);
        }
    }
}