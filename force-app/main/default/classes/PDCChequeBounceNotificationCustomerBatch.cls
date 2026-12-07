public class PDCChequeBounceNotificationCustomerBatch implements Database.Batchable<sObject>,Database.Stateful, Schedulable {
    public Date InvDate = System.today().addDays(5);
    private static final String TEMPLATE_NAME = 'PDC_Bounce_Notification_To_Customer';
    EmailTemplate selectedTemplate;
    Id orgWideEmailAddressId;

    public void execute(SchedulableContext SC) {
        Database.executeBatch(new PDCChequeBounceNotificationCustomerBatch());
    }
    
    public PDCChequeBounceNotificationCustomerBatch(){
        this.initializeData();
    }

    public void initializeData(){
        this.selectedTemplate = [SELECT Id, HtmlValue FROM EmailTemplate WHERE DeveloperName = :TEMPLATE_NAME LIMIT 1];
        List<OrgWideEmailAddress> oweas = [SELECT Id, DisplayName, Address FROM OrgWideEmailAddress LIMIT 1];
        if (oweas.size() > 0 ) {
            this.orgWideEmailAddressId = oweas[0].Id;
        }
    }


    public Database.QueryLocator start(Database.BatchableContext BC){
        System.debug('Inside start');
        String query = 'SELECT Id, Name, Cheque_Date__c, Bank_Name__c, Bounce_Reason__c, Cheque__c, Cheque_Amount__c, Customer_Unit__c, '+
                        'Customer_Unit__r.Account__r.Email_Address__c, Customer_Unit__r.Account__r.Name, '+
                        'Inventory_cheque_status__c, Is_Notified_To_Finance_Team__c FROM PDC__c '+
                        //' WHERE Is_Bounce_Notified_To_Customer__c = false AND Inventory_cheque_status__c =\'Bounce\' AND Customer_Unit__r.Account__c != null';
                        ' WHERE Is_Bounce_Notified_To_Customer__c = false AND Inventory_cheque_status__c =\'Cleared and Bounced\' AND Customer_Unit__r.Account__c != null';

        System.debug('Inside Start query '+query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<PDC__c> pdcList){
        System.debug('Inside Execute');
        System.debug('pdcList'+ pdcList);
        try {
            System.debug('orgWideEmailAddressId'+ this.orgWideEmailAddressId);
            String ccEmailsLabel = System.Label.PDC_Reminder_Emails;
                List<String> ccAddresses = new List<String>();
                if(String.isNotBlank(ccEmailsLabel)) {
                    ccAddresses = ccEmailsLabel.split(',');
                }
            System.debug('ccAddresses'+ ccAddresses);
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            List<PDC__c> pdcsToUpdate = new List<PDC__c>();
            
            for(PDC__c pdc : pdcList) {
                    String contentValue = this.selectedTemplate.HtmlValue;
                    String formattedChequeDate = '';
                    if(pdc.Cheque_Date__c != null) {
                        Datetime dueDateTime = DateTime.newInstance(pdc.Cheque_Date__c.year(), pdc.Cheque_Date__c.month(), pdc.Cheque_Date__c.day());
                        formattedChequeDate = dueDateTime.format('dd') + '-' + dueDateTime.format('MMMM').left(3).toUpperCase() + '-' + dueDateTime.format('yyyy');
                    } 
                    System.debug('formattedChequeDate'+ formattedChequeDate);
                    System.debug('contentValue before '+ contentValue);
                    contentValue = contentValue.replace('{{CustomerName}}', pdc.Customer_Unit__r.Account__r.Name);
                    contentValue = contentValue.replace('{{ChequeDate}}', formattedChequeDate);
                    contentValue = contentValue.replace('{{ChequeNumber}}', pdc.Cheque__c != null ? pdc.Cheque__c : '');
                    contentValue = contentValue.replace('{{ChequeAmount}}', pdc.Cheque_Amount__c != null ? String.valueOf(pdc.Cheque_Amount__c) : '');
                    contentValue = contentValue.replace('{{BounceReason}}', pdc.Bounce_Reason__c != null ? String.valueOf(pdc.Bounce_Reason__c) : '');
                    System.debug('contentValue after '+ contentValue);
                    if(contentValue != null) {
                        Messaging.SingleEmailMessage email = createEmail(pdc, contentValue, ccAddresses, this.orgWideEmailAddressId);
                        if(email != null) {
                            emailsToSend.add(email);
                            pdc.Is_Bounce_Notified_To_Customer__c = true;
                            pdcsToUpdate.add(pdc);
                        }
                    }
            }
            System.debug('emailsToSend '+ emailsToSend);
            System.debug('pdcsToUpdate '+ pdcsToUpdate);
            if(!emailsToSend.isEmpty()) {
                 //Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
            }
            if(!pdcsToUpdate.isEmpty()) {
                update pdcsToUpdate;
            }
        }catch(Exception e) {
            System.debug('Error in PDCChequeBounceNotificationCustomerBatch: ' + e.getMessage());
        }

    }

     public void finish(Database.BatchableContext BC){
        System.debug('Inside finish');
    }

    private Messaging.SingleEmailMessage createEmail(PDC__c pdc, String htmlBody, List<String> ccAddresses, Id orgWideEmailAddressId) {
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);
        mail.setSubject('Check Bounce Notification For- ' + pdc.Name);
        mail.setToAddresses(new String[]{'jayprakash.bharti@dxfuturetech.com'}); 
        //mail.setToAddresses(new String[]{'rohit.nimase@gmail.com'}); 
        //mail.setToAddresses(new String[]{pdc.Customer_Unit__r.Account__r.Email_Address__c});
        
        if(!ccAddresses.isEmpty()) {
            mail.setCcAddresses(ccAddresses);
        }
        
        if (orgWideEmailAddressId != null) {
            mail.setOrgWideEmailAddressId(orgWideEmailAddressId);
        }
        mail.setSaveAsActivity(true);
        
        return mail;
    }
}