public with sharing class GenerateURRFLWCController {
    public GenerateURRFLWCController() {

    }

    @AuraEnabled(cacheable=true)
    public static String getCustomerUnitsAndGenerateURRF(String salesBookingId){
        System.debug('salesBookingId ::::: '+salesBookingId);
        String result = 'error';
        Map<Id,Customer_Unit__c> customerUnitMap;
        try {
            customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Sales_Booking__r.Project__r.Project_Code__c FROM Customer_Unit__c WHERE Sales_Booking__c = :salesBookingId]);
            if(!customerUnitMap.isEmpty()){
                CreateDrawloopDoc.createDoc(customerUnitMap.keySet(), customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c,null,null, 'URRF');
            }
            system.debug('customerUnitMap ::::: '+ customerUnitMap);
            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
}