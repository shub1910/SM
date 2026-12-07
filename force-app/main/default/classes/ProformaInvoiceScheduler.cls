public class ProformaInvoiceScheduler implements Schedulable {
    public static Integer BATCH_SIZE = 200;
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new ProformaInvoiceCreatorBatch(), BATCH_SIZE);
    }
}