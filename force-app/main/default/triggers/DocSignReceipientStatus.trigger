trigger DocSignReceipientStatus on dfsle__RecipientStatus__c (before insert, after insert, after update) {
    System.debug('DEBUG: Trigger.new: ' + JSON.serialize(Trigger.new));
    if(Trigger.isAfter && Trigger.isInsert) {
        new DocuSignRecipientStatusHandler().handleAfterInsert(Trigger.new);
    }

        if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        AgencyAgreementDocuSignStatusHandler.handleRecipientStatus(Trigger.new);
    }
}