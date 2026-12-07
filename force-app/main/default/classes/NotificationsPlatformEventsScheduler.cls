global class NotificationsPlatformEventsScheduler implements Schedulable {

    global void execute(SchedulableContext sc) {
        NotificationsPlatformEventsBatch batch = new NotificationsPlatformEventsBatch();
        Database.executeBatch(batch, 200);
    }
}