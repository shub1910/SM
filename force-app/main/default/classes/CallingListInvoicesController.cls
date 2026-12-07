public without sharing class CallingListInvoicesController {
    @AuraEnabled(cacheable=true)
    public static List<Invoice__c> getRelatedInvoices(Id callingListId) {
        // First get the Customer Unit ID from the Calling List
        Calling_List__c callingList = [
            SELECT Customer_Unit__c 
            FROM Calling_List__c 
            WHERE Id = :callingListId 
            LIMIT 1
        ];
        
        if(callingList == null || callingList.Customer_Unit__c == null) {
            return new List<Invoice__c>();
        }
        
        // Then query the related invoices
        return [
            SELECT Id, Name, Invoice_Due_Date__c, BalanceToPay__c, Invoice_Type__c, 
                   Invoice_Status__c, Invoice_Category__c
            FROM Invoice__c 
            WHERE Customer_Unit__c = :callingList.Customer_Unit__c
            AND Invoice_Status__c != 'Canceled'
            AND Invoice_Category__c != 'Proforma'
            AND BalanceToPay__c > 0
            ORDER BY Invoice_Due_Date__c ASC
        ];
    }
}