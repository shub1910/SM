trigger ContentDocumentTrigger on ContentDocument (before delete) {
    if (Trigger.isBefore && Trigger.isDelete) {
        ContentDocumentTriggerHandler.preventDelete(Trigger.old);
    }
}