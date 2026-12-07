public class SendFGRNOCFuture {
    //SendAgencyAgreementFuture.sendDocumentForSignature(,'Agency_Agreement','');
    @Future(callout=true)
    public static void sendDocumentForSignature(set<Id> bookingIds, String documentType, String tempID) {
        // Query the Agency record
        List<Fixed_Guaranteed_Returns__c> fgrRecs = [SELECT Id, Name, Sales_Booking__c, Sales_Booking__r.Account__r.Email_Address__c,Account__r.Email_Address__c,
                                                        Account__r.Name,Customer_Unit__c, Customer_Unit__r.Account__r.Email_Address__c FROM Fixed_Guaranteed_Returns__c 
                                                        WHERE Id IN: bookingIds];
        
        if(fgrRecs.isEmpty()) {
            return;
        }
        Set<Id> fgrIds = new Set<Id>{fgrRecs[0]?.Id};
        string documentTypeforlikeQuery = '%' + documentType + '%';
        // Query Content Document Links
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, 
                       ContentDocument.FileType, ContentDocument.FileExtension, 
                       ContentDocument.LatestPublishedVersionId, 
                       ContentDocument.LatestPublishedVersion.VersionData, 
                       ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery 
                AND LinkedEntityId IN :fgrIds
                ORDER BY SystemModstamp DESC LIMIT 1
            ];
        List<Fixed_Guaranteed_Returns__c> fgrList = new List<Fixed_Guaranteed_Returns__c>();
        for(Fixed_Guaranteed_Returns__c fgr : fgrRecs) {
            Id mySourceId = fgr.Id;
            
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
                String emailValue = fgr.Account__r.Email_Address__c != null ? fgr.Account__r.Email_Address__c :
                    (fgr.Customer_Unit__r.Account__r.Email_Address__c != null ? fgr.Customer_Unit__r.Account__r.Email_Address__c :
                    fgr.Sales_Booking__r.Account__r.Email_Address__c);
                List<dfsle.Recipient> recipients = getAllRecipientsFromAgency(fgr.Id,fgr.Account__r.Name,emailValue);
                
                // Get Email Template
                EmailTemplate template = getEmailTemplate(documentType);
                String body = formatEmailSubject(template, fgr.Account__r.Name);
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
                // fgr.FGR_Agreement_sent__c = true;
                // fgr.Agreement_Sent_Date__c = System.Today();
                // fgrList.add(fgr);
            }
        }
        
        // Update Records
        // if(!listAgencies.isEmpty()) {
        //     update listAgencies;
        // }
    }
    
    private static List<dfsle.Recipient> getAllRecipientsFromAgency(
        Id fgrId, String clientName, String fgrEmail
        
    ) {
        List<dfsle.Recipient> recipients = new List<dfsle.Recipient>();
        Integer count = 1;
        
        // Get FGR Signer and Stamper labels
        List<String> lstFGRAnchors = Label.FGR_Anchor.split(',');
        List<String> lstFGRSamana = Label.FGR_Samana_Signer.split(',');
        
        if(String.isNotBlank(fgrEmail) && String.isNotBlank(clientName)) {
            // Add Agency Signer
            dfsle.Tab signTabs = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                lstFGRAnchors[0], false, false, 'right', true, true, 'pixels', 0, 0
                ));
            
            dfsle.Recipient clientSigner = dfsle.Recipient.fromSource(
                clientName, fgrEmail, null, ('Client Signer ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs });
            
            recipients.add(clientSigner);
            count++;
            
            // Add samana stamp
            dfsle.Tab signTabs1 = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                lstFGRAnchors[1], false, false, 'right', true, true, 'pixels', 0, 0
                ));
            
            dfsle.Recipient samanaSigner = dfsle.Recipient.fromSource(
                lstFGRSamana[0], lstFGRSamana[1], null, ('FGR Signer ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs1 });
            
            recipients.add(samanaSigner);
            count++;
        }
        return recipients;
    }
    
    private static EmailTemplate getEmailTemplate(String documentType) {
        // You can customize this method based on the email template to use
        return [SELECT Id, Name, HtmlValue, Body, Subject 
                FROM EmailTemplate 
                WHERE DeveloperName = 'FGR_NOC_DocuSign' 
                LIMIT 1];
    }
    
    private static String formatEmailSubject(EmailTemplate template, String clientName) {
        return clientName != null ?
            template.Body.replace('{clientName}', clientName) : '';
    }
}