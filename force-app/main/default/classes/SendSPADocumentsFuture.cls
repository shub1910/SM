public class SendSPADocumentsFuture {
    //SendSPADocumentsFuture.sendDocumentForSignature(,'URRF','');
    @Future(callout=true)
    public static void sendDocumentForSignature(set<Id> CuIds, String documentType, String tempID) {
        // Query the Customer Unit record
        List<Customer_Unit__c> customerUnits = [
            SELECT Id, Name, Sales_Booking__c, SPA_Status__c, 
                   Sales_Booking__r.POA_Email__c, Sales_Booking__r.POA_Name__c,
                   Project__r.Operating_Unit__r.SPA_Authorize_Signatory__c,
                   Project__r.Operating_Unit__r.SPA_Authorize_Signatory_Email__c
        FROM Customer_Unit__c
            WHERE Id IN  :CuIds
        ];
        
        if(customerUnits.isEmpty()) {
            return;
        }
        
        List<Customer_Unit__c> listCU = new List<Customer_Unit__c>();
        Id salesBookingId;
        for(Customer_Unit__c objCU : customerUnits) {
            string documentTypeforlikeQuery = '%' + documentType + '%';
             salesBookingId = objCU.Sales_Booking__c;
            Id mySourceId = objCU.Id;
            
            // Query Content Document Links
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, 
                       ContentDocument.FileType, ContentDocument.FileExtension, 
                       ContentDocument.LatestPublishedVersionId, 
                       ContentDocument.LatestPublishedVersion.VersionData, 
                       ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.Title LIKE :documentTypeforlikeQuery 
                AND LinkedEntityId IN :cuIds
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
                List<dfsle.Recipient> recepients = getAllRecepientsFromSalesBooking(
                    salesBookingId,
                    objCU.Sales_Booking__r.POA_Email__c,
                    objCU.Sales_Booking__r.POA_Name__c,
                    objCU.Project__r.Operating_Unit__r.SPA_Authorize_Signatory__c,
                    objCU.Project__r.Operating_Unit__r.SPA_Authorize_Signatory_Email__c
                );
                
                // Get Email Template
                EmailTemplate template = getEmailTemplate(documentType);
                String subject = formatEmailSubject(template, objCU.Name);
                
                //Added by Sujata
                Integer expiryDays = Integer.valueOf(Label.DocuSign_Envelope_Expiry_Days);
                dfsle.Notifications notifications = new dfsle.Notifications(
                    true,2,1,true,expiryDays, 10, false );
                
                // Create and Send Envelope
                dfsle.Envelope dsEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                    new dfsle.Entity(mySourceId))
                    .withDocuments(new List<dfsle.Document> { myDocument })
                    .withEmail(subject, template.Body)
                    .withRecipients(recepients)
                    .withNotifications(notifications);

                
                if(!Test.isRunningTest()) {
                    dsEnvelope = dfsle.EnvelopeService.sendEnvelope(dsEnvelope, true);
                }
                
                // Update Customer Unit Status
                if(documentType.containsIgnoreCase('SPA')) {
                    objCU.SPA_Status__c = 'SPA Sent for Buyer Signature';
                    listCU.add(objCU);
                }
            }
        }
        
        // Update Records
        if(!listCU.isEmpty()) {
            update listCU;
        }
        
        // Update Sales Booking
        updateSalesBooking(salesBookingId, documentType);
    }
    
    private static List<dfsle.Recipient> getAllRecepientsFromSalesBooking(
        Id salesBookingId, String strPAOMAIL, String strPOANAME, 
        String strAUName, String strAUEmail
    ) {
        List<dfsle.Recipient> recepients = new List<dfsle.Recipient>();
        Integer count = 1;
        List<String> lstPurcherAnchors = Label.Purchaser_Anchor.split(',');
        if(String.isNotBlank(strPAOMAIL) && String.isNotBlank(strPOANAME)) {
            dfsle.Tab signTabs = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                    lstPurcherAnchors[count-1], false, false, 'right', true, true, 'pixels', 0, 0
                ));
            
            dfsle.Recipient myRecipient1 = dfsle.Recipient.fromSource(
                strPOANAME, strPAOMAIL, null, ('Normal Signer ' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs });
            
            recepients.add(myRecipient1);
            count++;
        } else {
            List<Buyer__c> buyers = [
                SELECT Id, Name, Email__c, Primary_Party__c, Emirates_ID__c, UAE_Residence__c 
                FROM Buyer__c 
                WHERE Sales_Booking__c = :salesBookingId 
                ORDER BY Primary_Party__c DESC
            ];
            
            for(Buyer__c buyer : buyers) {
                dfsle.Tab signTabs = new dfsle.SignHereTab()
                    .withAnchor(new dfsle.Tab.Anchor(
                        lstPurcherAnchors[count-1], false, false, 'right', true, true, 'pixels', 0, 0
                    ));
                
                dfsle.Recipient recipient = dfsle.Recipient.fromSource(
                    buyer.Name, buyer.Email__c, null, ('Normal Signer ' + count), null
                ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabs });
                
                recepients.add(recipient);
                count++;
            }
        }
        /*
        if(String.isNotBlank(strAUEmail) && String.isNotBlank(strAUName)) {
            dfsle.Tab signTabsDev = new dfsle.SignHereTab()
                .withAnchor(new dfsle.Tab.Anchor(
                    Label.SOL_Stam_Placeholder.split(',')[1], false, false, 'right', true, true, 'pixels', 20, 0
                ));
            
            recepients.add(dfsle.Recipient.fromSource(
                strAUName, strAUEmail, null, ('SAMANA Signer' + count), null
            ).withRoutingOrder(count).withTabs(new List<dfsle.Tab> { signTabsDev }));
        }
        */
        return recepients;
    }
    
    private static EmailTemplate getEmailTemplate(String documentType) {
        String developerName = documentType == 'URRF' ? 'RC_Docusign' : 'SPA_DoCusign';
        return [SELECT Id, Name, HtmlValue, Body, Subject 
                FROM EmailTemplate 
                WHERE DeveloperName = :developerName 
                LIMIT 1];
    }
    
    private static String formatEmailSubject(EmailTemplate template, String customerUnitName) {
        return customerUnitName != null ? 
            template.Subject.replace('{!Customer_Unit__c.Name}', customerUnitName) : 
            template.Subject.replace('{!Customer_Unit__c.Name}', '');
    }
    
    private static void updateSalesBooking(Id salesBookingId, String documentType) {
        // BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
        Sales_Booking__c objSB = new Sales_Booking__c(Id = salesBookingId);
        
        if(documentType.containsIgnoreCase('SPA')) {
            objSB.SPA_Status__c = 'SPA Sent for Buyer Signature';
            objSB.SPA_Is_Sent_Via__c = 'DocuSign';
        } else if(documentType.containsIgnoreCase('URRF')) {
            objSB.RC_Send__c = true;
            objSB.URRF_Sent_For_Signature__c = true;
            objSB.URRF_Sent_For_Sign_Date__c = System.now();
        }
        // Long slaMinutes =  Integer.valueOf(System.Label.URRF_Rejection_Time) *60*60*1000;
        // objSB.Due_Date_For_URRF_sign__c = BusinessHours.add(bh.Id, system.now(), slaMinutes); 
        objSB.Due_Date_For_URRF_sign__c = DateTime.now().addHours(Integer.ValueOf(System.Label.AutoTimeOutURRF_Hours)); 
        update objSB;
    }
}