trigger EmailMessageTrigger on EmailMessage (after insert) { //Pruthvi--pruthvi--Email-to-case--Bitrix-23950
    if (Trigger.isAfter && Trigger.isInsert) {
        EmailMessageHandler.handleAfterInsert(Trigger.new);
    }
}