global class EventLogsDeleteBatch implements Database.Batchable<SObject>, Database.Stateful, Schedulable {
	global List<String> errorList = new List<String>();
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id FROM Event_Logs__c WHERE CreatedDate < :System.today().addMonths(-2)]);
    }

    global void execute(Database.BatchableContext bc, List<Event_Logs__c> scope) {
        if(!scope.isEmpty()) {
        	Database.DeleteResult[] results = Database.delete(scope, false);

            for (Database.DeleteResult dr: results) {
                if(!dr.isSuccess()) {
                    for (Database.Error err : dr.getErrors()) {
                        errorList.add('Log ID: ' + dr.getId() + ' - Error: ' +err.getMessage());
                    }
                }
            }
        }
    }

    global void finish(Database.BatchableContext bc) {

    }
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new EventLogsDeleteBatch(), 200);
    }
}