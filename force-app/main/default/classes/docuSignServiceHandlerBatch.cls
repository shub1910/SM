public with sharing class docuSignServiceHandlerBatch implements Database.Batchable<SObject>, Database.AllowsCallouts {
    
    public Set<Id> recordIds;

    public docuSignServiceHandlerBatch (Set<Id> customerUnitIdSet) {
        this.recordIds = customerUnitIdSet;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Set<String> statusValues = new Set<String> {'URF Time Out'};
        Set<String> status = new Set<String> {'Sent','Delivered'};
        
        return Database.getQueryLocator([SELECT Id,Docusign_Envelope__c, Customer_Unit__r.Sales_Booking__r.Deal_Status__c , Customer_Unit__c, Customer_Unit__r.Name, 
                                        Customer_Unit__r.Account__r.Name, dfsle__Status__c, dfsle__Reason__c, Docusign_Envelope__r.dfsle__DocuSignId__c, dfsle__DocuSignId__c 
                                        FROM dfsle__EnvelopeStatus__c WHERE dfsle__Status__c IN: status and Customer_Unit__c IN :recordIds
                                        AND (Customer_Unit__r.Sales_Booking__r.Deal_Status__c IN: statusValues)
                                        ORDER BY CreatedDate ASC]);
    }
    
    public void execute(Database.BatchableContext bc, List<dfsle__EnvelopeStatus__c> scope) {
        
        Set<String> docusignEnvelopeIds = new Set<String>();
        List<dfsle__EnvelopeStatus__c> envelopeStatusList = (List<dfsle__EnvelopeStatus__c>)scope;
        for (dfsle__EnvelopeStatus__c ds : envelopeStatusList) {
            String envelopeId = ds.Docusign_Envelope__r?.dfsle__DocuSignId__c != null ? ds.Docusign_Envelope__r?.dfsle__DocuSignId__c : ds.dfsle__DocuSignId__c;
            if (envelopeId != null) { docusignEnvelopeIds.add(envelopeId);
            }
        }
        
        for (String envelopeId : docusignEnvelopeIds) {
            if (!Test.isRunningTest()) {
                dfsle.UUID Envelope = dfsle.UUID.parse(envelopeId);
                dfsle.StatusService.voidEnvelope(Envelope, 'Unit Reservation Form Timed Out Due to Not Signing');
            }
        }
    }
    
    public void finish(Database.BatchableContext bc) {
    }
}