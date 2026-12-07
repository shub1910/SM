global class CTI_PhoneMaskingScheduler implements Schedulable {
    private static final Integer DEFAULT_BATCH_SIZE = 50;
    global void execute(SchedulableContext SC) {
        CTI_PhoneMaskingBatch batch = new CTI_PhoneMaskingBatch('Account', DEFAULT_BATCH_SIZE);
        Database.executeBatch(batch, DEFAULT_BATCH_SIZE);
    }
}