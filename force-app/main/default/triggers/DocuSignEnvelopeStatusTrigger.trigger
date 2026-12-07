trigger DocuSignEnvelopeStatusTrigger on dfsle__EnvelopeStatus__c (before insert, before update, after update) {

    SPAStatusHandler handler = new SPAStatusHandler();
    if(Trigger.isBefore && Trigger.isInsert) { System.debug('Inside Before Insert DocuSignEnvelopeStatusTrigger'); handler.handleEnvelopeInsertion(Trigger.new);
    }

    if(Trigger.isBefore && Trigger.isUpdate) {  System.debug('Inside Before Update DocuSignEnvelopeStatusTrigger'); handler.handleEnvelopeInsertion(Trigger.new);
    }

    if(Trigger.isAfter && Trigger.isUpdate) {  System.debug('Inside After Update DocuSignEnvelopeStatusTrigger'); handler.handleEnvelopeStatusChanges(Trigger.new);
    }

}