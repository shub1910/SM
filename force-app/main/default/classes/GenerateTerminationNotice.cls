public with sharing class GenerateTerminationNotice {
    public GenerateTerminationNotice() {

    }

    @AuraEnabled(cacheable=true)
    public static String generateGenerateTerminationNotice(String customerUnitId){
        System.debug('cuatomerUnitId ::::: '+customerUnitId);
        String result = 'error';
        Map<Id,Customer_Unit__c> customerUnitMap;
        try {
            Id customerUId;
            Schema.SObjectType sobjectType = Id.valueOf(customerUnitId).getSObjectType();
            String sobjectName = sobjectType.getDescribe().getName();
            if(sobjectName == 'Case'){
                Case cs = [SELECT Id, Existing_Customer_Unit__c FROM Case WHERE Id =: customerUnitId];
                customerUId = cs?.Existing_Customer_Unit__c != null ? cs.Existing_Customer_Unit__c : '';
            } else {
                customerUId = customerUnitId;
            }
            customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Sales_Booking__r.Project__r.Project_Code__c, Inventory__r.Unit_Type__c,Inventory__r.Unit_Name__c FROM Customer_Unit__c WHERE Id = :customerUId]);
            system.debug('customerUnitMap ::::: '+ customerUnitMap);
            if(!customerUnitMap.isEmpty()){
                
                CreateDrawloopDoc.createDoc(customerUnitMap.keySet(), customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c, null,null,'Termination Notice');
            }
            
            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
}