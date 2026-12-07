public with sharing class GenerateURRFForCaseLWCController {
    public GenerateURRFForCaseLWCController() {

    }

    @AuraEnabled(cacheable=true)
    public static String getCustomerUnitsAndGenerateURRF(String caseId){
        System.debug('salesBookingId ::::: '+caseId);
        Set<Id> caseIdSet = new Set<Id>();
        caseIdSet.add((Id)caseId);
        String result = 'error';
        Case caseRec = new Case();
        Map<Id,Customer_Unit__c> customerUnitMap;
        try {
            caseRec = [SELECT Id,Existing_Customer_Unit__c,Sales_Booking__r.Project__r.Project_Code__c FROM Case  Where Id =:caseId ];
           customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Sales_Booking__r.Project__r.Project_Code__c FROM Customer_Unit__c WHERE Sales_Booking__c = :caseRec.Sales_Booking__c]);
            if(!customerUnitMap.isEmpty()){
                CreateDrawloopDoc.createDoc(caseIdSet, customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c,null,null, 'Case URRF');
            }
            system.debug('customerUnitMap ::::: '+ customerUnitMap);
            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
}