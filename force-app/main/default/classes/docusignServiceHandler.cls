public class docusignServiceHandler {
    
    public static void voidSBEnvelop(Map<Id,Sales_Booking__c> newMap, Map<Id,Sales_Booking__c> oldMap){
        Set<String> statusValues = new Set<String>{'Cancelled','Auto Cancelled','URF Time Out','Rejected','Auto Rejected'};
            Set<Id> sbIds = new Set<Id>();
        for(Sales_Booking__c sb : newMap.values()){
            if(sb.Deal_Status__c != oldMap.get(sb.Id).Deal_Status__c && statusValues.contains(sb.Deal_Status__c)){
                sbIds.add(sb.Id);
            }
        }
        List<Customer_Unit__c> cuList = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN: sbIds];
        Set<Id> cuIds = new Set<Id>();
        for(Customer_Unit__c cu : cuList){
            cuIds.add(cu.Id);
        }
        voidEnvelopStatus(cuIds, 'Envelope is Voided due to Cancellation of Sales Booking');
    }
    public static void voidEnvelopStatus(Set<Id> recordIds, String msg) {
        List<dfsle__EnvelopeStatus__c> dsfl = [SELECT Id,Docusign_Envelope__c, dfsle__Status__c,dfsle__Reason__c, Docusign_Envelope__r.dfsle__DocuSignId__c 
                                               FROM dfsle__EnvelopeStatus__c WHERE dfsle__SourceId__c != null 
                                               AND dfsle__SourceId__c IN: recordIds AND dfsle__Status__c = 'Sent'];
        Set<String> docusignEnvelopeIds = new Set<String>();
        for(dfsle__EnvelopeStatus__c ds : dsfl){
            docusignEnvelopeIds.add(ds.Docusign_Envelope__r.dfsle__DocuSignId__c);
        }
        for(String envelopeId : docusignEnvelopeIds){
            if(envelopeId != null){
                voidEnvelopFuture(envelopeId, msg);
            }
        }
    }
    @Future(callout = true)
    public static void voidEnvelopFuture(String envelopeId, String msg) {
        if(!Test.isRunningTest()) {
            dfsle.UUID Envelope = dfsle.UUID.parse(envelopeId);
            dfsle.StatusService.voidEnvelope(Envelope, msg);
        }
    }
}