global class docuSignServiceHandlerScheduler implements Schedulable {
    global void execute(SchedulableContext SC) {
        // Call the batch class
        //docuSignServiceHandlerBatch batchJob = new docuSignServiceHandlerBatch();
        //Database.executeBatch(batchJob, 1); // Batch size is 200
    }
}