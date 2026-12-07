public class SendPaymentReminderSchd implements Schedulable {
    public void execute(SchedulableContext ctx) {
        SendPaymentReminderBatch batch = new SendPaymentReminderBatch();
        Database.executeBatch(batch, 200);
    }
}