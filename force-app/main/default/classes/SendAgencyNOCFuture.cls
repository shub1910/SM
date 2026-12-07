public class SendAgencyNOCFuture {
    @Future(callout=true)
    public static void sendDocumentForSignature(set<Id> agencyIds, String documentType, String tempID) {
        // Query the Agency record
        List<Agency__c> agencies = [
            SELECT Id, Name, Email__c, Company_Email__c,
            Company_Alternate_Email_1__c FROM Agency__c
            WHERE Id IN :agencyIds
        ];
        
        if(agencies.isEmpty()) {
            return;
        }
        
        List<Agency__c> listAgencies = new List<Agency__c>();
        
        for(Agency__c objAgency : agencies) {
            string documentTypeforlikeQuery = '%' + documentType + '%';
            Id mySourceId = objAgency.Id;
            
            // Query Content Document Links
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId,
                       ContentDocument.FileType, ContentDocument.FileExtension,
                       ContentDocument.LatestPublishedVersionId,
                       ContentDocument.LatestPublishedVersion.VersionData,
                       ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery
                AND LinkedEntityId IN :agencyIds
                ORDER BY SystemModstamp DESC LIMIT 1
            ];
            
            if(!cdls.isEmpty()) {
                // Create DocuSign Document
                dfsle.UUID templateId = dfsle.UUID.parse(tempID);
                dfsle.Document myDocument = dfsle.Document.fromTemplate(templateId, 'Apex Template');
                ContentVersion cv = [SELECT FileType, Title, ContentDocumentId
                                   FROM ContentVersion
                                   WHERE Id = :cdls[0].ContentDocument.LatestPublishedVersionId
                    LIMIT 1];
                myDocument.withReplacement(dfsle.Document.fromFile(cv));
                
                // Get Recipients
                String emailValue = objAgency.Email__c != null ? objAgency.Email__c :
                    (objAgency.Company_Email__c != null ? objAgency.Company_Email__c :
                    objAgency.Company_Alternate_Email_1__c);
                List<dfsle.Recipient> recipients = getAllRecipientsFromAgency(
                    objAgency.Id,
                objAgency.Name,
                emailValue
                    
                );
                
                // Get Email Template
                EmailTemplate template = getEmailTemplate(documentType);
                String subject = formatEmailSubject(template, objAgency.Name);
                
                // Create and Send Envelope
                if(!Test.isRunningTest()) {
                    dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                        new dfsle.Entity(mySourceId))
                    .withDocuments(new List<dfsle.Document> { myDocument })
                    .withEmail(subject, template.Body)
                        .withRecipients(recipients);
                    
                    
                    dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
                }
                
                // Update Agency Status
                // objAgency.Agreement_Status__c = 'Agreement Sent for Agency Signature';
                objAgency.NOC_Sent__c = true;
                // objAgency.Agreement_Sent_Date__c = System.Today();
                listAgencies.add(objAgency);
            }
        }
        
        // Update Records
        if(!listAgencies.isEmpty()) {
            update listAgencies;
        }
    }
    
    private static List<dfsle.Recipient> getAllRecipientsFromAgency(
        Id agencyId, String agencyName, String agencyEmail
        
    ) {
        List<dfsle.Recipient> recipients = new List<dfsle.Recipient>();
        Integer count = 1;
        
        // Get Agency Signer and Stamper labels
        List<String> lstAgencyAnchors = Label.Agencyanchor.split(',');
        List<String> lstAgencySamana = Label.Agency_Signer.split(',');
        List<String> lstAgencyStamper = Label.Agency_Stamper.split(',');
        
        if(!lstAgencySamana.isEmpty()) {
            
            // Add samana stamp
            dfsle.Tab signTabs1 = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                lstAgencyAnchors[1], false, false, 'right', true, true, 'pixels', 0, 0
                ));           
            dfsle.Recipient agencySigner1 = dfsle.Recipient.fromSource(
                lstAgencySamana[0], lstAgencySamana[1], null, ('Agency Signer ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs1 });
            
            recipients.add(agencySigner1);
            count++;
        }
        if(!lstAgencyStamper.isEmpty()) {
            // Add Agency Stamper
            dfsle.Tab stampTabs = new dfsle.SignHereTab()
                .withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null))
                .withAnchor(new dfsle.Tab.Anchor(lstAgencyAnchors[2], false, false, 'right', true, true, 'pixels', 20, 0));
            
            
            dfsle.Recipient agencyStamper = dfsle.Recipient.fromSource(
                lstAgencyStamper[0], lstAgencyStamper[1], null, ('Agency Stamper ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { stampTabs });
            
            recipients.add(agencyStamper);
            count++;
        }
        
        return recipients;
    }
    
    private static List<dfsle.Recipient> getAllRecipientsFromAgencyForMultipleDoc(
        Id agencyId, String agencyName, String agencyEmail, Integer docSize
        
    ) {
        List<dfsle.Recipient> recipients = new List<dfsle.Recipient>();
        Integer count = 1;
        
        // Get Agency Signer and Stamper labels
        List<String> lstAgencyAnchors = Label.Agencyanchor.split(',');
        List<String> lstAgencySamana = Label.Agency_Signer.split(',');
        List<String> lstAgencyStamper = Label.Agency_Stamper.split(',');
        
        List<dfsle.Tab> tabList = new List<dfsle.Tab>();
        List<dfsle.Tab> stampTabList = new List<dfsle.Tab>();
        
        if(!lstAgencySamana.isEmpty()) {
            
            // Add samana stamp
            for(Integer i = 1 ; i <= docSize; i++){
                dfsle.Tab signTabs1 = new dfsle.SignHereTab()
                .withRequired(true) // Signer must enter value
                .withPosition(new dfsle.Tab.Position(
                i, // The document to use
                1, // Page number on the document
                103, // X position
                736, // Y position
                null, // default wide
                null)); // Default height
                
                tabList.add(signTabs1);
            }
            	
            
            
            
            dfsle.Recipient agencySigner1 = dfsle.Recipient.fromSource(
                lstAgencySamana[0], lstAgencySamana[1], null, ('Agency Signer ' + count), null
            ).withRoutingOrder(count).withTabs(tabList);
            
            recipients.add(agencySigner1);
            count++;
        }
        if(!lstAgencyStamper.isEmpty()) {
            // Add Agency Stamper
            /*dfsle.Tab stampTabs = new dfsle.SignHereTab()
                .withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null))
                .withAnchor(new dfsle.Tab.Anchor(lstAgencyAnchors[2], false, false, 'right', true, true, 'pixels', 20, 0));*/
            for(Integer i = 1 ; i <= docSize; i++){
                dfsle.Tab stampTabs = new dfsle.SignHereTab()
                .withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null))
                .withPosition(new dfsle.Tab.Position(
                i, // The document to use
                1, // Page number on the document
                405, // X position
                736, // Y position
                null, // default wide
                null)); // Default height
                
                stampTabList.add(stampTabs);
            }
            
            
            dfsle.Recipient agencyStamper = dfsle.Recipient.fromSource(
                lstAgencyStamper[0], lstAgencyStamper[1], null, ('Agency Stamper ' + count), null
            ).withRoutingOrder(count).withTabs(stampTabList);
            
            recipients.add(agencyStamper);
            count++;
            
            //add CC as brokker will recieve a copy 
            if(agencyEmail != null){
                dfsle.Recipient agnecy = dfsle.Recipient.fromSource(
                        'Agency', // Recipient name
                        agencyEmail, // Recipient email
                        null, //Optional phone number
                        'CC', //Role Name. Specify the exact role name from template
                        null).withType(dfsle.Recipient.TYPE_CARBON_COPY);
                recipients.add(agnecy);
                count++;
            }
        }
        
        return recipients;
    }
    
    private static EmailTemplate getEmailTemplate(String documentType) {
        // You can customize this method based on the email template to use
        return [SELECT Id, Name, HtmlValue, Body, Subject
                FROM EmailTemplate
                WHERE DeveloperName = 'Agency_NOC_DocuSign'
                LIMIT 1];
    }
    
    private static String formatEmailSubject(EmailTemplate template, String agencyName) {
        return agencyName != null ?
            template.Subject.replace('{!Agency__c.Name}', agencyName) :
            template.Subject.replace('{!Agency__c.Name}', '');
    }

    @Future(callout=true)
    public static void sendDocumentForSignatureUsingDocIds(set<Id> agencyIds, String documentType, String tempID,List<String> documentIds) {
        // Query the Agency record
        List<Agency__c> agencies = [
            SELECT Id, Name, Email__c, Company_Email__c,
            Company_Alternate_Email_1__c FROM Agency__c
            WHERE Id IN :agencyIds
        ];
        
        if(agencies.isEmpty()) {
            return;
        }
        
        List<Agency__c> listAgencies = new List<Agency__c>();
        
        for(Agency__c objAgency : agencies) {
            string documentTypeforlikeQuery = '%' + documentType + '%';
            Id mySourceId = objAgency.Id;
            
            // Query Content Document Links
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId,
                       ContentDocument.FileType, ContentDocument.FileExtension,
                       ContentDocument.LatestPublishedVersionId,
                       ContentDocument.LatestPublishedVersion.VersionData,
                       ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery
                AND LinkedEntityId IN :agencyIds
                and ContentDocumentId in:documentIds
                ORDER BY SystemModstamp DESC
            ];
            
            List<Id> docids = new List<Id>();

            for(ContentDocumentLink cdl : cdls)
                docids.add(cdl.ContentDocument.LatestPublishedVersionId);


            if(!docids.isEmpty()) {
                
                List<ContentVersion> cv = [SELECT FileType, Title, ContentDocumentId,versionData
                                   FROM ContentVersion
                                   WHERE Id in:docids];

                List<dfsle.Document> myDocuments = new List<dfsle.Document>();
                List<dfsle.Document> myDocumentsTemp = new List<dfsle.Document>();
				
                for(ContentVersion cver : cv){
                    // Create DocuSign Document
                    //myDocument = myDocument.withReplacement(dfsle.Document.fromFile(cver));
                    //dfsle.UUID templateId = dfsle.UUID.parse(tempID);
                    //dfsle.Document myDocument1 = dfsle.Document.fromTemplate(templateId, 'Apex Template');
                    dfsle.Document myDocument1 = dfsle.Document.fromFile(cver);
                    myDocumentsTemp.add(myDocument1);
                }
                
                for(dfsle.Document doc : myDocumentsTemp){
                    dfsle.UUID templateId = dfsle.UUID.parse(tempID);
                	dfsle.Document myDocument = dfsle.Document.fromTemplate(templateId, 'Apex Template');
                    myDocument = myDocument.withReplacement(doc);
                    myDocuments.add(myDocument);
                }
                
                // Get Recipients
                String emailValue = objAgency.Email__c != null ? objAgency.Email__c :
                    (objAgency.Company_Email__c != null ? objAgency.Company_Email__c :
                    objAgency.Company_Alternate_Email_1__c);
                List<dfsle.Recipient> recipients = getAllRecipientsFromAgencyForMultipleDoc(
                    objAgency.Id,
                objAgency.Name,
                emailValue,
				cv.size()
                    
                );
				
                
                // Get Email Template
                EmailTemplate template = getEmailTemplate(documentType);
                String subject = formatEmailSubject(template, objAgency.Name);
                
                //Added by Sujata
                Integer expiryDays = Integer.valueOf(Label.DocuSign_Envelope_Expiry_Days);
                 dfsle.Notifications notifications = new dfsle.Notifications(
                 true,2,1,true,expiryDays, 10, false );
                
                // Create and Send Envelope
                if(!Test.isRunningTest()) {
                    dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                     new dfsle.Entity(mySourceId))
                    .withDocuments(myDocuments)
                    //.withEmail(subject, template.Body)
                    .withRecipients(recipients)
                    .withNotifications(notifications);
                    
                    
                    dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
                }
                
                // Update Agency Status
                // objAgency.Agreement_Status__c = 'Agreement Sent for Agency Signature';
                objAgency.NOC_Sent__c = true; 
                // objAgency.Agreement_Sent_Date__c = System.Today();
                listAgencies.add(objAgency);
            }
        }
        
        // Update Records
        if(!listAgencies.isEmpty()) {
            update listAgencies;
        }
    }
}