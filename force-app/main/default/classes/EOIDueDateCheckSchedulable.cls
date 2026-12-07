global class EOIDueDateCheckSchedulable implements Schedulable {
    global void execute(SchedulableContext SC) {
        // Instantiate the batch class
        EOIDueDateCheckBatch batch = new EOIDueDateCheckBatch();
        Database.executeBatch(batch, 200);
    }
}