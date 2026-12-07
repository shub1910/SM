global class NotificationsPlatformEventsBatch implements Database.Batchable<SObject>, Database.Stateful {
    private static String configName = 'DOC_EXPIRY';
    private static String notifyEmails = System.Label.DOC_EXPIRY_NOTIFY_EMAIL;
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        List<Dynamic_SOQL_config__mdt> configs = [
                                                    SELECT SObjectName__c, FieldsAPI__c, Additional_ParamValues__c
                                                    FROM Dynamic_SOQL_config__mdt
                                                    WHERE Used_For__c =:configName 
            										AND Bypass_process__c = false
                                                ];

        if(configs.isEmpty()) {
            return null;
        }
    
        Set<String> fieldSet = new Set<String>();
        List<String> whereParts = new List<String>();
    
        Integer days = Integer.valueOf(configs[0].Additional_ParamValues__c);
        Date targetDate = Date.today().addDays(days);
    
        for(Dynamic_SOQL_config__mdt cfg : configs){
            List<String> fields = cfg.FieldsAPI__c.split(',');
            String expiryField = fields[0].trim();
            String numberField = fields[1].trim();
    
            fieldSet.add(expiryField);
            fieldSet.add(numberField);
    
            whereParts.add('(' + expiryField + ' = ' + String.valueOf(targetDate) + ' AND ' + numberField + ' != null)');
        }
        List<String> emailList = new List<String>();

        if(String.isNotBlank(notifyEmails) && notifyEmails != 'ALL'){
            for(String e : notifyEmails.split(',')){
                if(String.isNotBlank(e)){
                emailList.add('\'' + String.escapeSingleQuotes(e.trim()) + '\'');
                }
            }
        }

        String emailFilter = emailList.isEmpty() ? '' : 'Email_Address__c IN (' + String.join(emailList, ',') + ') AND ';

        String finalQuery = 'SELECT Id, Email_Address__c, ' +
                    '(SELECT Id, Project_Name__c FROM Sales_Bookings__r WHERE Deal_Status__c = \'Sold\' LIMIT 1), ' +
                    String.join(new List<String>(fieldSet), ',') +
                    ' FROM ' + configs[0].SObjectName__c +
                    ' WHERE ' + emailFilter +
                    '(' + String.join(whereParts, ' OR ') + ')';
        return Database.getQueryLocator(finalQuery);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<External_Notification__e> events = new List<External_Notification__e>();
        List<Event_Logs__c> logs = new List<Event_Logs__c>();

        List<Dynamic_SOQL_config__mdt> configs = [
                                                    SELECT FieldsAPI__c, Additional_ParamValues__c
                                                    FROM Dynamic_SOQL_config__mdt
                                                    WHERE Used_For__c =:configName
            										AND Bypass_process__c = false
        										];

        Integer days = Integer.valueOf(configs[0].Additional_ParamValues__c);
        Date targetDate = Date.today().addDays(days);

        for(SObject sob: scope){
            List<String> expiringDocs = new List<String>();
			System.debug('1');
            for(Dynamic_SOQL_config__mdt cfg : configs){
                List<String> fields = cfg.FieldsAPI__c.split(',');
                String expiryField = fields[0].trim();
                String numberField = fields[1].trim();

                Date expiryDate = (Date)sob.get(expiryField);
                String numberVal = (String)sob.get(numberField);
				System.debug(expiryDate + ' '+numberVal);
                if(expiryDate == targetDate && String.isNotBlank(numberVal)){
                    expiringDocs.add(numberField.replace('_Number__c','') 
                        + ' ' + numberVal);
                }
            }

            if(!expiringDocs.isEmpty()){
                String projectName = null;
                List<Sales_Booking__c> soldBookings = (List<Sales_Booking__c>)sob.getSObjects('Sales_Bookings__r');
                if(soldBookings != null && !soldBookings.isEmpty()){
                projectName = soldBookings[0].Project_Name__c;
            }

        External_Notification__e pe = new External_Notification__e(
        RecordId__c = sob.Id,
        Event_Type__c = 'Document_Expiry',
        ShortDescription__c = 'Documents expiring in ' + days + ' days',
        Email__c = (String)sob.get('Email_Address__c'),
        ProjectId__c = projectName,
        Message__c = 'Your documents are expiring in ' + days + 
                 ' days: ' + String.join(expiringDocs, ', ')
        );
                
                Event_Logs__c log = new Event_Logs__c(
                    							Name = 'DOCUMENT_EXPIRY', 
                    							Event_Type__c = 'Document_Expiry', 
                    							Message__c = 'Your documents are expiring in ' + days + ' days: ' + String.join(expiringDocs, ', '),
                                                TimeStamp__c = System.now(), 
                    							Short_Description__c = 'Documents expiring in ' + days + ' days',
                    							RecordId__c = sob.Id
                							);

                events.add(pe);
                logs.add(log);
            }
        }

        if(!events.isEmpty()){
            String errorMessage = '';
            try {
            	List<Database.SaveResult> publishResults = EventBus.publish(events);
                for(Database.SaveResult sr: publishResults) {
                    if (!sr.isSuccess()) {
                        errorMessage = sr.getErrors()[0].getMessage();
                        throw new PublishException(errorMessage);
                    }
                }
            	//UnifiedEventHandler.process(events);
                
            } catch(Exception ex) {
                for(Event_Logs__c log: logs) {
                    log.Message__c = log.Message__c + ', Exception: '+ errorMessage;
                }
                
            } finally {
                List<Database.SaveResult> logResults = Database.insert(logs, false);

                for (Integer i = 0; i < logResults.size(); i++) {
                    if(!logResults[i].isSuccess()) {
                        System.debug('Error: ' + logResults[i].getErrors()[0].getMessage());
                    }
                }
            }
        }
    }

    global void finish(Database.BatchableContext bc) {
    }
    
    public class PublishException extends Exception {
    }
}