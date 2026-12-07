global class CampaignCallStatusScheduler implements Schedulable {
    
    global void execute(SchedulableContext context) {
        Database.executeBatch(new CampaignCallStatusBatch(), 200);
    }
}