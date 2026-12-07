global class CustomerUnitNotaryNoticeEmailBatch implements Database.Batchable<SObject>, Database.Stateful {
   
    private Id orgWideEmailId;
   
    public String queryString;
   
    public Set<Id> preDefinedRecordIdSet;
   
    @TestVisible
    private void setOrgWideEmailId(Id emailId) {
        this.orgWideEmailId = emailId;
    }
   
    global CustomerUnitNotaryNoticeEmailBatch() {
        try {
            List<OrgWideEmailAddress> owEmails = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Client Relations' LIMIT 1];
            if (!owEmails.isEmpty()) {
            orgWideEmailId = owEmails[0].Id;
            System.debug('Found Org-Wide Email: ' + owEmails[0].DisplayName + ' (' + owEmails[0].Address + ') with Id: ' + orgWideEmailId);
            } else {
                System.debug('ERROR: No Org-Wide Email Address found with DisplayName "Client Relations"');
            }
        } catch(Exception e) {
            System.debug('Error getting org-wide email address: ' + e.getMessage());
        }
    }
   
    global CustomerUnitNotaryNoticeEmailBatch(String query){
        this();
        if(query != null){
            this.queryString = query;
        }
    }
   
    global CustomerUnitNotaryNoticeEmailBatch(Set<Id> preDefinedRecordIdSetInput){
        this();
        if(!preDefinedRecordIdSetInput.isEmpty()){
            this.preDefinedRecordIdSet = preDefinedRecordIdSetInput;
        }
    }
   
    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Query customer unit records with related fields including Account email
       
        if(this.queryString != null){
            return Database.getQueryLocator(this.queryString);
        }else if(this.preDefinedRecordIdSet != null){
            Set<Id> idToFilter = this.preDefinedRecordIdSet;
            System.debug('idToFilter' + idToFilter.size());
            String dynamicQuery = 'SELECT Id';
            dynamicQuery += ' FROM Customer_Unit__c WHERE Notary_Notice_Sent__c = false AND Id IN :idToFilter';
            System.debug(dynamicQuery);
            return Database.getQueryLocator(dynamicQuery);
        }else{
            return Database.getQueryLocator([
                SELECT Id
                FROM Customer_Unit__c WHERE Notary_Notice_Sent__c = false
            ]);
        }        
    }
   
    global void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        Set<Id> customerUnitIds = new Set<Id>();
        List<EmailMessage> emailLogs = new List<EmailMessage>();
        Map<Integer, List<Attachment>> attachmentMap = new Map<Integer, List<Attachment>>();
        List<EmailLoggerHelper.EmaiLogWrapper> emailWrappers = new List<EmailLoggerHelper.EmaiLogWrapper>();
 
 
        for(Customer_Unit__c cUnit : scope){
            customerUnitIds.add(cUnit.Id);
        }
        Set<Id> filteredCustomerUnits = getCustomerUnitsWithNotaryNotice(customerUnitIds);
        if(!filteredCustomerUnits.isEmpty()){
            List<Customer_Unit__c> customerUnitsWithAccount = [
                SELECT Id, Name,Account__c,Overdue_Pecentage__c,Total_Overdue_Amount__c,Account__r.Email_Address__c, Account__r.Name, Customer_Unit_Code__c,
                Project__r.Name, Project__r.Completion__c,Sales_Booking__c, Remedy_Notice_Sent_Date__c,
                Sales_Booking__r.CreatedDate, Notary_Notice_Sent__c, Notary_Notice_Sent_By__c, Notary_Notice_Sent_Date__c, Sales_Booking__r.Deal_Submission_Date__c
                FROM Customer_Unit__c
                WHERE Id IN :filteredCustomerUnits
            ];
            EmailTemplate et = [ SELECT Body,subject, HtmlValue FROM EmailTemplate WHERE DeveloperName = 'Notary_Notice_Template' LIMIT 1 ];
            List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
            List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
            Set<Id> salesbookIds = new Set<Id>();
            for (Customer_Unit__c custUnit : customerUnitsWithAccount) {
                if (custUnit.Sales_Booking__c != null) {
                    salesbookIds.add(custUnit.Sales_Booking__c);
                }
            }
            Map<Id, Set<String>> salesBookIdToBuyersMap = new Map<Id, Set<String>>();
            Map<Id, Set<String>> salesBookNameToBuyersMap = new Map<Id, Set<String>>();
             Boolean hasIncompleteBuyer = false;
            List<Buyer__c> activeBuyers = [SELECT Id, Name, Email__c, Sales_Booking__c,Account__r.Email_Address__c, Account__c FROM Buyer__c WHERE Sales_Booking__c IN :salesbookIds and Status__c = 'Active'];
            if(activeBuyers.isEmpty()) {
                 hasIncompleteBuyer = true;
            }
            
            for (Buyer__c buyer : [SELECT Id, Name, Email__c, Sales_Booking__c,Account__r.Email_Address__c, Account__c FROM Buyer__c WHERE Sales_Booking__c IN :salesbookIds and Status__c = 'Active']) {
                // Check if Account lookup is null OR Email is blank
                if (buyer.Account__c == null || String.isBlank(buyer.Account__r.Email_Address__c)) {
                    hasIncompleteBuyer = true;
                    break; // Stop processing immediately
                }
                if (!salesBookIdToBuyersMap.containsKey(buyer.Sales_Booking__c)) {
                    salesBookIdToBuyersMap.put(buyer.Sales_Booking__c, new Set<String>());
                }
                if (!salesBookNameToBuyersMap.containsKey(buyer.Sales_Booking__c)) {
                    salesBookNameToBuyersMap.put(buyer.Sales_Booking__c, new Set<String>()); 
                }
                salesBookIdToBuyersMap.get(buyer.Sales_Booking__c).add(buyer.Account__r.Email_Address__c);
                salesBookNameToBuyersMap.get(buyer.Sales_Booking__c).add(buyer.Name);
            }
            
              if (!hasIncompleteBuyer) {
            Map<Id, List<Messaging.EmailFileAttachment>> attachmntMap = getAttachmentsForCustomerUnits(filteredCustomerUnits);
            for (Customer_Unit__c cu : customerUnitsWithAccount) {
            List<Messaging.EmailFileAttachment> attachments = new List<Messaging.EmailFileAttachment>();
            if (attachmntMap.containsKey(cu.Id)) {
                List<Messaging.EmailFileAttachment> allAttachments = attachmntMap.get(cu.Id);
                if (!allAttachments.isEmpty()) {
                    attachments.add(allAttachments[0]); // take only the latest
                }
            }
             List<String> toAddressList = (new List<String> (salesBookIdToBuyersMap.get(cu.Sales_Booking__c)));
             if (toAddressList != null && !toAddressList.isEmpty()) {
                Set<String> buyerNames = salesBookNameToBuyersMap.get(cu.Sales_Booking__c);
                // Build email body with merge fields
                EmailContent emailContent = buildEmailBody(cu, et, buyerNames);
                String subject = emailContent.subject;
                String emailBody = emailContent.body;
                // Get attachments (files) related to this customer unit
                // Prepare email
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(toAddressList);
                String bccAddress = System.Label.BCC_MailId_Notary;
                Set<String> data = new Set<String>  {'.',';',','};
                if(String.isNotEmpty(bccAddress) && !data.contains(bccAddress)) {
                    if(bccAddress.contains(';')) {
                        mail.setBccAddresses(bccAddress.split(';'));
                    } else {
                        mail.setBccAddresses(new String[] {bccAddress});                  
                    }
                }
                // Set the org-wide email address if available
                if (orgWideEmailId != null) {
                    mail.setOrgWideEmailAddressId(orgWideEmailId);
                }
                mail.setSubject(subject);
                mail.setHtmlBody(emailBody);
                mail.setFileAttachments(attachments);
                emails.add(mail);
                emailWrappers.add(EmailLoggerHelper.getEmailLog(cu.Id, mail, attachments));
             //preparing record updates for Sent fields
                Customer_Unit__c cuUpdate = new Customer_Unit__c(Id = cu.Id,Notary_Notice_Sent__c = true,Notary_Notice_Sent_Date__c = System.now(),Notary_Notice_Sent_By__c = UserInfo.getUserId());
                unitsToUpdate.add(cuUpdate);
            }
        }
           
            if (!emails.isEmpty()) {
                Messaging.sendEmail(emails);
                EmailLoggerHelper.createEmailLogs(emailWrappers);
            }
            if(!unitsToUpdate.isEmpty()){
                update unitsToUpdate;
            }
              }
        }
    }
   
    global void finish(Database.BatchableContext BC) {}
 
   
 
 
    private EmailContent buildEmailBody(Customer_Unit__c cu, EmailTemplate et, Set<String> buyerNames) {
        // Prepare dynamic values
        String buyerName   = String.join(new List<String>(buyerNames), ' & ');
        String projectName = cu.Project__r.Name;
        String unitNameActual    = cu.Name;
        String unitName = unitNameActual.split('\\(')[0].trim();
        Datetime remedyDt = cu.Remedy_Notice_Sent_Date__c;
        String remedyNoticeSentDate = remedyDt.format('dd-MM-yyyy');
 
        // Pick HTML if available
        String bodyTemplate    = String.isNotBlank(et.HtmlValue) ? et.HtmlValue : et.Body;
        String subjectTemplate = et.Subject;
 
        // 🔹 Placeholder replacements
        Map<String, String> replacements = new Map<String, String>{
            '"BuyerName"'        => buyerName,
            '"ProjectName"'      => projectName,
            '"UnitName"'         => unitName,
			'"RemedyNoticeSentDate"' => remedyNoticeSentDate
        };
 
        for (String key : replacements.keySet()) {
            String val = replacements.get(key);
            subjectTemplate = subjectTemplate.replace(key, val);
            bodyTemplate    = bodyTemplate.replace(key, val);
        }
        return new EmailContent(subjectTemplate, bodyTemplate);
    }
 
    public class EmailContent {
        public String subject;
        public String body;
        public EmailContent(String subject, String body) {
            this.subject = subject;
            this.body    = body;
        }
    }
 
    private Map<Id, List<Messaging.EmailFileAttachment>> getAttachmentsForCustomerUnits(Set<Id> customerUnitIds) {
        Map<Id, List<Messaging.EmailFileAttachment>> resultMap = new Map<Id, List<Messaging.EmailFileAttachment>>();
       
        if (customerUnitIds.isEmpty()) {
            return resultMap;
        }
       
        // Step 1: Get all ContentDocumentLinks for given Customer Units
        List<ContentDocumentLink> links = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN:customerUnitIds];
        if (links.isEmpty()) {
            return resultMap;
        }
        // Step 2: Collect all ContentDocumentIds → CustomerUnitId mapping
        Map<Id, Set<Id>> docToCustomerUnits = new Map<Id, Set<Id>>();
        for (ContentDocumentLink link : links) {
            if (!docToCustomerUnits.containsKey(link.ContentDocumentId)) {
                docToCustomerUnits.put(link.ContentDocumentId, new Set<Id>());
            }
            docToCustomerUnits.get(link.ContentDocumentId).add(link.LinkedEntityId);
        }
       
        // Step 3: Get latest PDF ContentVersions for "Notary Notice"
        List<ContentVersion> versions = [
            SELECT ContentDocumentId, Title, VersionData, FileExtension, CreatedDate
            FROM ContentVersion
            WHERE ContentDocumentId IN :docToCustomerUnits.keySet()
            AND Document_Type__c = 'Notary Termination Notice'
            ORDER BY CreatedDate DESC
        ];
       
        // Step 4: Build result map (Id → List<Messaging.EmailFileAttachment>)
        for (ContentVersion cv : versions) {
            Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
            efa.setFileName(cv.Title + '.' + cv.FileExtension);
            efa.setBody(cv.VersionData);
           
            // Each ContentDocument might be linked to multiple Customer Units
            for (Id custUnitId : docToCustomerUnits.get(cv.ContentDocumentId)) {
                if (!resultMap.containsKey(custUnitId)) {
                    resultMap.put(custUnitId, new List<Messaging.EmailFileAttachment>());
                }
                resultMap.get(custUnitId).add(efa);
            }
        }
        return resultMap;
    }
   
    public static Set<Id> getCustomerUnitsWithNotaryNotice(Set<Id> customerUnitIds) {
        Set<Id> resultIds = new Set<Id>();
       
        if (customerUnitIds == null || customerUnitIds.isEmpty()) {
            return resultIds;
        }
       
        // Query ContentDocumentLink and filter for related Customer_Unit__c records
        List<ContentDocumentLink> links = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :customerUnitIds];
       
        // Map to keep track of which record has a matching file
        Map<Id, List<Id>> docLinksByRecord = new Map<Id, List<Id>>();
        Set<Id> allDocumentIds = new Set<Id>();
       
        for (ContentDocumentLink link : links) {
            if (!docLinksByRecord.containsKey(link.LinkedEntityId)) {
                docLinksByRecord.put(link.LinkedEntityId, new List<Id>());
            }
            docLinksByRecord.get(link.LinkedEntityId).add(link.ContentDocumentId);
            allDocumentIds.add(link.ContentDocumentId);
        }
 
        List<ContentDocument> docs = [SELECT Id, Title FROM ContentDocument WHERE LatestPublishedVersion.Document_Type__c  = 'Notary Termination Notice' AND Id IN :allDocumentIds];
        Set<Id> matchingDocIds = new Set<Id>();
        for (ContentDocument doc : docs) {
            matchingDocIds.add(doc.Id);
        }
        for (Id recordId : docLinksByRecord.keySet()) {
            for (Id docId : docLinksByRecord.get(recordId)) {
                if (matchingDocIds.contains(docId)) {
                    resultIds.add(recordId);
                    break; // No need to check other docs for this record
                }
            }
        }
        return resultIds;
    }
}