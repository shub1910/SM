public class assignmentSBHandler {
    @InvocableMethod(label='Create Resale Fund Transfer')
    public static void createResaleFT(List<Id> recordIds) {
        if (!recordIds.isEmpty()) {
            Set<String> invoiceTypes = new Set<String>{'Installment','Oqood Fee','Admin Fee','Payment plan Invoices'};
            Id bookingId = recordIds[0];
            Case cs = [SELECT Id, Sales_Booking__c, New_Sales_Booking__c, New_Customer_Unit__c, Existing_Customer_Unit__c, RecordTypeId, Sales_Booking__r.Name, Excess_Fund__c FROM Case WHERE New_Sales_Booking__c =:bookingId AND RecordType.DeveloperName = 'Assignment' AND Status = 'Closed' ORDER BY CreatedDate DESC LIMIT 1]; // Added Excess_Fund__c - Akshay
            system.debug('cs---'+cs);
            String jobId = System.enqueueJob(new assignmentQueueableHandler(cs));
        }
    }
}