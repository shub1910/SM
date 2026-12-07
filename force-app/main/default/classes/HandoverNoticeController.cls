public class HandoverNoticeController {
    @AuraEnabled(cacheable=true)
    public static String generateHandoverNoticeCU(String CUId){
        System.debug('CUId ::::: '+CUId);
        String result = 'error';
        Map<Id,Customer_Unit__c> customerUnitMap;
        try {
            customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Name, Project__r.Project_Code__c FROM Customer_Unit__c WHERE Id = :CUId]);
            if(!customerUnitMap.isEmpty()){
               CreateDrawloopDoc.createDoc(customerUnitMap.keySet(),customerUnitMap.values()[0].Project__r.Project_Code__c  ,null,null, 'Handover Notice');
            }
            system.debug('customerUnitMap ::::: '+ customerUnitMap);
            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
}