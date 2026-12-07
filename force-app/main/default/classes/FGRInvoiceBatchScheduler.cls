global class FGRInvoiceBatchScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        FGRInvoiceBatch batch = new FGRInvoiceBatch();
        Database.executeBatch(batch, 200);
    }
}