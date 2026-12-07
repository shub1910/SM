/* Test class : sendEmailControllerTest */

public class SendEmailToQueuesSalesBooking {
    
    @InvocableMethod(label='sendEmailToQueuesSalesBooking' description='Used to send email to queue members when task was assigned')
    public static void sendEmailToQueueMembersSalesBooking(List<flowInputs> inputs) {
        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        
        List<OrgWideEmailAddress> orgmailids = [SELECT Id, Address, DisplayName 
                                                FROM OrgWideEmailAddress 
                                                WHERE DisplayName='NoReply'
                                                AND IsVerified = true
                                                LIMIT 1];
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        String body = 'Dear Team,' + '<br><br>';
        body += 'Below task has been assigned to you for review and confirmation.' + '<br>';
        body += '<a href='+inputs[0].recordUrl+'>Please click here to see details</a>'+'<br><br><br>';
        body += 'Thanks,';
        
        if (!inputs[0].userEmailIds.isEmpty()) {
            mail.setToAddresses(inputs[0].userEmailIds);
            if (orgmailids.size() > 0) {
                mail.setOrgWideEmailAddressId(orgmailids[0].Id);
            }
            mail.setSaveAsActivity(true);
            mail.setSubject(inputs[0].subject);
            mail.setHtmlBody(body);
            mails.add(mail);
        }
        
        if(!mails.isEmpty() && Send_Booking_Assigned_Emails__c.getInstance().Send_Emails__c) {
            //Messaging.sendEmail(mails); //Disabled_Email_Activity - 01/08/2025
            System.debug('==> Email sent successfull!');
        }
    }
    
    public class flowInputs {
        @InvocableVariable public List<String> userEmailIds ;
        @InvocableVariable public String recordUrl;
        @InvocableVariable public String subject;
    }
    
}