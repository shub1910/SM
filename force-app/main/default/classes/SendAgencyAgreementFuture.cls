public class SendAgencyAgreementFuture {
    //SendAgencyAgreementFuture.sendDocumentForSignature(,'Agency_Agreement','');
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
                String body = formatEmailSubject(template, objAgency.Name);
                String subject = template.Subject;
                // Create and Send Envelope
                if(!Test.isRunningTest()) {
                    dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                        new dfsle.Entity(mySourceId))
                    .withDocuments(new List<dfsle.Document> { myDocument })
                    .withEmail(subject, body)
                        .withRecipients(recipients);
                    
                    
                    dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
                }
                
                // Update Agency Status
                // objAgency.Agreement_Status__c = 'Agreement Sent for Agency Signature';
                objAgency.Agreement_sent__c = true;
                objAgency.Agreement_Status__c = 'SENT TO BROKER FOR SIGNATURE';
                objAgency.Agreement_Sent_Date__c = System.Today();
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
        
        if(String.isNotBlank(agencyEmail) && String.isNotBlank(agencyName)) {
            // Add Agency Signer
            dfsle.Tab signTabs = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                lstAgencyAnchors[0], false, false, 'right', true, true, 'pixels', 0, 0
                ));
            
            dfsle.Recipient agencySigner = dfsle.Recipient.fromSource(
                agencyName, agencyEmail, null, ('Agency Signer ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs });
            
            recipients.add(agencySigner);
            count++;
            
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
    
    private static EmailTemplate getEmailTemplate(String documentType) {
        // You can customize this method based on the email template to use
        return [SELECT Id, Name, HtmlValue, Body, Subject 
                FROM EmailTemplate 
                WHERE DeveloperName = 'Agency_Agreement_DocuSign' 
                LIMIT 1];
    }
    
    private static String formatEmailSubject(EmailTemplate template, String agencyName) {
        return agencyName != null ?
            template.Body.replace('{!Agency__c.Name}', agencyName) :
            template.Body.replace('{!Agency__c.Name}', '');
    }
}