global class InvoiceNotificationPlatformEventsSchedur implements Schedulable {

    global void execute(SchedulableContext sc) {
        InvoiceNotificationsPlatformEventsBatch batch = new InvoiceNotificationsPlatformEventsBatch();
        Database.executeBatch(batch, 200);
    }
}