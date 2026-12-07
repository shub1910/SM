trigger ContentDocumentLinkTrigger on ContentDocumentLink (after insert) {
    if (Trigger.isAfter && Trigger.isInsert) {
        // Delegate to handler to keep trigger logic-less
        ContentDocumentLinkHandler.handleAfterInsert(Trigger.new);
    }
}