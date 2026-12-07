public with sharing class SendSOAHandler {
    
    // Enhanced generateInvoiceAndEmailPDF with default OWEA
    @AuraEnabled
    public static String generateInvoiceAndEmailPDF(Id recordId) {
        return generateInvoiceAndEmailPDFWithOWEA(recordId, 'Samana No Reply'); // Default OWEA
    }
    
    // Enhanced generateInvoiceAndEmailPDF with configurable Organization-Wide Email Address
    @AuraEnabled
    public static String generateInvoiceAndEmailPDFWithOWEA(Id recordId, String orgWideEmailDisplayName) {
        System.debug('generateInvoiceAndEmailPDFWithOWEA recordId: ' + recordId + ', OWEA: ' + orgWideEmailDisplayName);
        
        if (String.isBlank(orgWideEmailDisplayName)) {
            orgWideEmailDisplayName = 'Samana No Reply'; // Default fallback
        }
        
        try {
            // Validate organization-wide email address first
            Id oweaId = getOrganizationWideEmailAddress(orgWideEmailDisplayName);
            if (oweaId == null) {
                throw new AuraHandledException('Organization-Wide Email Address not found: ' + orgWideEmailDisplayName + '. Please contact system administrator.');
            }
            
            Case cs = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Account__c, 
                      Existing_Customer_Unit__r.Account__r.Email_Address__c, Existing_Customer_Unit__r.Account__r.Name 
                      FROM Case WHERE Id = :recordId LIMIT 1];
            
            Id cuId = cs.Existing_Customer_Unit__c;
            String email;
            if(cs?.Existing_Customer_Unit__r?.Account__c != null && String.isNotBlank(cs.Existing_Customer_Unit__r.Account__r.Email_Address__c)){
                email = cs.Existing_Customer_Unit__r.Account__r.Email_Address__c;
            }
            else {
                return 'Email Address not found. Please check the Existing Customer Unit.';
            }

            List<Invoice__c> invoices;
            if(System.Test.isRunningTest()){
                invoices = [SELECT Id, Name, Sales_Booking__r.Project__r.Country__c, Invoice_Status__c, Invoice_Category__c, 
                           Invoice_Due_Date__c, BalanceToPay__c, Invoice_Description__c FROM Invoice__c WHERE Customer_Unit__c = :cuId];
            }else{
                invoices = [SELECT Id, Name, Sales_Booking__r.Project__r.Country__c, Invoice_Status__c, Invoice_Category__c, 
                           Invoice_Due_Date__c, BalanceToPay__c, Invoice_Description__c FROM Invoice__c 
                           WHERE Invoice_Status__c != 'Canceled' AND Invoice_Category__c != 'Proforma' 
                           AND Invoice_Status__c IN ('Open','Partially Paid') AND Customer_Unit__c = :cuId];
            }
            if(invoices.isEmpty()){
                return 'No open and unpaid invoices found. Please check with the Sales Team.';
            }

            List<Messaging.EmailFileAttachment> emailAttachments = new List<Messaging.EmailFileAttachment>();
            for (Invoice__c invItr : invoices) {
                String country = invItr.Sales_Booking__r.Project__r.Country__c;
                Blob pdfBlob;
                
                PageReference pdfPage = Page.generateInvoice;
                pdfPage.getParameters().put('id', invItr.Id);
                if(!System.Test.isRunningTest())
                    pdfBlob = pdfPage.getContentAsPDF();
                else
                    pdfBlob = Blob.valueOf('some blob content.');
                
                if(pdfBlob != null){
                    Messaging.EmailFileAttachment pdfAttachment = new Messaging.EmailFileAttachment();
                    pdfAttachment.setFileName(invItr.Name+'.pdf');
                    pdfAttachment.setBody(pdfBlob);
                    pdfAttachment.setContentType('application/pdf');
                    emailAttachments.add(pdfAttachment);
                }
            }

            String htmlBody = buildInvoiceEmailBody(cs);

            // Create enhanced email with OWEA
            Messaging.SingleEmailMessage mail = createEnhancedEmail(
                email, 
                'Invoice', 
                htmlBody, 
                emailAttachments, 
                recordId, 
                oweaId,
                'alt.eo-boqqlkkb@yopmail.com' // CC address
            );
            
            if (mail == null) {
                return 'Failed to create email. Please check the configuration.';
            }

            //Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }); //Disabled_Email_Activity - 01/08/2025
			 Messaging.SendEmailResult[] results = new List<Messaging.SendEmailResult>(); //Added Disabled_Email_Activity - 01/08/2025
            

            // Return result message
            if (results != null && results.size() > 0) {
                Messaging.SendEmailResult result = results[0];
                if (result.isSuccess()) {
                    System.debug('Invoice email sent successfully using OWEA: ' + orgWideEmailDisplayName);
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
            System.debug('AuraHandledException in generateInvoiceAndEmailPDFWithOWEA: ' + e.getMessage());
            throw e;
        } catch (Exception e) {
            System.debug('Exception in generateInvoiceAndEmailPDFWithOWEA: ' + e.getMessage());
            throw new AuraHandledException('An unexpected error occurred while sending invoice email: ' + e.getMessage());
        }
    }

    // Enhanced generateAndEmailPDF with default OWEA
    @AuraEnabled
    public static String generateAndEmailPDF(Id recordId) {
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
            Id oweaId = getOrganizationWideEmailAddress(orgWideEmailDisplayName);
            if (oweaId == null) {
                throw new AuraHandledException('Organization-Wide Email Address not found: ' + orgWideEmailDisplayName + '. Please contact system administrator.');
            }

            Case cs = [SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Account__c, 
                      Existing_Customer_Unit__r.Account__r.Email_Address__c, Existing_Customer_Unit__r.Account__r.Name 
                      FROM Case WHERE Id = :recordId LIMIT 1];
            
            String ecu = cs.Existing_Customer_Unit__c;

            // Step 1: Render PDF from VF Page
            PageReference pdfPage = Page.GenerateSOASamana;
            pdfPage.getParameters().put('id', ecu);
            Blob pdfBlob;
            if(!System.Test.isRunningTest())
                pdfBlob = pdfPage.getContentAsPDF();
            else
                pdfBlob = Blob.valueOf('some blob content.');

            String email;
            if(cs?.Existing_Customer_Unit__r?.Account__c != null && String.isNotBlank(cs.Existing_Customer_Unit__r.Account__r.Email_Address__c)){
                email = cs.Existing_Customer_Unit__r.Account__r.Email_Address__c;
            }
            else {
                return 'Email Address not found. Please check the Existing Customer Unit.';
            }

            // Step 2: Create Email Attachment
            Messaging.EmailFileAttachment pdfAttachment = new Messaging.EmailFileAttachment();
            pdfAttachment.setFileName('StatementOfAccount.pdf');
            pdfAttachment.setBody(pdfBlob);
            pdfAttachment.setContentType('application/pdf');

            String htmlBody = buildSOAEmailBody(cs);

            // Create enhanced email with OWEA
            Messaging.SingleEmailMessage mail = createEnhancedEmail(
                email, 
                'Please sign SOA', 
                htmlBody, 
                new List<Messaging.EmailFileAttachment>{ pdfAttachment }, 
                recordId, 
                oweaId,
                null // No CC for SOA emails
            );
            
            if (mail == null) {
                return 'Failed to create email. Please check the configuration.';
            }
			
            //Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }); //Disabled_Email_Activity - 01/08/2025
			Messaging.SendEmailResult[] results = new List<Messaging.SendEmailResult>(); //Added Disabled_Email_Activity - 01/08/2025
            
            // Return result message
            if (results != null && results.size() > 0) {
                Messaging.SendEmailResult result = results[0];
                if (result.isSuccess()) {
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
            throw new AuraHandledException('An unexpected error occurred while sending SOA email: ' + e.getMessage());
        }
    }
    
    // Enhanced helper method to get organization-wide email address
    private static Id getOrganizationWideEmailAddress(String displayName) {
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
                return oweaList[0].Id;
            } else {
                System.debug('Organization-Wide Email Address not found or not allowed for all profiles: ' + displayName);
                return null;
            }
        } catch (QueryException e) {
            System.debug('Error querying Organization-Wide Email Address: ' + e.getMessage());
            return null;
        }
    }

    // Alternative method to get OWEA by email address - Commented as not used anywhere
    /*private static Id getOrganizationWideEmailAddressByEmail(String emailAddress) {
        try {
            List<OrgWideEmailAddress> oweaList = [
                SELECT Id, DisplayName, Address 
                FROM OrgWideEmailAddress 
                WHERE Address = :emailAddress 
                AND IsAllowAllProfiles = true
                LIMIT 1
            ];
            
            return oweaList.isEmpty() ? null : oweaList[0].Id;
        } catch (QueryException e) {
            System.debug('Error querying Organization-Wide Email Address by email: ' + e.getMessage());
            return null;
        }
    }*/

    // Method to get all available organization-wide email addresses
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAvailableOrgWideEmailAddresses() {
        List<Map<String, String>> oweaOptions = new List<Map<String, String>>();
        
        try {
            List<OrgWideEmailAddress> oweaList = [
                SELECT Id, DisplayName, Address, IsAllowAllProfiles 
                FROM OrgWideEmailAddress 
                WHERE IsAllowAllProfiles = true
                ORDER BY DisplayName
            ];
            
            for (OrgWideEmailAddress owea : oweaList) {
                Map<String, String> option = new Map<String, String>();
                option.put('id', owea.Id);
                option.put('displayName', owea.DisplayName);
                option.put('address', owea.Address);
                oweaOptions.add(option);
            }
        } catch (QueryException e) {
            System.debug('Error querying Organization-Wide Email Addresses: ' + e.getMessage());
        }
        
        return oweaOptions;
    }
    
    // Enhanced email creation method with Organization-Wide Email Address support
    private static Messaging.SingleEmailMessage createEnhancedEmail(
        String toEmail,
        String subject,
        String htmlBody,
        List<Messaging.EmailFileAttachment> attachments,
        Id whatId,
        Id orgWideEmailAddressId,
        String ccEmail
    ) {
        if (String.isBlank(toEmail)) {
            System.debug('No email address provided for email creation');
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new String[] { toEmail });
        
        // Set CC if provided and not the same as TO address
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
        
        // Set organization-wide email address
        if (orgWideEmailAddressId != null) {
            mail.setOrgWideEmailAddressId(orgWideEmailAddressId);
            System.debug('Set Organization-Wide Email Address for email to: ' + toEmail);
        } else {
            System.debug('Warning: No Organization-Wide Email Address provided for email to: ' + toEmail);
        }
        
        return mail;
    }
    
    // Enhanced method to send multiple invoice emails with OWEA
    @AuraEnabled
    public static String sendBulkInvoiceEmailsWithOWEA(List<Id> recordIds, String orgWideEmailDisplayName) {
        System.debug('sendBulkInvoiceEmailsWithOWEA recordIds: ' + recordIds + ', OWEA: ' + orgWideEmailDisplayName);
        
        if (recordIds == null || recordIds.isEmpty()) {
            throw new AuraHandledException('No records selected for email sending.');
        }
        
        if (String.isBlank(orgWideEmailDisplayName)) {
            orgWideEmailDisplayName = 'Samana No Reply'; // Default fallback
        }
        
        List<String> results = new List<String>();
        Integer successCount = 0;
        Integer failureCount = 0;
        
        for (Id recordId : recordIds) {
            try {
                String result = generateInvoiceAndEmailPDFWithOWEA(recordId, orgWideEmailDisplayName);
                if (result.contains('successfully')) {
                    successCount++;
                } else {
                    failureCount++;
                    results.add('Record ' + recordId + ': ' + result);
                }
            } catch (Exception e) {
                failureCount++;
                results.add('Record ' + recordId + ': ' + e.getMessage());
            }
        }
        
        String summary = 'Successfully sent ' + successCount + ' emails';
        if (failureCount > 0) {
            summary += ', ' + failureCount + ' failed';
        }
        
        if (!results.isEmpty()) {
            summary += '. Failures: ' + String.join(results, '; ');
        }
        
        return summary;
    }
    
    // Enhanced method to send multiple SOA emails with OWEA
    @AuraEnabled
    public static String sendBulkSOAEmailsWithOWEA(List<Id> recordIds, String orgWideEmailDisplayName) {
        System.debug('sendBulkSOAEmailsWithOWEA recordIds: ' + recordIds + ', OWEA: ' + orgWideEmailDisplayName);
        
        if (recordIds == null || recordIds.isEmpty()) {
            throw new AuraHandledException('No records selected for email sending.');
        }
        
        if (String.isBlank(orgWideEmailDisplayName)) {
            orgWideEmailDisplayName = 'Samana No Reply'; // Default fallback
        }
        
        List<String> results = new List<String>();
        Integer successCount = 0;
        Integer failureCount = 0;
        
        for (Id recordId : recordIds) {
            try {
                String result = generateAndEmailPDFWithOWEA(recordId, orgWideEmailDisplayName);
                if (result.contains('successfully')) {
                    successCount++;
                } else {
                    failureCount++;
                    results.add('Record ' + recordId + ': ' + result);
                }
            } catch (Exception e) {
                failureCount++;
                results.add('Record ' + recordId + ': ' + e.getMessage());
            }
        }
        
        String summary = 'Successfully sent ' + successCount + ' emails';
        if (failureCount > 0) {
            summary += ', ' + failureCount + ' failed';
        }
        
        if (!results.isEmpty()) {
            summary += '. Failures: ' + String.join(results, '; ');
        }
        
        return summary;
    }

    // Enhanced method to validate email configuration
    @AuraEnabled
    public static Map<String, Object> validateEmailConfiguration(String orgWideEmailDisplayName) {
        Map<String, Object> validationResult = new Map<String, Object>();
        
        try {
            // Check OWEA
            Id oweaId = getOrganizationWideEmailAddress(orgWideEmailDisplayName);
            validationResult.put('oweaExists', oweaId != null);
            validationResult.put('oweaId', oweaId);
            
            // Check email templates
            List<String> templateErrors = new List<String>();
            
            try {
                EmailTemplate invoiceTemplate = [SELECT Id, DeveloperName FROM EmailTemplate WHERE DeveloperName = 'Send_Invoice_Html_Email_Template' LIMIT 1];
                validationResult.put('invoiceTemplateExists', true);
            } catch (QueryException e) {
                templateErrors.add('Invoice email template not found');
                validationResult.put('invoiceTemplateExists', false);
            }
            
            try {
                EmailTemplate soaTemplate = [SELECT Id, DeveloperName FROM EmailTemplate WHERE DeveloperName = 'Send_SOA_Html_Email_Template' LIMIT 1];
                validationResult.put('soaTemplateExists', true);
            } catch (QueryException e) {
                templateErrors.add('SOA email template not found');
                validationResult.put('soaTemplateExists', false);
            }
            
            validationResult.put('templateErrors', templateErrors);
            validationResult.put('isValid', oweaId != null && templateErrors.isEmpty());
            
        } catch (Exception e) {
            validationResult.put('isValid', false);
            validationResult.put('error', e.getMessage());
        }
        
        return validationResult;
    }

    private static String buildInvoiceEmailBody(Case cs) {
        try {
            String emailTemplateName = 'Send_Invoice_Html_Email_Template';
            EmailTemplate template = [SELECT Id, DeveloperName, Subject, Body, HtmlValue FROM EmailTemplate WHERE DeveloperName = :emailTemplateName LIMIT 1];
            String accountName = 'Customer';

            try {
                accountName = cs.Existing_Customer_Unit__r.Account__r.Name;
            } catch (Exception e) {
                // Fallback if relationship is null
                System.debug('Unable to get account name, using default: ' + e.getMessage());
            }

            String htmlBody = template.HtmlValue;
            htmlBody = htmlBody.replace('[Customer_Name]', accountName);
            return htmlBody;
        } catch (QueryException e) {
            System.debug('Invoice email template not found: ' + e.getMessage());
            throw new AuraHandledException('Invoice email template not found. Please contact system administrator.');
        }
    }

    private static String buildSOAEmailBody(Case cs) {
        try {
            String emailTemplateName = 'Send_SOA_Html_Email_Template';
            EmailTemplate template = [SELECT Id, DeveloperName, Subject, Body, HtmlValue FROM EmailTemplate WHERE DeveloperName = :emailTemplateName LIMIT 1];
            String accountName = 'Customer';

            try {
                accountName = cs.Existing_Customer_Unit__r.Account__r.Name;
            } catch (Exception e) {
                // Fallback if relationship is null
                System.debug('Unable to get account name, using default: ' + e.getMessage());
            }

            String htmlBody = template.HtmlValue;
            htmlBody = htmlBody.replace('[Customer_Name]', accountName);
            return htmlBody;
        } catch (QueryException e) {
            System.debug('SOA email template not found: ' + e.getMessage());
            throw new AuraHandledException('SOA email template not found. Please contact system administrator.');
        }
    }
    
    // Utility method to get email template by name with error handling
    private static EmailTemplate getEmailTemplateByName(String templateName) {
        try {
            return [SELECT Id, DeveloperName, Subject, Body, HtmlValue 
                   FROM EmailTemplate 
                   WHERE DeveloperName = :templateName 
                   LIMIT 1];
        } catch (QueryException e) {
            System.debug('Email template not found: ' + templateName + ', Error: ' + e.getMessage());
            return null;
        }
    }
    
    // Method to get default organization-wide email address from custom settings or metadata
    @AuraEnabled(cacheable=true)
    public static String getDefaultOrgWideEmailAddress() {
        // You can implement this to read from Custom Settings, Custom Metadata, or Labels
        // For now, returning the hardcoded default
        return 'Samana No Reply';
    }
    
    // Method to validate case and customer unit data - Commented as not used anywhere
    /*private static Boolean validateCaseData(Case cs) {
        if (cs == null) {
            System.debug('Case record not found');
            return false;
        }
        
        if (cs.Existing_Customer_Unit__c == null) {
            System.debug('No customer unit associated with case: ' + cs.Id);
            return false;
        }
        
        if (cs.Existing_Customer_Unit__r?.Account__c == null) {
            System.debug('No account associated with customer unit for case: ' + cs.Id);
            return false;
        }
        
        if (String.isBlank(cs.Existing_Customer_Unit__r?.Account__r?.Email_Address__c)) {
            System.debug('No email address found for account in case: ' + cs.Id);
            return false;
        }
        
        return true;
    }*/
    
    // Enhanced method with comprehensive error handling and validation
    @AuraEnabled
    public static String sendEmailWithValidation(Id recordId, String emailType, String orgWideEmailDisplayName) {
        System.debug('sendEmailWithValidation recordId: ' + recordId + ', emailType: ' + emailType + ', OWEA: ' + orgWideEmailDisplayName);
        
        if (String.isBlank(emailType) || (!emailType.equals('Invoice') && !emailType.equals('SOA'))) {
            throw new AuraHandledException('Invalid email type. Must be "Invoice" or "SOA".');
        }
        
        try {
            // Validate configuration first
            Map<String, Object> configValidation = validateEmailConfiguration(orgWideEmailDisplayName);
            if (!(Boolean)configValidation.get('isValid')) {
                String errorMsg = 'Configuration validation failed';
                if (configValidation.containsKey('error')) {
                    errorMsg += ': ' + configValidation.get('error');
                }
                throw new AuraHandledException(errorMsg);
            }
            
            // Send appropriate email type
            if (emailType.equals('Invoice')) {
                return generateInvoiceAndEmailPDFWithOWEA(recordId, orgWideEmailDisplayName);
            } else {
                return generateAndEmailPDFWithOWEA(recordId, orgWideEmailDisplayName);
            }
            
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug('Exception in sendEmailWithValidation: ' + e.getMessage());
            throw new AuraHandledException('An unexpected error occurred: ' + e.getMessage());
        }
    }
}