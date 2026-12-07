global class ConstructionUpdateToCustomersBatch implements Database.Batchable<SObject>, Database.Stateful {
    Set<Id> projectIds = new Set<Id>();
    Map<Id,Set<String>> projEmailMap = new Map<Id,Set<String>>();
    Boolean testEmailTrigger = Constants.Test_Email_Trigger == 'true';
    String emailDisplayName = Constants.Construction_Update_Email_Display_Name;

    global ConstructionUpdateToCustomersBatch(Set<Id> projIds){
        this.projectIds = projIds;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id, Email__c, Sales_Booking__c,Sales_Booking__r.Project__c,
                        Sales_Booking__r.Project__r.Name,Sales_Booking__r.Project__r.Construction_Update_Email_Template__c
                        FROM Buyer__c WHERE Sales_Booking__r.Project__c IN :projectIds AND Status__c = 'Active'
                        AND Sales_Booking__c != null AND Sales_Booking__r.Deal_Status__c NOT IN :Constants.CONSTRUCT_UPDT_TO_CUST_EXC_DEAL_STS
        ]);
    }

    global void execute(Database.BatchableContext bc, List<Buyer__c> scope) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Map<Id,Set<String>> emailMap = new Map<Id,Set<String>>();
        Map<Id,Buyer__c> sbBuyerProjMap = new Map<Id,Buyer__c>();
        Set<String> projTempSet = new Set<string>();

        for (Buyer__c buy : scope) {
            Id projId = buy.Sales_Booking__r.Project__c;
            if (!projEmailMap.containsKey(projId)) {
                projEmailMap.put(projId, new Set<String>());
            }
            if(!projEmailMap.get(projId).contains(buy.Email__c)){
                Id sbId = buy.Sales_Booking__c;
                projEmailMap.get(projId).add(buy.Email__c);

                if (!emailMap.containsKey(sbId)) {
                    emailMap.put(sbId, new Set<String>());
                }
                emailMap.get(sbId).add(buy.Email__c);

                sbBuyerProjMap.put(sbId, buy);
                projTempSet.add(buy.Sales_Booking__r.Project__r.Construction_Update_Email_Template__c);
            }

            if(testEmailTrigger){
                break;
            }
        }

        Map<String, EmailTemplate> projTempId = new Map<String, EmailTemplate>();
        Set<Id> templateIds = new Set<Id>();
        for(EmailTemplate empT : [SELECT Id, DeveloperName, Subject, HtmlValue FROM EmailTemplate WHERE DeveloperName IN :projTempSet]) {
            projTempId.put(empT.DeveloperName, empT);
            templateIds.add(empT.Id);
        }
        
        Map<Id, List<Attachment>> templateAttachmentMap = new Map<Id, List<Attachment>>();
        for (Attachment att : [SELECT Id, Name, Body, ParentId, ContentType FROM Attachment WHERE ParentId IN :templateIds]) {
            if (!templateAttachmentMap.containsKey(att.ParentId)) {
                templateAttachmentMap.put(att.ParentId, new List<Attachment>());
            }
            templateAttachmentMap.get(att.ParentId).add(att);
        }

        OrgWideEmailAddress oweAdd = [select id,DisplayName,Address from OrgWideEmailAddress where DisplayName =:emailDisplayName limit 1];

        for (Id sbId : emailMap.keySet()) {
            System.debug('emailMap.get(sbId) ==> '+emailMap.get(sbId));
            Buyer__c buy = sbBuyerProjMap.get(sbId);
            String projName = buy.Sales_Booking__r.Project__r.Name;
            String templateName = buy.Sales_Booking__r.Project__r.Construction_Update_Email_Template__c;
            EmailTemplate templateRec = projTempId.get(templateName);

            if (templateRec != null) {
                String subject = templateRec.Subject.replace('{!Project__c.Name}', projName);
                String body = templateRec.HtmlValue.replace('<![CDATA[', '').replace(']]>', '');
                body = body.replace('{!Project__c.Name}', projName);

                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setOrgWideEmailAddressId(oweAdd.Id);
                email.setSubject(subject);
                email.setHtmlBody(body);

                if (templateAttachmentMap.containsKey(templateRec.Id)) {
                    List<Messaging.EmailFileAttachment> attachments = new List<Messaging.EmailFileAttachment>();
                    for (Attachment att : templateAttachmentMap.get(templateRec.Id)) {
                        Messaging.EmailFileAttachment file = new Messaging.EmailFileAttachment();
                        file.setFileName(att.Name);
                        file.setBody(att.Body);
                        file.setContentType(att.ContentType);
                        attachments.add(file);
                    }
                    email.setFileAttachments(attachments);
                }//pruthvi--to Attach PDF with third-party declaration if POP reminder email is being sent


                email.setSaveAsActivity(true);
                email.setWhatId(buy.Sales_Booking__c);
                email.setTreatTargetObjectAsRecipient(false);

                if(testEmailTrigger){
                    email.setToAddresses(new List<String>{UserInfo.getUserEmail()});
                }else{
                    email.setToAddresses(new List<String>(emailMap.get(sbId)));
                }
                System.debug(' Sending POP Reminder email to: ' + buy.Email__c);//pruthvi

                emails.add(email);

                if(testEmailTrigger){
                    break;
                }
            }
        }

        if (!emails.isEmpty()) {
            Messaging.SendEmailResult[] results = Messaging.sendEmail(emails, false);
            for (Messaging.SendEmailResult result : results) {
                System.debug('️ Email success: ' + result.isSuccess());
                if (!result.isSuccess()) {
                    for (Messaging.SendEmailError err : result.getErrors()) {
                        System.debug(' Email error: ' + err.getMessage());
                    }
                }
            }
        }

    }

    global void finish(Database.BatchableContext bc) {
        
    }
}