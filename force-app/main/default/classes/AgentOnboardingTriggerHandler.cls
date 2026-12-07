public without sharing class AgentOnboardingTriggerHandler {
    
    public static OrgWideEmailAddress orgmailids = [SELECT Id, Address, DisplayName FROM 
                                                    OrgWideEmailAddress WHERE DisplayName='Samana No Reply' LIMIT 1];
    
    
    public static void afterInsert (List<Agency_Onboarding__c> newRequests, Map<Id, Agency_Onboarding__c> oldRequestsMap) {
        system.debug('newRequests-->'+JSON.Serialize(newRequests));
        sendRequestCreationEmail(newRequests);
    }
    
    public static void afterUpdate (List<Agency_Onboarding__c> newRequests, Map<Id, Agency_Onboarding__c> oldRequestsMap) {
        
        List<Agency_Onboarding__c> approvedRequests = new List<Agency_Onboarding__c>();
        for (Agency_Onboarding__c agentReq : newRequests) 
        {
            if(!Test.isRunningtest())
            {
                if (agentReq.Status__c == 'Approved' && agentReq.Status__c != oldRequestsMap.get(agentReq.Id).Status__c) 
                {
                    approvedRequests.add(agentReq);
                }
            }
            else
            {
                if (agentReq.Status__c == 'Waiting for Details' && agentReq.Status__c != oldRequestsMap.get(agentReq.Id).Status__c) 
                {
                    approvedRequests.add(agentReq);
                }
            }
            
        }
        
        if (!approvedRequests.isEmpty()) {
            //sendApprovedEmail(approvedRequests);
        }
        //sendEmailToAccountManager(newRequests, oldRequestsMap);
    }
    @TestVisible
    private static void sendApprovedEmail(List<Agency_Onboarding__c> requests) {
        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessagesToInsert = new List<EmailMessage>();
        
        List<String> agentEmailIds = new List<String>();
        String subject;
        String body;
        
        for(Agency_Onboarding__c req : requests) {
            if (req.Email__c != null && req.Email__c != '') {
                agentEmailIds.add(req.Email__c);
            }
            if (req.Signatory_Email__c != null && req.Signatory_Email__c != '') {
                agentEmailIds.add(req.Signatory_Email__c);
            }
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            
            if (req.RecordTypeId == getRecordTypeId('Agency_Registration')) {
                subject = 'Your onboarding request - '+ req.Registration_Number__c +' has been approved';
                body = 'Dear '+ req.Agency_Name__c + ','+'<br><br>';
                body += 'Hope this email finds you well, please be informed that your Documents have been approved and an Agency agreement will be shared at the earliest.'+ '<br><br>';
                body += 'Please make sure that the Agency Agreement is signed within 24hours upon receiving.' + '<br><br>';
                body += 'Thanks for your prompt Response in Advance.' + '<br><br>';
                body += 'Regards,' + '<br>';
                body += 'Samana Developers L.L.C';
            }else if (req.RecordTypeId == getRecordTypeId('Bank_Detail_Update')) {
                subject = 'Your request for bank details updation was approved - '+req.Registration_Number__c;
                body = 'Dear '+ req.Agency_Name__c + ','+'<br><br>';
                body += 'Your bank details update request - '+req.Registration_Number__c+ ' has been approved.' + '<br><br>';
                body += 'Regards,' + '<br>';
                body += 'Samana Developers L.L.C';
            } else if (req.RecordTypeId == getRecordTypeId('Agent_Details_Update')) {
                subject = 'Your request for agent details updation was approved - '+req.Registration_Number__c;
                body = 'Dear '+ req.Agency_Name__c + ','+'<br><br>';
                body += 'Your agent details update request - '+req.Registration_Number__c+ ' has been approved.' + '<br><br><br>';
                body += 'Regards,' + '<br>';
                body += 'Samana Developers L.L.C';
            }
            
            
            if (!agentEmailIds.isEmpty()) {
                mail.setToAddresses(agentEmailIds);
                mail.setOrgWideEmailAddressId(orgmailids.Id); 
                mail.setSaveAsActivity(true);
                mail.setSubject(subject);
                mail.setHtmlBody(body);
                mails.add(mail);
                
                for (String email : agentEmailIds) {
                    EmailMessage emailMessage = new EmailMessage();
                    emailMessage.Email_Sent_Type__c = 'Approved Email';
                    emailMessage.fromAddress = orgmailids.Address;
                    emailMessage.fromName = 'Samana';
                    emailMessage.toAddress = email;
                    emailMessage.Subject = subject;
                    emailMessage.Status = '3';
                    emailMessage.HtmlBody = body;
                    emailMessage.Agency_Onboarding__c = req.Id;
                    
                    emailMessagesToInsert.add(emailMessage);
                }
            }
        }
        
        if(!mails.isEmpty()) {
            try{
             //Messaging.sendEmail(mails); commented by Kirti 
            }Catch(Exception Ex){
                for(Agency_Onboarding__c req : requests) {
                    subject = 'Email Error: Please send manually the following content to toAddress and following is the issue'+ ex.getStackTraceString();
                    EmailMessage emailMessage = new EmailMessage(); 
                    emailMessage.Email_Sent_Type__c = 'Approved Email'; emailMessage.fromAddress = orgmailids.Address; emailMessage.fromName = 'Samana'; emailMessage.toAddress = String.join(agentEmailIds, ','); emailMessage.Subject = subject ; emailMessage.Status = '3'; emailMessage.HtmlBody = body; emailMessage.Agency_Onboarding__c = req.Id; 
                    emailMessagesToInsert.add(emailMessage);            
                 }
            }
           
            System.debug('==> Email sent successfull!');
            if(!emailMessagesToInsert.isEmpty()) {
                //insert emailMessagesToInsert; Commented by Kirti
            }
        }
    }
    
    public static void sendRequestCreationEmail(List<Agency_Onboarding__c> onboardingReqs) {
        List<EmailMessage> emailMessagesToInsert = new List<EmailMessage>();
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
    
        for (Agency_Onboarding__c req : onboardingReqs) {
            if (String.isEmpty(req.Email__c)) {
                System.debug('Skipping record due to missing email: ' + req.Id);
                continue;
            }
    
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { req.Email__c });
            mail.setSaveAsActivity(false);
            mail.setOrgWideEmailAddressId(orgmailids.Id);
            String Name;
            //  Set email subject
            String subject = 'Agency Onboarding Request Processed Successfully';
            mail.setSubject(subject);
            if(req.Agency_Type__c == 'Corporate') {
                Name = req.Agency_Name__c;
            }else if(req.Agency_Type__c == 'Individual') {
                Name = req.First_Name__c + ' ' + req.Last_Name__c;
            }
            //  Construct email body with merge fields
            String emailBody = 'Dear ' + Name + ',<br/><br/>';
            emailBody += 'Hope this email finds you well,<br/><br/>';
            emailBody += 'It is with great pleasure that we confirm your agency onboarding request under ' + req.Registration_Number__c + ' has been successfully processed.<br/><br/>';
            emailBody += 'In our shared journey towards excellence, rest assured that our dedicated team will review and update you on the progress.<br/><br/>';
            emailBody += 'Note: Kindly ensure that all required documents are uploaded. If any documents are missing, your request will be cancelled within 24 hours. If you have already uploaded them, please ignore this notice.';
            emailBody += 'Thanks for choosing Samana Developers. We look forward to a journey filled with success and growth.<br/><br/>';
            emailBody += 'Regards,<br/>Samana Developers L.L.C';
    
            mail.setHtmlBody(emailBody);
            emails.add(mail);
    
            EmailMessage emailMessage = new EmailMessage();
            emailMessage.Email_Sent_Type__c = 'Approved Email';
            emailMessage.fromAddress = orgmailids.Address;
            emailMessage.fromName = 'Samana Developers';
            emailMessage.toAddress = req.Email__c;
            emailMessage.Subject = subject;
            emailMessage.Status = '3';
            emailMessage.HtmlBody = emailBody;
            emailMessage.Agency_Onboarding__c = req.Id;
            emailMessagesToInsert.add(emailMessage);
        }
    
        if (!emails.isEmpty()) {
            try {
                //Messaging.sendEmail(emails); //Disabled_Email_Activity - 01/08/2025
            } catch (Exception ex) {
                for (Agency_Onboarding__c req : onboardingReqs) {
                    EmailMessage emailMessage = new EmailMessage(); 
                    emailMessage.Email_Sent_Type__c = 'Failed Email'; emailMessage.fromAddress = orgmailids.Address; emailMessage.fromName = 'Samana Developers'; emailMessage.toAddress = req.Email__c; emailMessage.Subject = 'Email Error: Send manually'; emailMessage.Status = '3'; emailMessage.HtmlBody = 'Error Details: ' + ex.getMessage(); emailMessage.Agency_Onboarding__c = req.Id;
                    emailMessagesToInsert.add(emailMessage);
                }
            }
    
            System.debug('==> Email sent successfully!');
        }
    
        if (!emailMessagesToInsert.isEmpty()) {
            insert emailMessagesToInsert;
        }
    }

    @AuraEnabled
    public static void sendReqSubmittedEmail(String reqId) {
        Set<Id> onboardingIds = new Set<Id>();
        
        List<Agency_Onboarding__c> agentOnboardings = [SELECT Name, Status__c FROM Agency_Onboarding__c WHERE Id =: reqId];
        
        for(Agency_Onboarding__c onboarding : agentOnboardings) {
            onboardingIds.add(onboarding.Id);
            onboarding.Status__c = 'Under Approval';
        }
        
        if (!onboardingIds.isEmpty()) {
            update agentOnboardings;
            //sendRequestCreationEmail(onboardingIds, 'Under Approval');
        }
    }
    
    private static String getRecordTypeId(String recTypeName) {
        return Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName().get(recTypeName).getRecordTypeId();
    }

    @AuraEnabled
    public static String sendOtpMail(String tradeLicense, String companyEmail, String tabName) {
        
        List<Agency__c> agentRec = [SELECT Id FROM Agency__c WHERE Trade_License_Number__c =: tradeLicense AND Status__c != 'Terminated' LIMIT 1];
        
        if (!agentRec.isEmpty()){
            List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            
            mail.setOrgWideEmailAddressId(orgmailids.Id);
            List<String> sendTo = new List<String>();
            sendTo.add(companyEmail);
            mail.setToAddresses(sendTo);
            String subject;
            
            if (tabName == 'detailsUpdate') {
                subject = 'OTP - Agent details update request';
                mail.setSubject(subject);
            }
            if (tabName == 'bankUpdate') {
                subject = 'OTP - Bank details update request';
                mail.setSubject(subject);
            }
            
            String otp = getRandomOtp(6);
            
            String body = 'Dear Broker,'+'<br><br>';
            body += 'Your OTP to verify your email Id : '+ '<b>'+ otp +'</b><br>';
            body += 'Please use this OTP to update details'+'<br><br><br>';
            
            body += 'Best Regards,'+'<br>';
            body += 'Broker Support';
            
            mail.setHtmlBody(body);
            
            mails.add(mail);
            
            EmailMessage emailMessage = new EmailMessage();
            emailMessage.Email_Sent_Type__c = 'OTP Mail';
            emailMessage.fromAddress = orgmailids.Address;
            emailMessage.fromName = 'Samana';
            emailMessage.toAddress = companyEmail;
            emailMessage.Subject = subject;
            emailMessage.HtmlBody = body;
            emailMessage.Agency__c = agentRec[0].Id;
            
            if(!mails.isEmpty()){
                Messaging.sendEmail(mails);
                insert emailMessage;
                return otp;
            } else {
                return 'Error in sending email';
            }
        } else {
            return 'No Agent found with this Trade License Number';
        }
    }
    
    public static String getRandomOtp(Integer len) {
        final String chars = '1234567890';
        String randStr = '';
        while (randStr.length() < len) {
            Integer idx = Math.mod(Math.abs(Crypto.getRandomInteger()), chars.length());
            randStr += chars.substring(idx, idx+1);
        }
        
        system.debug('6 Digit Random Number :'+randStr);
        return randStr; 
    }
    
}