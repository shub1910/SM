public without sharing class SendSPAReminder {
@InvocableMethod(label = 'Send SPA Reminders' description='Send SPA Reminders')
    
    public static void sendSPAReminderFromSb(List<Id> salesBookingIds) {
        set<String> envelopeIds =new set<String>();
        
       List<dfsle__EnvelopeStatus__c> envelope=[SELECT Id,dfsle__DocuSignId__c from dfsle__EnvelopeStatus__c where Customer_Unit__r.Sales_Booking__r.Id IN: salesBookingIds];
   
        if(!envelope.isEmpty()){
           for(dfsle__EnvelopeStatus__c es : envelope){
            envelopeIds.add(es.dfsle__DocuSignId__c);
        } 
        }
        
        if(!envelopeIds.isEmpty()){
              for(String envelopeId:envelopeIds){
         //   dfsle.StatusService.resendEnvelope(dfsle.UUID.parse(envelopeId));
         try {
        dfsle.UUID uuid = dfsle.UUID.parse(envelopeId);
        dfsle.StatusService.resendEnvelope(uuid);
    } catch (Exception e) {
        System.debug('Error resending envelope for ID: ' + envelopeId + ' - ' + e.getMessage());
    }
        }
        }
      
    }
}