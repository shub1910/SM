public without sharing class sendEmailController {
    
    public static OrgWideEmailAddress orgmailids = [SELECT Id, Address, DisplayName FROM 
                                                    OrgWideEmailAddress WHERE DisplayName='Samana No Reply' LIMIT 1];

    
    @InvocableMethod(label='sendEmailToQueues' description='Used to send email to queue members when task was assigned')
    public static void sendEmailToQueueMembers(List<flowInputs> inputs) {
        System.debug(':::send email called:::');
        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessagesToInsert = new List<EmailMessage>();
        String objName = Id.valueOf(inputs[0].recordId).getSObjectType().getDescribe().getName();
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        String body = '';
        
        if (objName == 'Agency_Onboarding__c') {
            body += 'Dear User,' + '<br>';
            body += 'Hope this email finds you well, you have received an agency registration from '+ inputs[0].agencyName + '.' + '<br>';
            body += 'Kindly review the documents for your verification.' + '<br>';
        } else if (objName == 'EOI__c') {
            body += 'Dear User,' + '<br>';
            body += 'Hope this email finds you well, you have received an EOI request.'+ '<br>';
            body += 'Kindly review the EOI details.' + '<br>';
        }
        
        body += '<a href='+ Url.getOrgDomainUrl().toExternalForm() + '/' + inputs[0].recordId+'>Click here to view details</a>'+'<br><br><br>';
        body += 'Regards,' + '<br>';
        body += 'Samana Developments';
        
        for (String emailAdd : inputs[0].userEmailIds) {
            EmailMessage emailMessage = new EmailMessage();
            emailMessage.Email_Sent_Type__c = 'Queue Member Email';
            emailMessage.fromAddress = orgmailids != null ? orgmailids.Address : '';
            emailMessage.fromName = 'Samana';
            emailMessage.toAddress = emailAdd;
            emailMessage.Subject = inputs[0].subject;
            emailMessage.HtmlBody = body;
            emailMessage.Status = '3';
            emailMessage.Agency_Onboarding__c = objName == 'Agency_Onboarding__c' ? inputs[0].recordId : null;
            
            emailMessagesToInsert.add(emailMessage);
        }
        
        if (!inputs[0].userEmailIds.isEmpty()) {
            mail.setToAddresses(inputs[0].userEmailIds);
            if (orgmailids != null) {
                mail.setOrgWideEmailAddressId(orgmailids.Id);
            }
            mail.setSaveAsActivity(true);
            mail.setSubject(inputs[0].subject);
            mail.setHtmlBody(body);
            mails.add(mail);
        }
        
        if(!mails.isEmpty()) {
            try{
                //Messaging.sendEmail(mails); //Disabled_Email_Activity - 01/08/2025
            }Catch(Exception Ex){
                String subject = 'Email Error: Please send manually the following content to toAddress and following is the issue'+ ex.getStackTraceString();
                EmailMessage emailMessage = new EmailMessage();
                emailMessage.Email_Sent_Type__c = 'Approved Email';
                emailMessage.fromAddress = orgmailids.Address;
                emailMessage.fromName = 'Samana';
                emailMessage.toAddress = String.join(inputs[0].userEmailIds, ',');
                emailMessage.Subject = subject ;
                emailMessage.Status = '3';
                emailMessage.HtmlBody = body;
                emailMessage.Agency_Onboarding__c = objName == 'Agency_Onboarding__c' ? inputs[0].recordId : null;
                emailMessagesToInsert.add(emailMessage);
                   
            }
            
            System.debug('==> Email sent successfull!');
            
            if (!emailMessagesToInsert.isEmpty()) {
                insert emailMessagesToInsert;
            }
        }
    }
    
    public class flowInputs {
        @InvocableVariable public List<String> userEmailIds ;
        @InvocableVariable public String recordUrl;
        @InvocableVariable public String subject;
        @InvocableVariable public String recordId;
        @InvocableVariable public String agencyName;
    }
    
}