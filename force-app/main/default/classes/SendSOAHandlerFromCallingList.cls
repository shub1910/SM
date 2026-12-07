public with sharing class SendSOAHandlerFromCallingList {
    
    // Enhanced generateAndEmailPDF with default OWEA
    @AuraEnabled
    public static String generateAndEmailPDF(Id recordId) {
        system.debug('RestContext.request::: '+RestContext.request);
        return generateAndEmailPDFWithOWEA(recordId, 'Samana No Reply'); // Default OWEA
    }
    
    // Enhanced generateAndEmailPDF with configurable Organization-Wide Email Address
    @AuraEnabled
    public static String generateAndEmailPDFWithOWEA(Id recordId, String orgWideEmailDisplayName) {
        System.debug('generateAndEmailPDFWithOWEA recordId: ' + recordId + ', OWEA: ' + orgWideEmailDisplayName);
        
        if (String.isBlank(orgWideEmailDisplayName)) {
            orgWideEmailDisplayName = 'Samana No Reply'; // Default fallback
        }
        
        try {
            // Validate organization-wide email address first
            OrgWideEmailAddress oweaObj = getOrganizationWideEmailAddress(orgWideEmailDisplayName);
            if (oweaObj == null) {
                if(RestContext.request == null){
                    throw new AuraHandledException('Organization-Wide Email Address not found: ' + orgWideEmailDisplayName + '. Please contact system administrator.');
                }else{
                    return 'Organization-Wide Email Address not found: ' + orgWideEmailDisplayName + '. Please contact system administrator.';
                }  
            }
            Id oweaId = oweaObj.Id;
            
            Id customerUnitId;
            Id callingListId;
            String sObjName = recordId.getSObjectType().getDescribe().getName();

             if (sObjName == 'Calling_List__c') {
                  callingListId = recordId;
                  Calling_List__c cl = [SELECT Customer_Unit__c FROM Calling_List__c WHERE Id = :recordId LIMIT 1];
                  customerUnitId = cl.Customer_Unit__c;
             }
             else if (sObjName == 'Customer_Unit__c') {
                   customerUnitId = recordId;
                   callingListId = null; // No calling list associated if invoked from Unit page
   
             }
            
            if (customerUnitId == null) {
             return 'Customer Unit not found for this record.';
            }
            
            Customer_Unit__c cs = [SELECT Id, Sales_Booking__c,Sales_Booking__r.Name,
                                   Account__c, Project__r.Name, Name,
                                   Account__r.Email_Address__c, Account__r.Name 
                                   FROM Customer_Unit__c 
                                   WHERE Id = :customerUnitId LIMIT 1];
            
            String ecu = cs.Id;
            String email;

            
            Set<Id> sbList = new Set<Id>();
            sbList.add(cs.Sales_Booking__c);
            //send email to buyers
             Map<Id, Set<String>> salesBookIdToBuyersMap = new Map<Id, Set<String>>();
             Boolean hasIncompleteBuyer = false;

            for (Buyer__c buyer : [SELECT Id, Name, Email__c, Sales_Booking__c,Account__r.Email_Address__c, Account__c FROM Buyer__c WHERE Sales_Booking__c IN :sbList  and Status__c = 'Active']) {
                // Check if Account lookup is null OR Email is blank
                if (buyer.Account__c == null || String.isBlank(buyer.Account__r.Email_Address__c)) {
                    hasIncompleteBuyer = true;
                    break; // Stop processing immediately
                }
                
                if (!salesBookIdToBuyersMap.containsKey(buyer.Sales_Booking__c)) {
                    salesBookIdToBuyersMap.put(buyer.Sales_Booking__c, new Set<String>());
                }
               
                salesBookIdToBuyersMap.get(buyer.Sales_Booking__c).add(buyer.Account__r.Email_Address__c);
            }

            // Validation logic
            if (hasIncompleteBuyer) {
                return 'Failed to create email. One or more active buyers are missing an Account or Email address.';
            }

            if (!salesBookIdToBuyersMap.containsKey(cs.Sales_Booking__c) || salesBookIdToBuyersMap.get(cs.Sales_Booking__c).isEmpty()) {
               return 'Failed to create email. No active buyers found.';
            }
            
            List<String> toAddressList = (new List<String> (salesBookIdToBuyersMap.get(cs.Sales_Booking__c)));

            
            
            // Step 1: Render PDF from VF Page
            PageReference pdfPage = Page.GenerateSOASamana;
            pdfPage.getParameters().put('id', ecu);
            Blob pdfBlob;
            if(!System.Test.isRunningTest())
                pdfBlob = pdfPage.getContentAsPDF();
            else
                pdfBlob = Blob.valueOf('some blob content.');


            // Step 2: Create Email Attachment
            Messaging.EmailFileAttachment pdfAttachment = new Messaging.EmailFileAttachment();
            pdfAttachment.setFileName('StatementOfAccount.pdf');
            pdfAttachment.setBody(pdfBlob);
            pdfAttachment.setContentType('application/pdf');

            String htmlBody = buildSOAEmailBody(cs);
            String subject = buildSOAEmailSubject(cs);

            // Create enhanced email with OWEA
            Messaging.SingleEmailMessage mail = createEnhancedEmail(
                toAddressList, 
               subject, 
                htmlBody, 
                new List<Messaging.EmailFileAttachment>{ pdfAttachment }, 
                recordId, 
                oweaId,
                null // No CC for SOA emails
            );
            
            if (mail == null) {
               
                return 'Failed to create email. Please check the configuration.';
            }
            Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }); //Disabled_Email_Activity - 01/08/2025
            //Messaging.SendEmailResult[] results = new List<Messaging.SendEmailResult>(); //Added Disabled_Email_Activity - 01/08/2025
            // Return result message
            if (results != null && results.size() > 0) {
                Messaging.SendEmailResult result = results[0];
                if (result.isSuccess()) {
                    
                    EmailMessage em = new EmailMessage();
                    em.Subject = mail.getSubject();
                    em.HtmlBody = mail.getHtmlBody();
                    em.TextBody = mail.getPlainTextBody();
                    
                    em.FromAddress =  getOrganizationWideEmailAddress(orgWideEmailDisplayName).Address;
                    em.ToAddress = (mail.getToAddresses() != null) ? String.join(mail.getToAddresses(), ';') : null;
                    em.CcAddress = (mail.getCcAddresses() != null) ? String.join(mail.getCcAddresses(), ';') : null;
                    
                    em.Status = '3'; 
                    em.Incoming = false;
                    em.MessageDate = System.now();
                    if (callingListId != null) {
                    em.Calling_List__c = callingListId; 
                    }
                    else {
                    em.Customer_Unit__c =  customerUnitId;  
                    }
                    insert em;
                    
                    Attachment emailAttach = new Attachment();
                    emailAttach.Name = 'StatementOfAccount.pdf';
                    emailAttach.Body = pdfBlob;
                    emailAttach.ParentId = em.Id; // Link to the EmailMessage we just created
                    insert emailAttach;
                    System.debug('SOA email sent successfully using OWEA: ' + orgWideEmailDisplayName);
                    return 'Email sent successfully.';
                } else {
                    String errorMsg = '';
                    for (Messaging.SendEmailError error : result.getErrors()) {
                        errorMsg += error.getMessage() + '; ';
                    }
                    return 'Failed to send email: ' + errorMsg;
                }
            } else {
                return 'Unknown error occurred while sending email.';
            }
            
        } catch (AuraHandledException e) {
            System.debug('AuraHandledException in generateAndEmailPDFWithOWEA: ' + e.getMessage());
            throw e;
        } catch (Exception e) {
            System.debug('Exception in generateAndEmailPDFWithOWEA: ' + e.getMessage());
            if(RestContext.request == null){
                throw new AuraHandledException('An unexpected error occurred while sending SOA email: ' + e.getMessage()); 
            }else{
                return 'Exception in generateAndEmailPDFWithOWEA: ' + e.getMessage();
            }
        }
    }
    
    private static OrgWideEmailAddress getOrganizationWideEmailAddress(String displayName) {
        try {
            List<OrgWideEmailAddress> oweaList = [
                SELECT Id, DisplayName, Address, IsAllowAllProfiles 
                FROM OrgWideEmailAddress 
                WHERE DisplayName = :displayName 
                AND IsAllowAllProfiles = true
                LIMIT 1
            ];
            
            if (!oweaList.isEmpty()) {
                System.debug('Using Organization-Wide Email Address: ' + oweaList[0].DisplayName + ' (' + oweaList[0].Address + ')');
                return oweaList[0];
            } else {
                System.debug('Organization-Wide Email Address not found or not allowed for all profiles: ' + displayName);
                return null;
            }
        } catch (QueryException e) {
            System.debug('Error querying Organization-Wide Email Address: ' + e.getMessage());
            return null;
        }
    }
    private static Messaging.SingleEmailMessage createEnhancedEmail(
        List<String> toEmail,
        String subject,
        String htmlBody,
        List<Messaging.EmailFileAttachment> attachments,
        Id whatId,
        Id orgWideEmailAddressId,
        String ccEmail
    ) {
        if (toEmail.isEmpty()) {
            System.debug('No email address provided for email creation');
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toEmail);
        
        if (String.isNotBlank(ccEmail) && !ccEmail.equals(toEmail)) {
            mail.setCcAddresses(new String[] { ccEmail });
        }
        
        mail.setSubject(subject);
        mail.setHtmlBody(htmlBody);
        
        if (attachments != null && !attachments.isEmpty()) {
            mail.setFileAttachments(attachments);
        }
        
        mail.setSaveAsActivity(true);
        mail.setWhatId(whatId);
        
        if (orgWideEmailAddressId != null) {
            if(!test.isRunningTest()){
                mail.setOrgWideEmailAddressId(orgWideEmailAddressId);
            }
                
            System.debug('Set Organization-Wide Email Address for email to: ' + toEmail);
        } else {
            System.debug('Warning: No Organization-Wide Email Address provided for email to: ' + toEmail);
        }
        
        return mail;
    }
    
 
  
    private static String buildSOAEmailBody(Customer_Unit__c cs) {
        try {
            String emailTemplateName = '';
            if (RestContext.request != null) {
                String uri = RestContext.request.requestURI;
                system.debug('uri::: '+uri);
                if (uri != null && uri.toLowerCase().contains('sendsoa')) {
                    emailTemplateName = 'CRM_IVR_Send_SOA_Html_Email_Template';
                }else{
                    emailTemplateName = 'Send_SOA_Html_Email_Template';
                }
            }else{
                emailTemplateName = 'Send_SOA_Html_Email_Template';
            }
            system.debug('emailTemplateName:: '+emailTemplateName);
            EmailTemplate template = [SELECT Id, DeveloperName, Subject, Body, HtmlValue FROM EmailTemplate WHERE DeveloperName = :emailTemplateName LIMIT 1];
            String unitName = '';
            String sbName = '';
            String projectName = cs.Project__r.Name;

            try {
                 sbName = cs.Sales_Booking__r.Name;
                unitName = cs.Name;
            } catch (Exception e) {
                System.debug('Unable to get account name, using default: ' + e.getMessage());
            }

            String htmlBody = template.HtmlValue;
            htmlBody = htmlBody.replace('{!Calling_List__c.Customer_Unit__c}', unitName);
            htmlBody = htmlBody.replace('{!Customer_Unit__c.Project__c}', projectName);
            htmlBody = htmlBody.replace('{!Customer_Unit__c.Sales_Booking__c}', sbName);
            return htmlBody;
        } catch (QueryException e) {
            System.debug('SOA email template not found: ' + e.getMessage());
            throw new AuraHandledException('SOA email template not found. Please contact system administrator.');
        }
    }
    
    private static String buildSOAEmailSubject(Customer_Unit__c cs) {
        try {
            String emailTemplateName = '';
            if (RestContext.request != null) {
                String uri = RestContext.request.requestURI;
                system.debug('uri::: '+uri);
                if (uri != null && uri.toLowerCase().contains('sendsoa')) {
                    emailTemplateName = 'CRM_IVR_Send_SOA_Html_Email_Template';
                }else{
                    emailTemplateName = 'Send_SOA_Html_Email_Template';
                }
            }else{
                emailTemplateName = 'Send_SOA_Html_Email_Template';
            }
            system.debug('emailTemplateName:: '+emailTemplateName);
            EmailTemplate template = [SELECT Id, DeveloperName, Subject, Body, HtmlValue FROM EmailTemplate WHERE DeveloperName = :emailTemplateName LIMIT 1];
            String unitName = '';
            String sbName = '';
            String projectName = cs.Project__r.Name;

            try {
                sbName = cs.Sales_Booking__r.Name;
                unitName = cs.Name;
            } catch (Exception e) {
                System.debug('Unable to get account name, using default: ' + e.getMessage());
            }
            String subject = template.Subject;
            subject = subject.replace('{!Calling_List__c.Customer_Unit__c}', unitName);
            subject = subject.replace('{!Customer_Unit__c.Project__c}', projectName);
            subject = subject.replace('{!Customer_Unit__c.Sales_Booking__c}', sbName);
            return subject;
        } catch (QueryException e) {
            System.debug('SOA email template not found: ' + e.getMessage());
            throw new AuraHandledException('SOA email template not found. Please contact system administrator.');
        }
    }
    @AuraEnabled(cacheable=true)
    public static String getDefaultOrgWideEmailAddress() {
        return 'Samana No Reply';
    }
}