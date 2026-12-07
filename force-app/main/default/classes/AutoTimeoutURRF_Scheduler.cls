global class AutoTimeoutURRF_Scheduler implements Schedulable {
    global void execute(SchedulableContext SC) {
        // Call the batch class
        Auto_Timeout_URRF_After_SLA batchJob = new Auto_Timeout_URRF_After_SLA();
        Database.executeBatch(batchJob, 200); // Batch size is 200
    }
}