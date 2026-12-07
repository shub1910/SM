public class SendNeedMoreInfoController {
    
    @AuraEnabled
    public static void createNeedMoreInfoTask(String recordId, String reqDocs, String comments) {
        System.debug('>>>recordId>>'+recordId);
        System.debug('>>>reqDocs>>'+reqDocs);
        System.debug('>>>comments>>'+comments);
        
        Task tsk = new Task();
        tsk.Subject = 'Need More Info';
        tsk.WhatId = recordId;
        tsk.Documents_Required__c = reqDocs;
        tsk.Description = comments;
        tsk.Status = 'Need More Information';
        
        System.debug('>>task>>'+tsk);
        
        insert tsk;
        System.debug('>>after save task>>'+tsk);
        
        if (recordId != null) {
            sendNeedMoreEmail(recordId, reqDocs);
        }
    }
    
    private static void sendNeedMoreEmail(String onboardingId, String reqDocs) {
        Agency_Onboarding__c onboard = [SELECT Id, Email__c, Name, Agency_Name__c FROM Agency_Onboarding__c WHERE Id =: onboardingId LIMIT 1];
        
        //String uploadUrl = 'https://samanadevelopers--partial.sandbox.my.salesforce-sites.com/AgentOnboarding?reqnum='+onboard.Name;
        String uploadUrl = 'https://samanadevelopers.my.salesforce-sites.com/AgentOnboarding?reqnum='+onboard.Name;
        EmailTemplate emailTemp = [SELECT Id, Subject, HtmlValue FROM EmailTemplate WHERE DeveloperName = 'Need_More_Info' LIMIT 1];
        
        List<Messaging.SingleEmailMessage> emailMsgs = new List<Messaging.SingleEmailMessage>();
        
        Messaging.SingleEmailMessage emailMsg = new Messaging.SingleEmailMessage();
        emailMsg.toAddresses = new String[] {onboard.Email__c};
        emailMsg.setSubject(emailTemp.Subject);
        String htmlBody = emailTemp.HtmlValue;
        htmlBody = htmlBody.replace('{!agencyName}', onboard.Agency_Name__c);
        htmlBody = htmlBody.replace('{!DocumentsRequired}', reqDocs);
        htmlBody = htmlBody.replace('{!uploadLink}', uploadUrl);
        
        emailMsg.setHtmlBody(htmlBody);
        emailMsgs.add(emailMsg);
        
        //Messaging.sendEmail(emailMsgs); //Disabled_Email_Activity - 01/08/2025
        
    }
    
}