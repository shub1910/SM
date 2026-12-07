public class SendFGRAgreementFuture {
    //SendAgencyAgreementFuture.sendDocumentForSignature(,'Agency_Agreement','');
    @Future(callout=true)
    public static void sendDocumentForSignature(set<Id> bookingIds, String documentType, String tempID) {
        string BuyerEmail;
        Account accObj;
        
        // Query the Agency record
        List<Fixed_Guaranteed_Returns__c> fgrRecs = [SELECT Id, Name, Sales_Booking__c, Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Email_Address__c,Account__r.Email_Address__c,
                                                     Account__r.Name,Customer_Unit__c, Customer_Unit__r.Account__r.Email_Address__c, 
                                                     Project__r.name, Customer_Unit__r.Name FROM Fixed_Guaranteed_Returns__c 
                                                     WHERE Id IN: bookingIds];
        
        if(fgrRecs.isEmpty()) {
            return;
        }
        
        Set<Id> fgrIds = new Set<Id>{fgrRecs[0]?.Id};
            
        List<Buyer__c> lstBuyers = [SELECT Id, Account__r.Email_Address__c, Email__c, Sales_Booking__c FROM Buyer__c WHERE Sales_Booking__c = :fgrRecs[0].Sales_Booking__c AND Status__c = 'Active' order by Primary_Party__c desc limit 3];
        
        if(fgrRecs[0].Sales_Booking__r.Account__c != null) 
            accObj = [SELECt Id, Name, Email_Address__c FROM Account WHERE Id = :fgrRecs[0].Sales_Booking__r.Account__c];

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
        List<Sales_Booking__c> salesbooklist = new List<Sales_Booking__c>();
        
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
              
                List<dfsle.Recipient> recipients = getAllRecipientsFromAgency(fgr.Id, accObj, lstBuyers);
                
                // Get Email Template
                EmailTemplate template = getEmailTemplate(documentType);
                String body = formatEmailSubject(template, fgr.Account__r.Name);
                String CU_Name = String.isNotBlank(fgr.Customer_Unit__r.Name) ? ' - ' + fgr.Customer_Unit__r.Name : '';
                String subject = template.Subject + CU_Name;
                // Create and Send Envelope
                if(!Test.isRunningTest()) {
                    dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                        new dfsle.Entity(mySourceId))
                        .withDocuments(new List<dfsle.Document> { myDocument })
                        .withEmail(subject, body)
                        .withRecipients(recipients);
                    
                    dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
                }
                
                Fixed_Guaranteed_Returns__c fgr1 = new Fixed_Guaranteed_Returns__c();
                fgr1.Status__c = 'FGR Agreement Sent';
                fgr1.Id = fgr.Id;
                fgrList.add(fgr1);
                
                Sales_Booking__c salesbooking = new Sales_Booking__c();
                salesbooking.FGR_Agreement_Sent__c = true;
                salesbooking.FGR_Status__c = 'FGR Agreement Sent';
                salesbooking.id = fgr.Sales_Booking__c;
                salesbooklist.add(salesbooking);
                
            }
        }
        if(!fgrList.isEmpty()){
            update fgrList; 
        }
        if(!salesbooklist.isEmpty()){
            update salesbooklist; 
        }
        
        // Update Records
        // if(!listAgencies.isEmpty()) {
        //     update listAgencies;
        // }
    }
    
    private static List<dfsle.Recipient> getAllRecipientsFromAgency(
        Id fgrId, Account accObj, list<Buyer__c> lstBuyers
        
    ) {
        List<dfsle.Recipient> recipients = new List<dfsle.Recipient>();
        Integer count = 1;
        
        // Get FGR Signer and Stamper labels
        List<String> lstFGRAnchors = Label.FGR_Anchor.split(',');
        List<String> lstFGRSamanaApprover = Label.FGR_Samana_approver.split(',');
        List<String> lstFGRSamanaSigner = Label.FGR_Samana_Signer.split(',');
        //List<String> lstFGRSamanaStamper = Label.FGR_Samana_Stamper.split(',');
        
        if(lstBuyers.size() > 0 && accObj != null) {

            // Add Client Signer
            String ClientName;
            String fgrEmail = lstBuyers[0].Account__r.Email_Address__c != null ? lstBuyers[0].Account__r.Email_Address__c : accObj.Email_Address__c;
            
            if(accObj != null) ClientName = accObj.Name;

            dfsle.Tab signTabs = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                    lstFGRAnchors[0], false, false, 'right', true, true, 'pixels', 0, 0
                ));
            
            dfsle.Recipient clientSigner = dfsle.Recipient.fromSource(
                clientName, fgrEmail, null, ('Client Signer ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs });
            
            System.debug('*****clientSigner : ' +clientSigner);
            recipients.add(clientSigner);   
            count++;

            // Add Client2 Signer
            if(lstBuyers.size() > 1)
            {
                fgrEmail = lstBuyers[1].Account__r.Email_Address__c != null ? lstBuyers[1].Account__r.Email_Address__c : lstBuyers[1].Email__c;

                dfsle.Tab signTabs2 = new dfsle.SignHereTab()
                    .withAnchor(new dfsle.Tab.Anchor(
                        lstFGRAnchors[1], false, false, 'right', true, true, 'pixels', 0, 0
                    ));
                dfsle.Recipient clientSigner2 = dfsle.Recipient.fromSource(
                    clientName, fgrEmail, null, ('Client Signer2 ' + count), null
                ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs2 });
                
                System.debug('*****clientSigner2 : ' +clientSigner2);
                recipients.add(clientSigner2);   
                count++;
            }

            // Add Client3 Signer
            if(lstBuyers.size() > 2)
            {
                fgrEmail = lstBuyers[2].Account__r.Email_Address__c != null ? lstBuyers[2].Account__r.Email_Address__c : lstBuyers[2].Email__c;

                dfsle.Tab signTabs3 = new dfsle.SignHereTab()
                    .withAnchor(new dfsle.Tab.Anchor(
                        lstFGRAnchors[2], false, false, 'right', true, true, 'pixels', 0, 0
                    ));
                dfsle.Recipient clientSigner3 = dfsle.Recipient.fromSource(
                    clientName, fgrEmail, null, ('Client Signer2 ' + count), null
                ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs3 });
                
                System.debug('*****clientSigner3 : ' +clientSigner3);
                recipients.add(clientSigner3);   
                count++;
            }
            
            //Add samana Approver
            dfsle.Tab approveTab = new dfsle.ApproveTab()
                .withAnchor(new dfsle.Tab.Anchor(lstFGRAnchors[3], false, false, 'right', true, true, 'pixels', 0, 0)); 
            
            dfsle.Recipient samanaApprover = dfsle.Recipient.fromSource(
                lstFGRSamanaApprover[0], lstFGRSamanaApprover[1], null, ('DOCUMENT CONTROL'), null 
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { approveTab });
            recipients.add(samanaApprover);
            count++;
            
            // Add samana Sign & Stamper
            dfsle.Tab signTabs4 = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                    lstFGRAnchors[4], false, false, 'right', true, true, 'pixels', 0, 0
                ));
            
            dfsle.Tab stampHereTab = new dfsle.SignHereTab()
                .withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null))
                .withAnchor(new dfsle.Tab.Anchor(lstFGRAnchors[4], false, false, 'right', true, true, 'pixels', 200, 0));
            
            dfsle.Recipient samanaSigner = dfsle.Recipient.fromSource(
                lstFGRSamanaSigner[0], lstFGRSamanaSigner[1], null, ('FGR Signer & Stamper' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs4, stampHereTab });
            
            recipients.add(samanaSigner);
            count++;
            
            /*
            //Add Samana Stamp
            dfsle.Tab stampHereTab = new dfsle.SignHereTab()
            .withStamp(new dfsle.SignHereTab.Stamp('stamp', null, null, null, null, null, null, null))
            .withAnchor(new dfsle.Tab.Anchor(lstFGRAnchors[2], false, false, 'right', true, true, 'pixels', 200, 0));
            
            dfsle.Recipient samanaStamper = dfsle.Recipient.fromSource(
            lstFGRSamanaStamper[0], lstFGRSamanaStamper[1], null, ('FGR Stamper ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> {stampHereTab });
            
            recipients.add(samanaStamper);
            count++;
            */
        }
        return recipients;
    }
    
    private static EmailTemplate getEmailTemplate(String documentType) {
        // You can customize this method based on the email template to use
        return [SELECT Id, Name, HtmlValue, Body, Subject 
                FROM EmailTemplate 
                WHERE DeveloperName = 'FGR_Agreement_DocuSign' 
                LIMIT 1];
    }
    
    private static String formatEmailSubject(EmailTemplate template, String clientName) {
        return clientName != null ?
            template.Body.replace('{clientName}', clientName) : '';
    }
}