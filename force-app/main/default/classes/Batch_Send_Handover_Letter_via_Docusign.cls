public class Batch_Send_Handover_Letter_via_Docusign implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful {
    public Id salesBookingId;
    public Id caseId;
    public String documentType;
    public String tempID;
    String query;
	@testVisible
	private static Boolean skipDocuSignSend = false;
    
    public Batch_Send_Handover_Letter_via_Docusign(Id salesBookingId, Id caseId, String documentType, String tempID) { 
        System.debug('Batch constructor called with salesBookingId: ' + salesBookingId + ', caseId: ' + caseId + ', documentType: ' + documentType);   
        this.documentType = documentType;
        this.salesBookingId = salesBookingId;
        this.tempID = tempID;
        this.caseId = caseId;
        this.query = 'SELECT Id, Name, Sales_Booking__c, SPA_Status__c, Sales_Booking__r.POA_Email__c, Sales_Booking__r.POA_Name__c, '
            + 'Project__r.Operating_Unit__r.Handover_Letter_Authorize_Signatory__c, Project__r.Operating_Unit__r.HandoverLetter_Authorize_Signatory_Email__c '
            + 'FROM Customer_Unit__c WHERE Sales_Booking__c = \'' + salesBookingId + '\'';
    }
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<sObject> scope) {
        Integer Counter = 1;
        List<Customer_Unit__c> listCU = new List<Customer_Unit__c>();
        for(sObject itr : scope) {
            Customer_Unit__c objCU = (Customer_Unit__c)itr;
            string documentTypeforlikeQuery = '%' + documentType + '%';
            Set<Id> cuIds = new Set<Id>();
            cuIds.add(objCU.Id);
            System.debug('Adding case id ' + this.caseId);
            cuIds.add(this.caseId);
            Id mySourceId = objCU.Id;
            
            List<ContentDocumentLink> cdls = [SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, ContentDocument.FileType, ContentDocument.FileExtension, 
                                              ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.VersionData, ContentDocument.LatestPublishedVersion.Document_Type__c
                                              FROM ContentDocumentLink
                                              WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery AND LinkedEntityId IN :cuIds
                                              ORDER BY SystemModstamp DESC LIMIT 1];
			List<dfsle.Recipient> recepients = new List<dfsle.Recipient>();
            if(!cdls.isEmpty()) {
                recepients = getAllRecepientsFromSalesBooking(salesBookingId, objCU.Sales_Booking__r.POA_Email__c, objCU.Sales_Booking__r.POA_Name__c,
                                                             objCU.Project__r.Operating_Unit__r.Handover_Letter_Authorize_Signatory__c,
                                                             objCU.Project__r.Operating_Unit__r.HandoverLetter_Authorize_Signatory_Email__c);
                System.debug('recepients: = ' + recepients);
            }
            if(!Test.isRunningTest()) {
				dfsle.UUID templateId = dfsle.UUID.parse(tempID);
                dfsle.Document myDocument = dfsle.Document.fromTemplate(templateId, 'Apex Template');
                ContentVersion cv = [SELECT FileType, Title, ContentDocumentId FROM ContentVersion WHERE Id = :cdls[0].ContentDocument.LatestPublishedVersionId LIMIT 1];
                
                myDocument.withReplacement(dfsle.Document.fromFile(cv));
                
                //List<dfsle.Recipient> recepients = new List<dfsle.Recipient>();
                /*recepients = getAllRecepientsFromSalesBooking(salesBookingId, objCU.Sales_Booking__r.POA_Email__c, objCU.Sales_Booking__r.POA_Name__c,
                                                             objCU.Project__r.Operating_Unit__r.Handover_Letter_Authorize_Signatory__c,
                                                             objCU.Project__r.Operating_Unit__r.HandoverLetter_Authorize_Signatory_Email__c);*/
                System.debug('recepients: = ' + recepients);
                
                EmailTemplate template = new EmailTemplate();
                system.debug('documentType: ' + documentType);
                if(documentType == 'Handover Letter') {
                    template = [SELECT Id, Name, HtmlValue, Body, Subject FROM EmailTemplate WHERE DeveloperName = 'Handover_Letter_Docusign' LIMIT 1];
                }
                
                String Subject = template.Subject;
                Subject = objCU.Name != null ? template.Subject.replace('{!Customer_Unit__c.Name}', objCU.Name) : template.Subject.replace('{!Customer_Unit__c.Name}', '');
                
                system.debug('Subject: ' + Subject);
                system.debug('template.Body: ' + template.Body);
                
                Integer expiryDays = Integer.valueOf(Label.DocuSign_Envelope_Expiry_Days);
                dfsle.Notifications notifications = new dfsle.Notifications(
                    true, 2, 1, true, expiryDays, 10, false);
                
                dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                    new dfsle.Entity(mySourceId))
                    .withDocuments(new List<dfsle.Document> { myDocument })
                    .withEmail(Subject, template.Body)
                    .withRecipients(recepients)
                    .withNotifications(notifications);
                
                
                    dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
                
                System.debug('envelope sent: ' + String.valueOf(dsEnvelope != null ? String.valueOf(dsEnvelope.docuSignId) : 'null'));
                Counter++;
             }
           
        }
        
        if(documentType.containsIgnoreCase('Handover Letter')) {
            Sales_Booking__c objSB = new Sales_Booking__c(Id = salesBookingId, 
                                                         Deal_Status__c = 'Handover Letter - Execution in Progress', 
                                                         Handover_Letter_Status__c = 'Handover Letter Sent for Buyer Signature', 
                                                         Handover_Letter_Sent_Date__c = System.now(),
                                                         Is_Handover_Letter_Sent__c = true);
            update objSB;
        }
    }
    
    public void finish(Database.BatchableContext bc) {
        System.debug('thedewbug_2: FINISHED ');
    }
    @TestVisible
    List<dfsle.Recipient> getAllRecepientsFromSalesBooking(Id salesBookingId, String strPAOMAIL, String strPOANAME, String strAUName, String strAUEmail) {
        List<dfsle.Recipient> recepients = new List<dfsle.Recipient>();
        List<String> lstPurcherAnchors = Label.Purchaser_Anchor.split(',');
        
        // Query the Case to get the related Account
        Case relatedCase = [SELECT Id, AccountId, Account.Name, Account.Email_Address__c 
                           FROM Case 
                           WHERE Id = :this.caseId 
                           LIMIT 1];
        
        if(relatedCase != null && relatedCase.AccountId != null && String.isNotBlank(relatedCase.Account.Email_Address__c)) {
            // Use Account's email as the only signer
            dfsle.Tab signTabs = new dfsle.SignHereTab().withAnchor(
                new dfsle.Tab.Anchor(lstPurcherAnchors[0], false, false, 'right', true, true, 'pixels', 0, 0)
            );
            //Changes for datetab
            String todayDateStr = Date.today().format();

            dfsle.TextTab dateTextTab = new dfsle.TextTab();
            dateTextTab = (dfsle.TextTab) dateTextTab.withAnchor(new dfsle.Tab.Anchor('Date:', false, false, 'right', true, true, 'pixels', 0, 0));
            dateTextTab = (dfsle.TextTab) dateTextTab.withValue(todayDateStr);

            
            List<dfsle.Tab> tabs = new List<dfsle.Tab>();
            tabs.add(signTabs);
            tabs.add(dateTextTab);
 
            dfsle.Recipient accountRecipient = dfsle.Recipient.fromSource(
                relatedCase.Account.Name, 
                relatedCase.Account.Email_Address__c, 
                null, 
                'Account Signer', 
                null
            ).withTabs(tabs);
           //withTabs(new List<dfsle.Tab> { signTabs,dateTextTab }); 
            recepients.add(accountRecipient);
        } else {
            
            System.debug('No valid Account found on Case or Account has no email.');
        }
        
        return recepients;
    }
}