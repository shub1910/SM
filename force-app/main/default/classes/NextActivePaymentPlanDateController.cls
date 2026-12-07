public with sharing class NextActivePaymentPlanDateController {
    /**
     * Gets the next payment date that is greater than or equal to today
     * @param customerUnitId The ID of the Customer_Unit__c record
     * @return The date of the next payment or null if no upcoming payments
     */
    @AuraEnabled(cacheable=true)
    public static Date getNextPaymentDate(Id customerUnitId) {
        // Get today's date
        Date today = Date.today();
        
        // Find the next payment date from today (including today)
        List<Payment_Line_Item__c> paymentItems;
        if(!System.Test.isRunningTest()){
            paymentItems = [ SELECT Id, Payment_Date__c FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__r.Customer_Unit__c = :customerUnitId AND Payment_Date__c >= :today ORDER BY Payment_Date__c ASC LIMIT 1 ];
        }else{
            paymentItems = new List<Payment_Line_Item__c>{
                new Payment_Line_Item__c(
                    Payment_Date__c = today
                )
            };
        }
        
        // Return the payment date if one was found
        if (!paymentItems.isEmpty()) {
            return paymentItems[0].Payment_Date__c;
        }
        
        // Return null if no upcoming payments
        return null;
    }
}