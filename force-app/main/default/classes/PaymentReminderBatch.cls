global class PaymentReminderBatch implements Database.Batchable<sObject>, Schedulable {
    
    private static final String TEMPLATE_NAME_BEFORE = 'Payment_Reminder_Tem';
    private static final String TEMPLATE_NAME_AFTER = 'Payment_Reminder_TemPost'; 
             
    /*private String query = 'SELECT Id, Name, Customer_Unit__r.Sales_Booking__c, Customer_Unit__r.Name, ' +
                       'Customer_Unit__r.Project__r.Name, Customer_Unit__c, Customer_Unit__r.Account__c, ' +
                       'Customer_Unit__r.Account__r.Name, Customer_Unit__r.Account__r.Email_Address__c, ' +
                       'Invoice_Due_Date__c,Customer_Unit__r.Outstanding_Amont__c,  ' +
                       'Customer_Unit__r.Building__r.Bank_Name__c, ' +
                       'Customer_Unit__r.Building__r.Bank_Account_Number__c, ' +
                       'Customer_Unit__r.Building__r.Account_IBAN__c, ' +
                       'BalanceToPay__c, on_Due_Remind_Sent__c ' +
                       'FROM Invoice__c WHERE Invoice_Category__c = \'Actual\' and BalanceToPay__c > 0  AND  Invoice_Status__c in :statusToConsider AND Synched__c = true AND Payment_Term__c != null AND Customer_Unit__r.Status__c != \'Cancelled\' AND Payment_Term__r.Selected_Payment_Plan__r.Is_Active__c = true AND Customer_Unit__r.Unit_Active__c = \'Yes\' ' ;
    */
    private String query = 'SELECT Id, Name, Customer_Unit__r.Sales_Booking__c, Customer_Unit__r.Name, ' +
                       'Customer_Unit__r.Project__r.Name, Customer_Unit__c, Customer_Unit__r.Account__c, ' +
                       'Customer_Unit__r.Account__r.Name, Customer_Unit__r.Account__r.Email_Address__c, ' +
                       'Invoice_Due_Date__c,Customer_Unit__r.Outstanding_Amont__c,  ' +
                       'Customer_Unit__r.Building__r.Bank_Name__c, ' +
                       'Customer_Unit__r.Building__r.Bank_Account_Number__c, ' +
                       'Customer_Unit__r.Building__r.Account_IBAN__c, ' +
                       'BalanceToPay__c, on_Due_Remind_Sent__c ' +
                       'FROM Invoice__c WHERE Invoice_Category__c = \'Actual\' and BalanceToPay__c > 0 ' +
                       'AND Invoice_Status__c in :statusToConsider AND Synched__c = true ' +
                       'AND Payment_Term__c != null and Customer_Unit__r.Status__c != \'Cancelled\' ' +
                       'AND Payment_Term__r.Selected_Payment_Plan__r.Is_Active__c = true ' +
                       'AND Customer_Unit__r.Unit_Active__c = \'Yes\'';
    global Database.QueryLocator start(Database.BatchableContext BC) {
       Set<String> statusToConsider = new Set<String>{'Open', 'Partially Paid'};
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext BC, List<Invoice__c> scope) {
        try {
            // Get both email templates
            Map<String, EmailTemplate> templates = new Map<String, EmailTemplate>();
            for(EmailTemplate template : [SELECT Id, DeveloperName, HtmlValue 
                                       FROM EmailTemplate 
                                       WHERE DeveloperName IN (:TEMPLATE_NAME_BEFORE, :TEMPLATE_NAME_AFTER)]) {
                templates.put(template.DeveloperName, template);
            }
            
            // Get CC email addresses from custom label
            String ccEmailsLabel = System.Label.Payment_Reminder_Label;
            List<String> ccAddresses = new List<String>();
            if(String.isNotBlank(ccEmailsLabel)) {
                ccAddresses = ccEmailsLabel.split(',');
                for(Integer i = 0; i < ccAddresses.size(); i++) {
                    ccAddresses[i] = ccAddresses[i].trim();
                }
            }
            
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
            
            for(Invoice__c inv : scope) {
                if(shouldSendReminder(inv)) {
                    // Select template based on due date
                    String templateName = selectTemplateName(inv);
                    EmailTemplate selectedTemplate = templates.get(templateName);
                    
                    if(selectedTemplate != null) {
                        String contentValue = createEmailContent(selectedTemplate.HtmlValue, inv);
                        if(contentValue != null) {
                            Messaging.SingleEmailMessage email = createEmail(inv, contentValue, ccAddresses);
                            if(email != null) {
                                emailsToSend.add(email);
                                updateReminderFlags(inv);
                                invoicesToUpdate.add(inv);
                            }
                        }
                    }
                }
            }
            
            if(!emailsToSend.isEmpty()) {
                //Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
            }
            
            if(!invoicesToUpdate.isEmpty()) {
                update invoicesToUpdate;
            }
            
        } catch(Exception e) {
            System.debug('Error in PaymentReminderBatch: ' + e.getMessage());
        }
    }
    
    private String selectTemplateName(Invoice__c inv) {
        Date dueDate = inv.Invoice_Due_Date__c;
        Date today = System.today();
        Integer daysDiff = dueDate.daysBetween(today);
        
        // Use TEMPLATE_NAME_BEFORE for reminders before due date (-15 and -7 days)
        // Use TEMPLATE_NAME_AFTER for reminders on or after due date (0 and 10 days)
        return (daysDiff < 0) ? TEMPLATE_NAME_BEFORE : TEMPLATE_NAME_AFTER;
    }
    
    private String createEmailContent(String templateContent, Invoice__c inv) {
        String contentValue = templateContent;
        
        // Replace merge fields according to template format
        Map<String, String> replacements = new Map<String, String>{
            '{{CustomerName}}' => inv.Customer_Unit__r.Account__r.Name != null ? 
                                inv.Customer_Unit__r.Account__r.Name : '',
                                
            '{{PaymentAmount}}' => inv.BalanceToPay__c != null ? 
                                 String.valueOf(inv.BalanceToPay__c.setScale(2)) : '',
                                 
            '{{UnitNumber}}' => inv.Customer_Unit__r.Name != null ? 
                               inv.Customer_Unit__r.Name : '',
                               
            '{{ProjectName}}' => inv.Customer_Unit__r.Project__r.Name != null ? 
                                inv.Customer_Unit__r.Project__r.Name : '',
                                
            '{{OverdueAmount}}' => inv.Customer_Unit__r.Outstanding_Amont__c != null ? 
                                 String.valueOf(inv.Customer_Unit__r.Outstanding_Amont__c.setScale(2)) : '',
                                 
            '{{BankName}}' => inv.Customer_Unit__r.Building__r.Bank_Name__c != null ? 
                             inv.Customer_Unit__r.Building__r.Bank_Name__c : '',
                             
            '{{BankAccountNumber}}' => inv.Customer_Unit__r.Building__r.Bank_Account_Number__c != null ? 
                                     inv.Customer_Unit__r.Building__r.Bank_Account_Number__c : '',
                                     
            '{{BankIBAN}}' => inv.Customer_Unit__r.Building__r.Account_IBAN__c != null ? 
                             inv.Customer_Unit__r.Building__r.Account_IBAN__c : ''
        };
        
        // Format date as DD-MMM-YYYY
        if(inv.Invoice_Due_Date__c != null) {
            Datetime dueDateTime = DateTime.newInstance(
                inv.Invoice_Due_Date__c.year(), 
                inv.Invoice_Due_Date__c.month(), 
                inv.Invoice_Due_Date__c.day()
            );
            String formattedDate = dueDateTime.format('dd') + '-' + 
                                 dueDateTime.format('MMMM').left(3).toUpperCase() + '-' + 
                                 dueDateTime.format('yyyy');
            replacements.put('{{DueDate}}', formattedDate);
        } else {
            replacements.put('{{DueDate}}', '');
        }
        
        // Perform all replacements
        for(String key : replacements.keySet()) {
            contentValue = contentValue.replace(key, replacements.get(key));
        }
        
        // Remove the conditional endif tag if present
        contentValue = contentValue.replace('{{/if}}', '');
        
        return contentValue;
    }
    
    private Boolean shouldSendReminder(Invoice__c inv) {
        Date dueDate = inv.Invoice_Due_Date__c;
        Date today = System.today();
        Integer daysDiff = dueDate.daysBetween(today);
        
        return (!inv.on_Due_Remind_Sent__c && daysDiff == 0) || // Due today
               (daysDiff == -15) || // 15 days before
               (daysDiff == -7) ||   // 7 days before
               (daysDiff == 1) ;  
    }
    
    private Messaging.SingleEmailMessage createEmail(Invoice__c inv, String htmlBody, List<String> ccAddresses) {
        if(String.isBlank(inv.Customer_Unit__r.Account__r.Email_Address__c)) {
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);
        mail.setSubject('Payment Reminder - ' + inv.Customer_Unit__r.Project__r.Name);
        mail.setToAddresses(new String[]{inv.Customer_Unit__r.Account__r.Email_Address__c});
        
        if(!ccAddresses.isEmpty()) {
            mail.setCcAddresses(ccAddresses);
        }
        
        mail.setSaveAsActivity(true);
        
        return mail;
    }
    
    private void updateReminderFlags(Invoice__c inv) {
        Date dueDate = inv.Invoice_Due_Date__c;
        Date today = System.today();
        Integer daysDiff = dueDate.daysBetween(today);
        
        if(daysDiff == 0) {
            inv.on_Due_Remind_Sent__c = true;
        }
    }
    
    global void finish(Database.BatchableContext BC) {}
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new PaymentReminderBatch());
    }
}