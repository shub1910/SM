global class FGRPaymentReminderBatch implements Database.Batchable<SObject>, Schedulable {

    private static final String ORG_WIDE_EMAIL = 'noreply@samana-group.com';

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, 
                   Name, 
                   Due_Date__c,
                   FGR_Amount__c, 
                   Fixed_Guaranteed_Returns__c, 
                   Fixed_Guaranteed_Returns__r.Project__r.Name,
                   Fixed_Guaranteed_Returns__r.Sales_Booking__r.SPA_Status__c,
                   Fixed_Guaranteed_Returns__r.Sales_Booking__r.Name,
                   Fixed_Guaranteed_Returns__r.Account__r.Name,
            	   Fixed_Guaranteed_Returns__r.Sales_Booking__r.Project__r.Seller_Name__c
            FROM FGR_Payment_Schedule__c 
            WHERE Due_Date__c = :Date.today().addDays(7)
        ]);
    }

    global void execute(Database.BatchableContext bc, List<FGR_Payment_Schedule__c> scope) {
        
        if (scope.isEmpty()) {
            return;
        }

        List<OrgWideEmailAddress> oweaList = [SELECT Id FROM OrgWideEmailAddress WHERE Address = :ORG_WIDE_EMAIL LIMIT 1];
        
        Id oweaId = !oweaList.isEmpty() ? oweaList[0].Id : null;
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (FGR_Payment_Schedule__c payment : scope) {
            
            String projectName = payment.Fixed_Guaranteed_Returns__r.Project__r.Name != null ? payment.Fixed_Guaranteed_Returns__r.Project__r.Name : null;
            String dueDateStr = payment.Due_Date__c != null ? payment.Due_Date__c.format() : 'N/A';
            String amountStr = payment.FGR_Amount__c != null ? String.valueOf(payment.FGR_Amount__c) : '0.00';
            
            String spaNumber = payment.Fixed_Guaranteed_Returns__r?.Sales_Booking__r?.Name != null ? payment.Fixed_Guaranteed_Returns__r.Sales_Booking__r.Name : 'N/A';
            String spaStatus = payment.Fixed_Guaranteed_Returns__r?.Sales_Booking__r?.SPA_Status__c != null ? payment.Fixed_Guaranteed_Returns__r.Sales_Booking__r.SPA_Status__c : 'N/A';
            String bookingId = payment.Fixed_Guaranteed_Returns__r?.Sales_Booking__r?.Name != null ? payment.Fixed_Guaranteed_Returns__r.Sales_Booking__r.Name : 'N/A';
            String customerName = payment.Fixed_Guaranteed_Returns__r?.Account__r?.Name != null ? payment.Fixed_Guaranteed_Returns__r.Account__r.Name : 'N/A';
            String businessUnit = payment.Fixed_Guaranteed_Returns__r?.Sales_Booking__r?.Project__r?.Seller_Name__c;

            String htmlBody = 'Dear Concerned,<br/><br/>' +
                'The FGR payment for <b>' + projectName + '</b> is due on <b>' + dueDateStr + '</b>.<br/>' +
                'You are requested to prepare the payment or FGR Fund Adjustments accordingly.<br/><br/>' +
                '<b>Details:</b><br/>' +
                '<b>SPA:<b> ' + spaNumber + '<br/>' +
                '<b>SPA Status:<b> ' + spaStatus + '<br/>' +
                '<b>Customer Name:<b> ' + customerName + '<br/>' +
                '<b>Payment Amount:<b> AED ' + amountStr + '<br/><br/>' +
                'Regards,<br/>' +
                '<b>' + businessUnit + '<b>';

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            List<String> toAddresses = System.Label.FGRPaymentEmailRecipients.split(',');
            mail.setToAddresses(toAddresses);
            
            mail.setSubject('FGR Payment Due Reminder');
            mail.setHtmlBody(htmlBody);
            
            if (oweaId != null) {
                mail.setOrgWideEmailAddressId(oweaId);
            }
            
            emails.add(mail);
        }

        if (!emails.isEmpty()) {
            Messaging.SendEmailResult[] results = Messaging.sendEmail(emails, false);
            for (Messaging.SendEmailResult result : results) {
               if (!result.isSuccess()) {
                    for (Messaging.SendEmailError err : result.getErrors()) {
                        System.debug('Email Send Error: ' + err.getMessage());
                    }
                }
            } 
        }
    }

    global void finish(Database.BatchableContext bc) {
    }

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new FGRPaymentReminderBatch(), 200);
    }
}