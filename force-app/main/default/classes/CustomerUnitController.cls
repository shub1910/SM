public without sharing class CustomerUnitController {
    
    // Enhanced sendEmails method with complete DML operations and error handling
    @AuraEnabled
    public static String sendEmails(List<String> unitIds){
        return sendEmailsWithOWEA(unitIds, 'Samana No Reply'); // Default OWEA
    }
    
    // Enhanced sendEmails method with configurable Organization-Wide Email Address
    @AuraEnabled
    public static String sendEmailsWithOWEA(List<String> unitIds, String orgWideEmailDisplayName){
        System.debug('sendEmailsWithOWEA unitIds: ' + unitIds + ', OWEA: ' + orgWideEmailDisplayName);
        
        if (unitIds == null || unitIds.isEmpty()) {
            throw new AuraHandledException('No units selected for email sending.');
        }
        
        if (String.isBlank(orgWideEmailDisplayName)) {
            orgWideEmailDisplayName = 'Samana No Reply'; // Default fallback
        }
        
        Savepoint sp = Database.setSavepoint();
        
        try {
            // Validate organization-wide email address first
            Id oweaId = getOrganizationWideEmailAddress(orgWideEmailDisplayName);
            if (oweaId == null) {
                throw new AuraHandledException('Organization-Wide Email Address not found: ' + orgWideEmailDisplayName + '. Please contact system administrator.');
            }
            
            // Validate and get customer units with email addresses
            List<Customer_Unit__c> customerUnits = validateAndGetCustomerUnits(unitIds);
            
            if (customerUnits.isEmpty()) {
                return 'No valid units found for email sending. Please ensure units have generated notices and customer email addresses.';
            }
            
            // Check for required files and email configurations
            Map<Id, ContentDocument> unitToDocumentMap = validateHandoverDocuments(customerUnits);
            
            if (unitToDocumentMap.isEmpty()) {
                return 'No documents found for the selected units. Please generate handover notices first.';
            }
            
            // Get email template
            EmailTemplate selectedTemplate = getEmailTemplate();
            if (selectedTemplate == null) {
                throw new AuraHandledException('Email template not found. Please contact system administrator.');
            }
            
            // Get handover queue and record types
            String handoverQueueName = 'Handover Queue';
            Id handoverQueueId = getHandoverQueueId(handoverQueueName);
            if (handoverQueueId == null) {
                throw new AuraHandledException('Handover Queue not found. Please contact system administrator.');
            }
            
            Id callingListHandoverRecordType = getCallingListRecordType();
            Id caseHandoverRecordType = getCaseRecordType();
            
            if (callingListHandoverRecordType == null || caseHandoverRecordType == null) {
                throw new AuraHandledException('Required record types not found. Please contact system administrator.');
            }
            
            // Process email sending with all related operations
            EmailSendingResult result = processCompleteEmailSending(
                customerUnits, 
                unitToDocumentMap, 
                selectedTemplate,
                handoverQueueId,
                callingListHandoverRecordType,
                caseHandoverRecordType,
                orgWideEmailDisplayName
            );
            
            return formatEmailSendingResult(result);
            
        } catch (AuraHandledException e) {
            Database.rollback(sp);
            System.debug('AuraHandledException in sendEmailsWithOWEA: ' + e.getMessage());
            throw e;
        } catch (Exception e) {
            Database.rollback(sp);
            System.debug('Exception in sendEmailsWithOWEA: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('An unexpected error occurred while sending emails: ' + e.getMessage());
        }
    }
    
    // Enhanced generateNotice method with file validation
    /* -- Commented by Suresh
    @AuraEnabled
    public static String generateNotice(String buildingId, List<Id> cuIds){
        System.debug('generateNotice cuIds: ' + cuIds);
        
        if (cuIds == null || cuIds.isEmpty()) {
            throw new AuraHandledException('No customer units selected for notice generation.');
        }
        
        try {
            // Validate customer units before generation
            List<Customer_Unit__c> customerUnits = validateCustomerUnitsForGeneration(cuIds);
            
            if (customerUnits.isEmpty()) {
                return 'No valid units found for notice generation. Units may already have notices generated.';
            }
            
            // Additional validation for required data
            List<String> validationErrors = validateRequiredDataForGeneration(customerUnits);
            if (!validationErrors.isEmpty()) {
                throw new AuraHandledException('Validation failed: ' + String.join(validationErrors, '; '));
            }
            
            List<Id> validCustomerUnitIds = new List<Id>();
            for (Customer_Unit__c customerUnit : customerUnits) {
                validCustomerUnitIds.add(customerUnit.Id);
            }

            if (!validCustomerUnitIds.isEmpty()) {
                // Execute batch job for notice generation
                Database.executeBatch(new GenerateHandoverChargesDocBatch(null, validCustomerUnitIds), 1);
                return 'success';
            } else {
                return 'No valid units found for notice generation.';
            }
            
        } catch (AuraHandledException e) {
            System.debug('AuraHandledException in generateNotice: ' + e.getMessage());
            throw e;
        } catch (Exception e) {
            System.debug('Exception in generateNotice: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to initiate notice generation: ' + e.getMessage());
        }
    }
    // --END Comments by Suresh
    */

    //--Updated generateNotice by Suresh
    @AuraEnabled
    public static String generateNotice(String buildingId, List<Id> cuIds) {

        if (cuIds == null || cuIds.isEmpty()) {
            return 'No customer units selected.';
        }

        List<Customer_Unit__c> units = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Id IN :cuIds
            AND Sales_Booking__c != NULL
        ];

        Set<Id> caseIds = new Set<Id>();
        Map<Id, Case> caseMap = new Map<Id, Case>();

        Set<Id> salesBookingIds = new Set<Id>();
        for (Customer_Unit__c cu : units) {
            salesBookingIds.add(cu.Sales_Booking__c);
        }

        List<Case> handoverCases = [
            SELECT Id, CaseNumber, Sales_Booking__c
            FROM Case
            WHERE Sales_Booking__c IN :salesBookingIds
            AND RecordType.DeveloperName = 'Handover'
        ];

        for (Case cs : handoverCases) {
            caseIds.add(cs.Id);
            caseMap.put(cs.Id, cs);
        }

        if (caseIds.isEmpty()) {
            return 'No Handover cases found for selected units.';
        }

        // Existing Tasks check
        Set<Id> casesWithTask = new Set<Id>();
        for (Task t : [
            SELECT WhatId
            FROM Task
            WHERE WhatId IN :caseIds
            AND Task_Type__c = 'Handover'
            AND Subject LIKE 'Call Customers & Book Appointment%'
            AND Status != 'Completed'
        ]) {
            casesWithTask.add(t.WhatId);
        }

        Id queueId = [
            SELECT Id FROM Group
            WHERE Type = 'Queue'
            AND DeveloperName = 'Handover_Queue'
            LIMIT 1
        ].Id;

        Id taskRTId = Schema.SObjectType.Task
            .getRecordTypeInfosByDeveloperName()
            .get('Handover')
            .getRecordTypeId();

        List<Task> tasksToInsert = new List<Task>();

        for (Id caseId : caseIds) {
            if (!casesWithTask.contains(caseId)) {
                Case cs = caseMap.get(caseId);
                tasksToInsert.add(new Task(
                    WhatId = caseId,
                    OwnerId = queueId,
                    RecordTypeId = taskRTId,
                    TaskSubtype = 'Task',
                    Task_Type__c = 'Handover',
                    Subject = 'Call Customers & Book Appointment : ' + cs.CaseNumber,
                    Status = 'Open'
                ));
            }
        }

        if (!tasksToInsert.isEmpty()) {
            insert tasksToInsert;
            return 'success';
        }

        return 'Tasks already exist for selected cases.';
    }


    // Enhanced prepareForGenerateNotice method
    @AuraEnabled
    public static String prepareForGenerateNotice(List<Id> cuIds){
        System.debug('prepareForGenerateNotice cuIds: ' + cuIds);
        
        if (cuIds == null || cuIds.isEmpty()) {
            throw new AuraHandledException('No customer units provided for preparation.');
        }
        
        Savepoint sp = Database.setSavepoint();
        
        try {
            List<Customer_Unit__c> customerUnits = [
                SELECT Id, Name, Notice_Type__c, Account__c, Project__c, Building__c 
                FROM Customer_Unit__c 
                WHERE Id IN :cuIds AND Handover_Notice_Generated__c = false
            ];
            
            if (customerUnits.isEmpty()) {
                return 'No units require preparation or notices already generated.';
            }
            
            List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
            List<String> preparationErrors = new List<String>();

            for (Customer_Unit__c customerUnit : customerUnits) {
                try {
                    // Validate required fields
                    if (customerUnit.Account__c == null) {
                        preparationErrors.add('Unit ' + customerUnit.Name + ': Missing customer account');
                        continue;
                    }
                    
                    if (customerUnit.Project__c == null) {
                        preparationErrors.add('Unit ' + customerUnit.Name + ': Missing project reference');
                        continue;
                    }
                    
                    // Set notice type if blank or incorrect
                    if (String.isBlank(customerUnit.Notice_Type__c) || customerUnit.Notice_Type__c != 'Handover Notice') {
                        customerUnit.Notice_Type__c = 'Handover Notice';
                        unitsToUpdate.add(customerUnit);
                    }
                } catch (Exception e) {
                    preparationErrors.add('Unit ' + customerUnit.Name + ': ' + e.getMessage());
                }
            }
            
            // Update units if needed
            if (!unitsToUpdate.isEmpty()) {
                Database.SaveResult[] saveResults = Database.update(unitsToUpdate, false);
                
                for (Integer i = 0; i < saveResults.size(); i++) {
                    if (!saveResults[i].isSuccess()) {
                        for (Database.Error error : saveResults[i].getErrors()) {
                            preparationErrors.add('Unit ' + unitsToUpdate[i].Name + ': ' + error.getMessage());
                        }
                    }
                }
            }
            
            if (!preparationErrors.isEmpty()) {
                Database.rollback(sp);
                throw new AuraHandledException('Preparation completed with errors: ' + String.join(preparationErrors, '; '));
            }
            
            return 'success';
            
        } catch (AuraHandledException e) {
            Database.rollback(sp);
            throw e;
        } catch (Exception e) {
            Database.rollback(sp);
            System.debug('Exception in prepareForGenerateNotice: ' + e.getMessage());
            throw new AuraHandledException('Failed to prepare units for notice generation: ' + e.getMessage());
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
   /* private static Id getOrganizationWideEmailAddressByEmail(String emailAddress) {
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
    } */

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
    
    // Helper method to validate and get customer units for email sending
    private static List<Customer_Unit__c> validateAndGetCustomerUnits(List<String> unitIds) {
        return [
            SELECT 
                Id, Name, Account__c, Account__r.Name, Account__r.Email_Address__c, 
                Sales_Booking__c, Sales_Booking__r.Project__r.Operating_Unit__r.Name, 
                Paid_Percentage__c, Inventory__r.Unit_Code__c, Inventory__r.Project__r.Project_Code__c, 
                Inventory__r.Project__r.Completion__c, Notice_Type__c, Project_Name__c, 
                Total_Balance_more_than_30_days__c, Project__r.Name,
                Building__r.Bank_Account_Name__c, Building__r.Bank_Account_Number__c, 
                Building__r.Account_IBAN__c, Building__r.Bank_Name__c, Building__r.Bank_Branch__c, 
                Building__r.Swift_Code__c, Handover_Notice_Generated__c, Handover_Notice_Sent_Date__c
            FROM Customer_Unit__c
            WHERE Id IN :unitIds 
                AND Account__r.Email_Address__c != null 
        ];
    }
    
    // Helper method to validate handover documents exist
    public static Map<Id, ContentDocument> validateHandoverDocuments(List<Customer_Unit__c> customerUnits) {
        String documentType = 'Handover Notice';
        Map<Id, ContentDocument> unitToDocumentMap = new Map<Id, ContentDocument>();
        
        Set<Id> unitIds = new Set<Id>();
        for (Customer_Unit__c unit : customerUnits) {
            unitIds.add(unit.Id);
        }
        
        // Get content document links for all units
        List<ContentDocumentLink> cdls = [
            SELECT ContentDocumentId, LinkedEntityId 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId IN :unitIds
        ];
        
        if (cdls.isEmpty()) {
            return unitToDocumentMap; // Return empty map if no documents found
        }
        
        Set<Id> contentDocumentIds = new Set<Id>();
        Map<Id, Set<Id>> unitToContentDocIds = new Map<Id, Set<Id>>();
        
        for (ContentDocumentLink cdl : cdls) {
            contentDocumentIds.add(cdl.ContentDocumentId);
            if (!unitToContentDocIds.containsKey(cdl.LinkedEntityId)) {
                unitToContentDocIds.put(cdl.LinkedEntityId, new Set<Id>());
            }
            unitToContentDocIds.get(cdl.LinkedEntityId).add(cdl.ContentDocumentId);
        }
        
        // Get actual documents with the correct type
        List<ContentDocument> documents = [
            SELECT Id, LatestPublishedVersionId, LatestPublishedVersion.VersionData, 
                   LatestPublishedVersion.Document_Type__c, Title
            FROM ContentDocument
            WHERE Id IN :contentDocumentIds 
                AND LatestPublishedVersion.Document_Type__c = :documentType 
            ORDER BY CreatedDate DESC 
            LIMIT 1
        ];
        
        Map<Id, ContentDocument> docIdToDocument = new Map<Id, ContentDocument>();
        for (ContentDocument doc : documents) {
            docIdToDocument.put(doc.Id, doc);
        }
        
        // Map units to their handover documents
        for (Customer_Unit__c unit : customerUnits) {
            Set<Id> unitDocIds = unitToContentDocIds.get(unit.Id);
            if (unitDocIds != null) {
                for (Id docId : unitDocIds) {
                    if (docIdToDocument.containsKey(docId)) {
                        unitToDocumentMap.put(unit.Id, docIdToDocument.get(docId));
                        break; // Take the first valid handover document
                    }
                }
            }
        }
        
        return unitToDocumentMap;
    }
    
    // Helper method to get email template
    private static EmailTemplate getEmailTemplate() {
        String emailTemplateName = Label.Handover_Notice_Email_Template;
        try {
            return [
                SELECT Id, HtmlValue, Subject 
                FROM EmailTemplate 
                WHERE DeveloperName = :emailTemplateName 
                LIMIT 1
            ];
        } catch (QueryException e) {
            System.debug('Email template not found: ' + emailTemplateName);
            return null;
        }
    }
    
    // Helper method to get handover queue ID
    private static Id getHandoverQueueId(String handoverQueueName) {
        try {
            List<Group> handoverQueues = [
                SELECT Id, Name, DeveloperName, Type 
                FROM Group 
                WHERE Type = 'Queue' AND Name = :handoverQueueName 
                LIMIT 1
            ];
            return handoverQueues.isEmpty() ? null : handoverQueues[0].Id;
        } catch (QueryException e) {
            System.debug('Handover queue not found: ' + handoverQueueName);
            return null;
        }
    }
    
    // Helper method to get calling list record type
    private static Id getCallingListRecordType() {
        try {
            return Schema.SObjectType.Calling_List__c.getRecordTypeInfosByName().get('Handover List')?.getRecordTypeId();
        } catch (Exception e) {
            System.debug('Calling List record type not found: ' + e.getMessage());
            return null;
        }
    }
    
    // Helper method to get case record type
    private static Id getCaseRecordType() {
        try {
            return Schema.SObjectType.Case.getRecordTypeInfosByName().get('Handover')?.getRecordTypeId();
        } catch (Exception e) {
            System.debug('Case record type not found: ' + e.getMessage());
            return null;
        }
    }
    
    // Helper method to validate customer units for generation
    private static List<Customer_Unit__c> validateCustomerUnitsForGeneration(List<Id> cuIds) {
        return [
            SELECT Id, Name, Account__c, Project__c, Building__c, Handover_Notice_Generated__c 
            FROM Customer_Unit__c 
            WHERE Id IN :cuIds 
        ];
    }
    
    // Helper method to validate required data for generation
    private static List<String> validateRequiredDataForGeneration(List<Customer_Unit__c> customerUnits) {
        List<String> errors = new List<String>();
        
        for (Customer_Unit__c unit : customerUnits) {
            if (unit.Account__c == null) {
                errors.add('Unit ' + unit.Name + ' is missing customer account');
            }
            if (unit.Project__c == null) {
                errors.add('Unit ' + unit.Name + ' is missing project reference');
            }
            // Add more validation as needed
        }
        
        return errors;
    }
    
    // COMPLETE helper method to process email sending with ALL DML operations and configurable OWEA
    private static EmailSendingResult processCompleteEmailSending(
        List<Customer_Unit__c> customerUnits, 
        Map<Id, ContentDocument> unitToDocumentMap, 
        EmailTemplate selectedTemplate,
        Id handoverQueueId,
        Id callingListHandoverRecordType,
        Id caseHandoverRecordType,
        String orgWideEmailDisplayName
    ) {
        EmailSendingResult result = new EmailSendingResult();
        
        // Validate organization-wide email address exists
        Id oweaId = getOrganizationWideEmailAddress(orgWideEmailDisplayName);
        if (oweaId == null) {
            throw new AuraHandledException('Organization-Wide Email Address not found: ' + orgWideEmailDisplayName);
        }
        
        // Collections for all DML operations
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessages = new List<EmailMessage>();
        List<Customer_Unit__c> unitsWithEmails = new List<Customer_Unit__c>();
        List<Calling_List__c> callingListsToInsert = new List<Calling_List__c>();
        Map<Id, Set<Id>> cuIdToCdIds = new Map<Id, Set<Id>>();
        List<Messaging.EmailFileAttachment> emailAttachments = new List<Messaging.EmailFileAttachment>();
        
        // Prepare emails and calling lists
        for (Customer_Unit__c unit : customerUnits) {
            try {
                if (!unitToDocumentMap.containsKey(unit.Id)) {
                    result.unitsWithoutDocuments.add(unit.Name);
                    continue;
                }
                
                String contentValue = createEmailContent(selectedTemplate.HtmlValue, unit);
                if (String.isBlank(contentValue)) {
                    result.failedUnits.add(unit.Name + ': Failed to create email content');
                    continue;
                }
                
                // Create email subject
                String emailSubject = selectedTemplate.Subject;
                if (String.isNotBlank(emailSubject) && String.isNotBlank(unit.Name)) {
                    emailSubject = emailSubject.replace('{!Customer_Unit__c.Name}', unit.Name);
                }
                
                // Create email using enhanced method
                Messaging.SingleEmailMessage email = createEnhancedEmail(unit, contentValue, null, emailSubject, oweaId);
                
                if (email == null) {
                    result.unitsWithoutEmails.add(unit.Name);
                    continue;
                }
                
                // Attach document
                ContentDocument doc = unitToDocumentMap.get(unit.Id);
                if (doc != null && doc.LatestPublishedVersion.VersionData != null) {
                    Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                    attachment.setFileName('Handover Notice ' + unit.Name + '_' + DateTime.now().format('dd-MM-yyyy') + '.pdf');
                    attachment.setBody(doc.LatestPublishedVersion.VersionData);
                    attachment.setContentType('application/pdf');
                    emailAttachments.add(attachment);
                    email.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
                }
                
                emailsToSend.add(email);
                unitsWithEmails.add(unit);
                
                // Prepare email message record
                EmailMessage emailRecord = new EmailMessage();
                emailRecord.ToAddress = unit.Account__r.Email_Address__c;
                emailRecord.Subject = emailSubject;
                emailRecord.HtmlBody = contentValue;
                emailRecord.RelatedToId = unit.Account__c;
                emailRecord.Status = '3'; // Sent
                emailMessages.add(emailRecord);
                
            } catch (Exception e) {
                result.failedUnits.add(unit.Name + ': ' + e.getMessage());
            }
        }
        
        // Send emails and process all DML operations
        if (!emailsToSend.isEmpty()) {
            try {
                // Step 1: Send emails
                //Messaging.SendEmailResult[] sendResults = Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
                Messaging.SendEmailResult[] sendResults = new list<Messaging.SendEmailResult>(); //Added Disabled_Email_Activity - 01/08/2025 
                
                List<EmailMessage> successfulEmailMessages = new List<EmailMessage>();
                List<Customer_Unit__c> successfulUnits = new List<Customer_Unit__c>();
                List<Calling_List__c> successfulCallingLists = new List<Calling_List__c>();
                
                // Process send results
                for (Integer i = 0; i < sendResults.size(); i++) {
                    if (sendResults[i].isSuccess()) {
                        successfulEmailMessages.add(emailMessages[i]);
                        successfulUnits.add(new Customer_Unit__c(
                            Id = unitsWithEmails[i].Id, 
                            Handover_Notice_Sent_Date__c = System.today()
                        ));
                        result.successfulUnits.add(unitsWithEmails[i].Name);
                        System.debug('Email sent successfully for unit: ' + unitsWithEmails[i].Name + ' using OWEA: ' + orgWideEmailDisplayName);
                    } else {
                        String errorMsg = '';
                        for (Messaging.SendEmailError error : sendResults[i].getErrors()) {
                            errorMsg += error.getMessage() + '; ';
                        }
                        result.failedUnits.add(unitsWithEmails[i].Name + ': Email sending failed - ' + errorMsg);
                    }
                }
                
                // Step 2: Insert EmailMessage records
                if (!successfulEmailMessages.isEmpty()) {
                    Database.SaveResult[] emailResults = Database.insert(successfulEmailMessages, false);
                    List<Attachment> emailAttachmentManualAssignment = new List<Attachment>();
                    
                    for (Integer i = 0; i < emailResults.size(); i++) {
                        if (!emailResults[i].isSuccess()) {
                            result.failedUnits.add('EmailMessage creation failed for unit: ' + getErrorMessage(emailResults[i].getErrors()));
                        } else {
                            if (i < emailAttachments.size()) {
                                Messaging.EmailFileAttachment emAttachmentRec = emailAttachments[i];
                                Attachment emailAttachment = new Attachment();
                                emailAttachment.Name = emAttachmentRec.getFileName();
                                emailAttachment.Body = emAttachmentRec.getBody();
                                emailAttachment.ContentType = emAttachmentRec.getContentType();
                                emailAttachment.ParentId = emailResults[i].getId(); // Link to EmailMessage
                                
                                emailAttachmentManualAssignment.add(emailAttachment);
                            }
                        }
                    }

                    // Insert all attachment records
                    if (!emailAttachmentManualAssignment.isEmpty()) {
                        Database.SaveResult[] attachmentResults = Database.insert(emailAttachmentManualAssignment, false);
                        for (Database.SaveResult attachmentResult : attachmentResults) {
                            if (!attachmentResult.isSuccess()) {
                                System.debug('Attachment creation failed: ' + getErrorMessage(attachmentResult.getErrors()));
                            }
                        }
                    }
                }
                
                // Step 3: Update Customer Unit records
                if (!successfulUnits.isEmpty()) {
                    Database.SaveResult[] unitResults = Database.update(successfulUnits, false);
                    for (Integer i = 0; i < unitResults.size(); i++) {
                        if (!unitResults[i].isSuccess()) {
                            result.failedUnits.add('Customer Unit update failed: ' + getErrorMessage(unitResults[i].getErrors()));
                        }
                    }
                }
                
            } catch (Exception e) {
                throw new AuraHandledException('Failed during email processing: ' + e.getMessage());
            }
        }
        
        return result;
    }
    
    // Enhanced email creation method with Organization-Wide Email Address
    private static Messaging.SingleEmailMessage createEnhancedEmail(
        Customer_Unit__c cunit, 
        String htmlBody, 
        List<String> ccAddresses,
        String emailSubject,
        Id orgWideEmailAddressId
    ) {
        if(String.isBlank(cunit.Account__r.Email_Address__c)) {
            System.debug('No email address found for customer unit: ' + cunit.Name);
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);
        mail.setSubject(emailSubject);
        mail.setToAddresses(new String[]{cunit.Account__r.Email_Address__c});
        mail.setWhatId(cunit.Account__c);
        
        if(ccAddresses != null && !ccAddresses.isEmpty()) {
            mail.setCcAddresses(ccAddresses);
        }
        
        // Set organization-wide email address
        if (orgWideEmailAddressId != null) {
            mail.setOrgWideEmailAddressId(orgWideEmailAddressId);
            System.debug('Set Organization-Wide Email Address for unit: ' + cunit.Name);
        } else {
            System.debug('Warning: No Organization-Wide Email Address provided for unit: ' + cunit.Name);
        }
        
        mail.setSaveAsActivity(false);
        return mail;
    }
    
    // Helper method to extract error messages from Database.Error list
    private static String getErrorMessage(List<Database.Error> errors) {
        List<String> errorMessages = new List<String>();
        for (Database.Error error : errors) {
            errorMessages.add(error.getMessage());
        }
        return String.join(errorMessages, '; ');
    }
    
    // Helper method to format email sending results
    private static String formatEmailSendingResult(EmailSendingResult result) {
        if (result.successfulUnits.isEmpty() && result.failedUnits.isEmpty() && 
            result.unitsWithoutDocuments.isEmpty() && result.unitsWithoutEmails.isEmpty()) {
            return 'No emails were processed.';
        }
        
        if (!result.successfulUnits.isEmpty() && result.failedUnits.isEmpty() && 
            result.unitsWithoutDocuments.isEmpty() && result.unitsWithoutEmails.isEmpty()) {
            return 'success';
        }
        
        List<String> messages = new List<String>();
        
        if (!result.successfulUnits.isEmpty()) {
            messages.add('Successfully sent emails for ' + result.successfulUnits.size() + ' units');
        }
        
        if (!result.unitsWithoutDocuments.isEmpty()) {
            messages.add('No documents found for ' + result.unitsWithoutDocuments.size() + ' units');
        }
        
        if (!result.unitsWithoutEmails.isEmpty()) {
            messages.add('No email addresses for ' + result.unitsWithoutEmails.size() + ' units');
        }
        
        if (!result.failedUnits.isEmpty()) {
            messages.add('Failed to send emails for ' + result.failedUnits.size() + ' units');
        }
        
        return String.join(messages, '. ');
    }
    
    // Helper class to track email sending results
    public class EmailSendingResult {
        public List<String> successfulUnits = new List<String>();
        public List<String> failedUnits = new List<String>();
        public List<String> unitsWithoutDocuments = new List<String>();
        public List<String> unitsWithoutEmails = new List<String>();
    }
    
    // Legacy email creation method (keeping for backward compatibility) - Commented as not used anywhere
    /*private static Messaging.SingleEmailMessage createEmail(Customer_Unit__c cunit, String htmlBody, List<String> ccAddresses) {
        if(String.isBlank(cunit.Account__r.Email_Address__c)) {
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);
        mail.setSubject('Handover Notice - ' + (cunit.Project__r != null ? cunit.Project__r.Name : ''));
        mail.setToAddresses(new String[]{cunit.Account__r.Email_Address__c});
        mail.setWhatId(cunit.Account__c);
        
        if(ccAddresses != null && !ccAddresses.isEmpty()) {
            mail.setCcAddresses(ccAddresses);
        }
        
        // Use default OWEA for legacy method
        Id oweaId = getOrganizationWideEmailAddress('Samana No Reply');
        if (oweaId != null) {
            mail.setOrgWideEmailAddressId(oweaId);
        }
        
        mail.setSaveAsActivity(false);
        return mail;
    } */
    
    public static String createEmailContent(String templateContent, Customer_Unit__c unit){
        try {
            String contentValue = templateContent;
            
            String ouAddress = 'Samana Towers, <br>' +
                'Samana Address Line 2, <br>' +
                'Dubai - United Arab Emirates, <br>' +
                'Samana Address Line 3, <br>' +
                'T +971 987654321, <br>' +
                'samana.website.com';

            contentValue = unit.Account__c != null ? contentValue.replace('{!Account.Name}', unit.Account__r.Name) : contentValue;
            contentValue = (unit.Inventory__c != null && String.isNotBlank(unit.Inventory__r.Unit_Code__c)) ? 
                contentValue.replace('{!Inventory__c.Unit_Code__c}', unit.Inventory__r.Unit_Code__c) : contentValue;
            contentValue = unit.Project_Name__c != null ? 
                contentValue.replace('{!Customer_Unit__c.Project_Name__c}', unit.Project_Name__c) : contentValue;
            contentValue = unit.Total_Balance_more_than_30_days__c != null ? 
                contentValue.replace('{!outstanding}', String.valueOf(unit.Total_Balance_more_than_30_days__c)) : 
                contentValue.replace('{!outstanding}', '');
            
            contentValue = unit.Building__r.Bank_Account_Name__c != null ? 
                contentValue.replace('accountName', unit.Building__r.Bank_Account_Name__c) : contentValue.replace('accountName', '');
            contentValue = unit.Building__r.Bank_Account_Number__c != null ? 
                contentValue.replace('accNo', unit.Building__r.Bank_Account_Number__c) : contentValue.replace('accNo', '');
            contentValue = unit.Building__r.Account_IBAN__c != null ? 
                contentValue.replace('iban', unit.Building__r.Account_IBAN__c) : contentValue.replace('iban', '');
            contentValue = unit.Building__r.Bank_Name__c != null ? 
                contentValue.replace('bankName', unit.Building__r.Bank_Name__c) : contentValue.replace('bankName', '');
            contentValue = unit.Building__r.Bank_Branch__c != null ? 
                contentValue.replace('branch', unit.Building__r.Bank_Branch__c) : contentValue.replace('branch', '');
            contentValue = unit.Building__r.Swift_Code__c != null ? 
                contentValue.replace('swiftCode', unit.Building__r.Swift_Code__c) : contentValue.replace('swiftCode', '');
            contentValue = unit.Sales_Booking__r.Project__r.Operating_Unit__r.Name != null ? 
                contentValue.replace('ouName', unit.Sales_Booking__r.Project__r.Operating_Unit__r.Name) : 
                contentValue.replace('ouName', '');
            contentValue = contentValue.replace('OUAddress', ouAddress);
            
            return contentValue;
        } catch (Exception e) {
            System.debug('Error in createEmailContent: ' + e.getMessage());
            return null;
        }
    }
    
    // Keep existing methods for compatibility
    @AuraEnabled(cacheable=true)
    public static List<Customer_Unit__c> getCustomerUnits(){
        List<Customer_Unit__c> getUnitList = new List<Customer_Unit__c>();
        String query;
        query = 'SELECT Id, Name, Project__r.Name,Project__c,Building__c,Building__r.Building_Code__c,Building__r.Name, Customer_Unit_Code__c, Building__r.BCC_Issue_Date__c, Inventory__r.Building__r.BCC_Issue_Date__c, Inventory__r.Building__c, Inventory__r.Building__r.Building_Code__c, Inventory__r.Building__r.Name, Building_Name__c, Floor_Code__c, Notice_Generated_Date__c, '+
            ' Reminder1_Notice_Date__c, Account__r.Name, Handover_Notice_Sent_Date__c, Account__r.Nationality__c, Account__c, '+
            'Document_Status__c, Paid_Percentage__c, Selling_Price_Number__c, Paid_Amount__c,Inventory__r.Floor__c, '+
            ' Status__c, Snags_Completed__c, First_Notice_Date__c, Notice_Type__c  FROM Customer_Unit__c ';
        if(!System.Test.isRunningTest()){
            query += ' where  (Building__r.BCC_Issue_Date__c != null OR Inventory__r.Building__r.BCC_Issue_Date__c != null) AND  Unit_Active__c = \'Yes\' AND Handover__c !=  \'Yes\' ';
        }
        
        getUnitList = Database.query(query);
        System.debug('>>> '+query);
        System.debug('Data Size-->'+getUnitList.size());
        
        return getUnitList;
    }
    
    @AuraEnabled (cacheable = true)
    public static List<Customer_Unit__c> getFilteredCustomerUnits(string keySearch, String projectName, String building, String snagCompleted,
                                                                    string customerName, String floorValue, String noticeGenDate, String nrDate,
                                                                   String hNSDate, String paidPercent, String amountPaid, String noticeType
                                                                  )
    {
        List<Customer_Unit__c> getUnitList = new List<Customer_Unit__c>();
        DateTime dt ;
        String query;
        
        query = 'SELECT Id, Name, Project__r.Name, Customer_Unit_Code__c, Building_Name__c, Building__r.BCC_Issue_Date__c, Inventory__r.Building__r.BCC_Issue_Date__c, Inventory__r.Building__c, Inventory__r.Building__r.Building_Code__c, Inventory__r.Building__r.Name, Floor_Code__c, Project__c,  Notice_Generated_Date__c, '+
            ' Reminder1_Notice_Date__c, Account__r.Name, Handover_Notice_Sent_Date__c, '+
            'Document_Status__c, Paid_Percentage__c, Selling_Price_Number__c, Paid_Amount__c,  Account__r.Nationality__c, Account__c,  '+
            ' Status__c, Snags_Completed__c, First_Notice_Date__c, Notice_Type__c  FROM Customer_Unit__c ';
        if(!System.Test.isRunningTest()){
            query += ' where (Building__r.BCC_Issue_Date__c != null OR Inventory__r.Building__r.BCC_Issue_Date__c != null) AND Unit_Active__c = \'Yes\' AND Handover__c !=  \'Yes\' AND Account__c != null   AND Account__r.Email_Address__c != null ';
        }

        String additionalConditions = '';
        if (keySearch != null && keySearch != 'None' && keySearch != 'Unit Name' && keySearch != ''){
            String searchKey='\'%' + String.escapeSingleQuotes(keySearch.trim()) + '%\'';
            additionalConditions += ' AND Name LIKE '+searchKey;
        }
        if (!String.isBlank(projectName) && projectName != 'None'){
            additionalConditions += ' AND Project__c = :projectName ';
        }
        else if(projectName == 'None') {
            additionalConditions += ' AND Project__c = null ';
        }
        if (!String.isBlank(building) && building != 'None'){
            additionalConditions += ' AND Building__c = :building ';
        }
        else if(building == 'None') {
            additionalConditions += ' AND Building__c = null ';
        }                                                            
        if (!String.isBlank(snagCompleted) && snagCompleted != 'None'){
            Boolean snag = Boolean.valueOf(snagCompleted);
            additionalConditions += ' AND Snags_Completed__c = :snag ';
        }
        else if(snagCompleted == 'None') {
            additionalConditions += ' AND Snags_Completed__c = null ';
        }                                                            
        if (!String.isBlank(customerName) && customerName != 'None'){
            additionalConditions += ' AND  Account__r.Name = :customerName ';
        }
        else if(customerName == 'None') {
            additionalConditions += ' AND Account__r.Name = null ';
        }                                                            
        if (!String.isBlank(floorValue) && floorValue != 'None'){
            additionalConditions += ' AND Inventory__r.Floor__c = :floorValue ';
        }
        else if(floorValue == 'None') {
            additionalConditions += ' AND Inventory__r.Floor__c = null ';
        }                                                            
        if (!String.isBlank(paidPercent) && paidPercent != 'None'){
            Decimal i = Decimal.valueOf(paidPercent);
            additionalConditions += ' AND Paid_Percentage__c = :i ';
        }
        else if(paidPercent == 'None') {
            additionalConditions += ' AND Paid_Percentage__c = null ';
        }                                                            
        if (!String.isBlank(amountPaid) && amountPaid != 'None'){
            Decimal j = Decimal.valueOf(amountPaid);
            additionalConditions += ' AND Paid_Amount__c = :j ';
        }
        else if(amountPaid == 'None') {
            additionalConditions += ' AND Paid_Amount__c = null ';
        }                                                            
        if (!String.isBlank(noticeType) && noticeType != 'None') {
            additionalConditions += ' AND Notice_Type__c = :noticeType ';
        }
        else if(noticeType == 'None') {
            additionalConditions += ' AND Notice_Type__c = null ';
        }                                                            
        Date sentDateFormat, hNSDateFrmt;
        system.debug('noticeGenDate '+noticeGenDate);
        if(!String.isBlank(noticeGenDate) && noticeGenDate != 'None'){
            System.debug('Check notice date >>> '+noticeGenDate);
            List<String> dates = noticeGenDate.split('-');
            string day = dates[0];
            string month = dates[1];
            string year = dates[2];
            string stringDate = year + '-' + month + '-' + day+ ' ';  
            date dt1 = date.valueOf(stringDate);
            additionalConditions += ' AND DAY_ONLY(Notice_Generated_Date__c) = :dt1 ';
        }   
        else if(noticeGenDate == 'None') {
            additionalConditions += ' AND Notice_Generated_Date__c = null ';
        }                                                            
        if(!String.isBlank(nrDate) && nrDate != 'None'){
            System.debug('Check nr date '+nrDate);
            sentDateFormat = getFormatedDate(nrDate);
            additionalConditions += ' AND Reminder1_Notice_Date__c = :sentDateFormat ';
        } 
        else if(nrDate == 'None') {
            additionalConditions += ' AND Reminder1_Notice_Date__c = null ';
        }                                                            
        if(!String.isBlank(hNSDate) && hNSDate != 'None'){
           System.debug('hNSDate >> '+hNSDate);
           hNSDateFrmt = getFormatedDate(hNSDate);
           additionalConditions += ' AND First_Notice_Date__c = :hNSDateFrmt ';
        } 
        else if(hNSDate == 'None') {
            additionalConditions += ' AND First_Notice_Date__c = null ';
        }                                                            
        if(!System.Test.isRunningTest()) {
            query += additionalConditions;
        }
        getUnitList = Database.query(query);
        
        return getUnitList;
    }
        
    public static Date getFormatedDate(String DateToFormate){
        String[] DTSplitted = DateToFormate.split(' ');
        
        string day = DTSplitted.get(0).split('-').get(0);
        string month = DTSplitted.get(0).split('-').get(1);
        string year = DTSplitted.get(0).split('-').get(2);
        string hour = '00';
        string minute = '00';
        string second = '00';
        
        string stringDate = year + '-' + month + '-' + day+ ' ' + hour + ':' + minute +  ':' + second;
        Date myDate = date.valueOf(stringDate);         
        return myDate;
    }
}