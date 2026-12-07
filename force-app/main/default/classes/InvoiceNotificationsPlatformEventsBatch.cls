public with sharing class InvoiceNotificationsPlatformEventsBatch implements Database.Batchable<SObject>, Database.Stateful {

    private Set<Date> dueDates;
    private Set<String> dealStatuses;
    private static String notifyEmails = System.Label.DOC_EXPIRY_NOTIFY_EMAIL;

    public InvoiceNotificationsPlatformEventsBatch() {
        this.dueDates = computeDueDatesFromLabel(label.Anacity_InvoiceDueDateOffset);
        this.dealStatuses = new Set<String>{'Sold'};
    }

    private static Set<Date> computeDueDatesFromLabel(String labelvalue) {  
        Set<Date> dueDates = new Set<Date>();
        if (String.isBlank(labelvalue)) return dueDates;
        Date today = Date.today();
        for (String token : labelvalue.split(',')) {
            token = token == null ? '' : token.replaceAll('\\s+', '');
            if (token != '') {          
                    Integer offset = Integer.valueOf(token);
                    dueDates.add(today.addDays(offset));
            }
        }
        return dueDates;
    }

    /* START: Query Invoice__c WITH Sales_Booking__c and Account */
    public Database.QueryLocator start(Database.BatchableContext bc) {

        List<String> emailList = new List<String>();

        if(String.isNotBlank(notifyEmails) && notifyEmails != 'ALL'){
            for(String e : notifyEmails.split(',')){
                if(String.isNotBlank(e)){
                    emailList.add('\'' + String.escapeSingleQuotes(e.trim()) + '\'');
                }
            }
        }

        String emailFilter = emailList.isEmpty() ? '' : 
        ' AND Sales_Booking__r.Account__r.Email_Address__c IN (' + String.join(emailList, ',') + ') ';

        String q =
        'SELECT Id, Invoice_Due_Date__c, Sales_Booking__c,BalanceToPay__c, Sales_Booking__r.List_of_Units__c, Sales_Booking__r.Project_Name__c, Sales_Booking__r.Project__c, Sales_Booking__r.Account__r.Email_Address__c, Sales_Booking__r.Account__c ' +
        'FROM Invoice__c ' +
        'WHERE Invoice_Due_Date__c IN :dueDates ' +
        'AND BalanceToPay__c > 0 ' +
        'AND Sales_Booking__r.Deal_Status__c IN :dealStatuses ' +
        emailFilter;

        return Database.getQueryLocator(q);
    }

    /* EXECUTE */
    public void execute(Database.BatchableContext bc, List<Invoice__c> scope) {
		system.debug('scopelength >>'+ scope.size());
        if (scope.isEmpty()) return;

        Date today = Date.today();
        Map<Id, List<Invoice__c>> invoicesByAccount = new Map<Id, List<Invoice__c>>();
        Map<Id, Integer> offsetByInvoice = new Map<Id, Integer>();
        Set<Id> accountIds = new Set<Id>();

        // Group Invoices by Account via Sales_Booking__c
        for (Invoice__c invoice : scope) {

            Integer offset = invoice.Invoice_Due_Date__c.daysBetween(today);
            offsetByInvoice.put(invoice.Id, offset);

            // Extract account via relationship
			if (invoice.Sales_Booking__r == null ||
				invoice.Sales_Booking__r.Account__c == null) {
				continue;
			}

			Id accId = invoice.Sales_Booking__r.Account__c;
            accountIds.add(accId);

            if (!invoicesByAccount.containsKey(accId)){
                invoicesByAccount.put(accId, new List<Invoice__c>());
			}
            invoicesByAccount.get(accId).add(invoice);
        }

        if (accountIds.isEmpty()) return;



        // Create  Events      
		List<External_Notification__e> eventsToPublish = new List<External_Notification__e>();	
        List<Event_Logs__c> logs = new List<Event_Logs__c>();
        List<Database.SaveResult> peResults;

        for (Id accId : invoicesByAccount.keySet()) {
			
		

            for (Invoice__c invoice : invoicesByAccount.get(accId)) {

                Integer off = offsetByInvoice.get(invoice.Id);
                String ProjectName = invoice.Sales_Booking__r.Project_Name__c;
                String msg;
                if (off == 0) {
                    msg = 'INVOICE is due today';
                } else if (off > 0) {
                    msg = 'INVOICE due in ' + off + ' days';
                } else {
                    msg = 'INVOICE was due ' + Math.abs(off) + ' days ago';
                }

                eventsToPublish.add(new External_Notification__e(
					RecordId__c     = invoice.Id,
                    Event_Type__c = 'Payment_Reminder',
                    ShortDescription__c = msg,
                    Email__c = invoice.Sales_Booking__r.Account__r.Email_Address__c,
                    ProjectId__c = ProjectName,
              	    Message__c     = 'This is a reminder that you have a pending amount of AED ' + invoice.BalanceToPay__c + ' for your unit ' + 
                                    invoice.Sales_Booking__r.List_of_Units__c + ' at ' + invoice.Sales_Booking__r.Project_Name__c + ' as of today. ' +
                                    'We kindly request you to settle this payment at your earliest convenience to avoid any late charges. ' + 
                                    'Please ignore if you have already cleared.'
                ));
                
                Event_Logs__c log = new Event_Logs__c(
                    							Name = 'PAYMENT_REMINDER', 
                    							Event_Type__c = 'Payment_Reminder', 
                    							Message__c = 'This is a reminder that you have a pending amount of AED ' + invoice.BalanceToPay__c + ' for your unit ' + 
                                                            invoice.Sales_Booking__r.List_of_Units__c + ' at ' + invoice.Sales_Booking__r.Project_Name__c + ' as of today. ' +
                                                            'We kindly request you to settle this payment at your earliest convenience to avoid any late charges. ' + 
                                                            'Please ignore if you have already cleared.',
                                                TimeStamp__c = System.now(), 
                    							Short_Description__c = msg,
                    							RecordId__c = invoice.Id,
                    							ObjectId__c = ProjectName
                							);
                logs.add(log);
            }
        }

        if (!eventsToPublish.isEmpty()){
			String errorMessage = '';
            try {
                peResults = EventBus.publish(eventsToPublish);
                for(Database.SaveResult sr: peResults) {
                    if (!sr.isSuccess()) {
                        errorMessage = sr.getErrors()[0].getMessage();
                        throw new PublishException(errorMessage);
                    }
                }
				//UnifiedEventHandler.processcreatelog(eventsToPublish);
                
            } catch(Exception ex) {
                for(Event_Logs__c log: logs) {
                    log.Message__c = log.Message__c + ', Exception: '+ errorMessage;
                }
                
            } finally {
                System.debug(logs.size());
                List<Database.SaveResult> logResults = Database.insert(logs, false);

                for (Integer i = 0; i < logResults.size(); i++) {
                    if(!logResults[i].isSuccess()) {
                        System.debug('Error: ' + logResults[i].getErrors()[0].getMessage());
                    }
                }
            }
		}
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('InvoiceDueNotificationBatch completed.');
    }
        
    public class PublishException extends Exception {
    }
}