public class ExpiryScheduler implements Schedulable {

    public void execute(SchedulableContext sc) {

        Expiry_Notification_Config__mdt cfg = [
            SELECT Expiry_Days__c
            FROM Expiry_Notification_Config__mdt
            LIMIT 1
        ];

        
        List<Integer> days = new List<Integer>();

        if (String.isNotBlank(cfg.Expiry_Days__c)) {
            for (String d : cfg.Expiry_Days__c.split(',')) {
                days.add(Integer.valueOf(d.trim()));
            }
        } else {
            days.addAll(new Integer[]{30, 14, 7});
        }
        
        for (Integer d : days) {
            Database.executeBatch(new AgreementExpiryBatch(d), 200);
            Database.executeBatch(new DocumentExpiryBatch(d), 200);
        }
    }
}