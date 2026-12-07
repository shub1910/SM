/*********************************************************************************************************************************************************************
 * DATE             AUTHOR              VERSION             DESCRIPTION
 * 24-JUN-2025      Deepak Patil        1.1                 Commented Status Updates on SB for Docusign Completed by Buyer, Sales Admin and Doc Control as these are 
 *                                                          done from flow on Task Closure.
 * 
 **********************************************************************************************************************************************************************/

public class DocuSignRecipientStatusHandler {
    private Map<Id, List<dfsle__RecipientStatus__c>> envelopeToRecipientsMap;
    private Set<Id> processedEnvelopes;
    private Set<String> ignoreDealStatus = new Set<String> {'Under Cancellation','Sold','Rejected','Auto Cancelled','Auto Rejected','Token Payment Rejected','KYC Rejected','Proof Of Payment Rejected','URF Time Out','Cancelled','Timed Out'} ;
    
    public DocuSignRecipientStatusHandler() {
        this.envelopeToRecipientsMap = new Map<Id, List<dfsle__RecipientStatus__c>>();
        this.processedEnvelopes = new Set<Id>();
    }
    
    public void handleAfterInsert(List<dfsle__RecipientStatus__c> newRecipients) {
        System.debug('DEBUG START: handleAfterInsert with recipients: ' + JSON.serialize(newRecipients));
        // Group recipients by envelope
        for(dfsle__RecipientStatus__c recipient : newRecipients) {
            if(!envelopeToRecipientsMap.containsKey(recipient.dfsle__EnvelopeStatus__c)) {
                envelopeToRecipientsMap.put(recipient.dfsle__EnvelopeStatus__c, new List<dfsle__RecipientStatus__c>());
            }
            envelopeToRecipientsMap.get(recipient.dfsle__EnvelopeStatus__c).add(recipient);
        }
        
        // Get all relevant envelope details
        Map<Id, dfsle__EnvelopeStatus__c> envelopeMap = new Map<Id, dfsle__EnvelopeStatus__c>([SELECT Id, Customer_Unit__c, dfsle__EmailSubject__c, dfsle__Status__c, dfsle__DocuSignId__c FROM dfsle__EnvelopeStatus__c WHERE Id IN :envelopeToRecipientsMap.keySet()]);
        
        // Get recipient roles
        Set<String> docuSignIds = new Set<String>();
        for(dfsle__EnvelopeStatus__c env : envelopeMap.values()) {
            if(env.dfsle__DocuSignId__c != null) {
                docuSignIds.add(env.dfsle__DocuSignId__c);
            }
        }
        Map<String, Map<String, String>> envelopeRoles = getEnvelopeRoles(docuSignIds);
        
        // Process each envelope's recipients
        Map<Id, Sales_Booking__c> salesBookingsToUpdate = new Map<Id, Sales_Booking__c>();
        
        for(Id envelopeId : envelopeToRecipientsMap.keySet()) {
            dfsle__EnvelopeStatus__c envelope = envelopeMap.get(envelopeId);
            if((envelope.dfsle__EmailSubject__c?.containsIgnoreCase('Sales and Purchase Agreement') || envelope.dfsle__EmailSubject__c?.containsIgnoreCase('Booking Form')) && envelope.dfsle__Status__c != 'Voided'  && envelope.dfsle__Status__c != 'Declined' && envelope.Customer_Unit__c != null) {
                processEnvelopeRecipients(envelope, envelopeToRecipientsMap.get(envelopeId), envelopeRoles.get(envelope.dfsle__DocuSignId__c), salesBookingsToUpdate);
            }
        }
        if(!salesBookingsToUpdate.isEmpty()) {
            update salesBookingsToUpdate.values();
        }
        List<case> caseList = [SELECT id,Sales_Booking__c,Signed_SPA__c,Signed_SPA_Date__c FROM case WHERE Sales_Booking__c IN: salesBookingsToUpdate.keySet()
                                 AND (RecordType.Name = 'Addition_of_Joint_Buyer' OR RecordType.Name = 'Deletion_of_Joint_Buyer' OR RecordType.Name = 'Upgrade/Downgrade') AND Status != 'Closed'];
        List<case> caseToUpdate = new List<Case>();
        for(case caseObj :caseList){
            if(salesBookingsToUpdate.containsKey(caseObj.Sales_Booking__c)){
                if(salesBookingsToUpdate.get(caseObj.Sales_Booking__c).SPA_Signed_by_Final_Authority__c){
                    caseObj.Signed_SPA__c = true;
                    caseObj.Signed_SPA_Date__c = System.today();
                    caseObj.SPA_Signed_by_Buyer__c = true;
                    caseToUpdate.add(caseObj);
                }   
            }
        }
        if(caseToUpdate.size() > 0){
            Update caseToUpdate;
        }
    }
    
    private Map<String, Map<String, String>> getEnvelopeRoles(Set<String> docuSignIds) {
        Map<String, Map<String, String>> envelopeRoles = new Map<String, Map<String, String>>();
        for(dfsle__Recipient__c recipient : [SELECT dfsle__Role__c, dfsle__Email__c, dfsle__Envelope__r.dfsle__DocuSignId__c FROM dfsle__Recipient__c WHERE dfsle__Envelope__r.dfsle__DocuSignId__c IN :docuSignIds]) {
            if(!envelopeRoles.containsKey(recipient.dfsle__Envelope__r.dfsle__DocuSignId__c)) {
                envelopeRoles.put(recipient.dfsle__Envelope__r.dfsle__DocuSignId__c, 
                                new Map<String, String>());
            }
            envelopeRoles.get(recipient.dfsle__Envelope__r.dfsle__DocuSignId__c).put(recipient.dfsle__Email__c, recipient.dfsle__Role__c?.toUpperCase());
        }
        return envelopeRoles;
    }
    
    private void processEnvelopeRecipients(dfsle__EnvelopeStatus__c envelope, List<dfsle__RecipientStatus__c> recipients, Map<String, String> recipientRoles, Map<Id, Sales_Booking__c> salesBookingsToUpdate) {

        
        // Get Customer Units and their Sales Bookings
        Map<Id, Customer_Unit__c> customerUnits = new Map<Id, Customer_Unit__c>([SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Id = :envelope.Customer_Unit__c]);
        if(customerUnits.isEmpty()) {
            System.debug('DEBUG: No customer units found, returning');
            return;
        }
        
        Map<Id, Sales_Booking__c> existingBookings = new Map<Id, Sales_Booking__c> ([SELECT Id, Deal_status__c, SPA_Signed_by_Buyer__c, SPA_Signed_by_Buyer_Date__c, SPA_Singed_by_Sales_Admin__c, SPA_Singed_by_Sales_Admin_Date__c, SPA_verified_by_document_control__c,
                                                     SPA_verified_by_document_control_Date__c, SPA_Signed_by_Final_Authority__c, SPA_Signed_by_Final_Authority_Date__c, URF_Signed_By_Buyer__c, URF_Signed_By_Buyer_DateTime__c, New_Buyer_Added__c, 
                                                     New_Buyer_KYC_Done__c, New_Buyer_SPA_Generated__c FROM Sales_Booking__c WHERE Id IN 
                                                     (SELECT Sales_Booking__c FROM Customer_Unit__c WHERE Id = :envelope.Customer_Unit__c)]);
        
        // Process each recipient
        for(dfsle__RecipientStatus__c recipient : recipients) {

            String role = recipientRoles?.get(recipient.dfsle__Email__c);
            System.debug('DEBUG: Recipient role: ' + role);
            if(role == null) {
                System.debug('DEBUG: No role found for recipient, skipping');
                continue;
            }
            
            Customer_Unit__c cu = customerUnits.get(envelope.Customer_Unit__c);
            if(cu?.Sales_Booking__c == null) {
                System.debug('DEBUG: No Sales Booking found for Customer Unit, skipping');
                continue;
            }
            
            Sales_Booking__c existingBooking = existingBookings.get(cu.Sales_Booking__c);
            if(existingBooking == null) {
                System.debug('DEBUG: No existing booking found, skipping');
                continue;
            }
            
            Sales_Booking__c booking = salesBookingsToUpdate.containsKey(cu.Sales_Booking__c) ? salesBookingsToUpdate.get(cu.Sales_Booking__c) : new Sales_Booking__c(Id = cu.Sales_Booking__c);
            
            // Process based on role
            if(role == 'SALES ADMIN') {
                System.debug('DEBUG: Processing Sales Admin role');
                if(recipient.dfsle__Status__c == 'Sent' && !existingBooking.SPA_Signed_by_Buyer__c) {
                    booking.SPA_Signed_by_Buyer__c = true;
                    if(booking.New_Buyer_Added__c == true && booking.New_Buyer_KYC_Done__c == true && booking.New_Buyer_SPA_Generated__c == true){
                        booking.New_Buyer_Added__c = False;
                    }
                    booking.SPA_Signed_by_Buyer_Date__c = System.Now();
                    // booking.SPA_Status__c = 'SPA Signed By Buyer';     //v1.1 Change
                    // booking.Deal_Status__c = 'SPA Generated - Execution in Progress'; //v1.1 Change
                    System.debug('DEBUG: Updated Buyer signature status');

                } else if(recipient.dfsle__Status__c == 'Completed' && !existingBooking.SPA_Singed_by_Sales_Admin__c) {
                    booking.SPA_Singed_by_Sales_Admin__c = true;
                    booking.SPA_Singed_by_Sales_Admin_Date__c = System.Now();
                    // booking.SPA_Status__c = 'SPA Under Execution - Verified by Sales Admin'; //v1.1 Change
                    // booking.Deal_Status__c = 'SPA Generated - Execution in Progress'; //v1.1 Change
                    System.debug('DEBUG: Updated Sales Admin signature status');
                }
            } 
            // update this 
            if(role.containsIgnoreCase('SAMANA Signer')) {
                System.debug('DEBUG: Processing SAMANA Signer in urf  role');
                if(recipient.dfsle__Status__c == 'Sent' && !existingBooking.URF_Signed_By_Buyer__c) {
                    booking.URF_Signed_By_Buyer__c = true;
                    booking.URF_Signed_By_Buyer_DateTime__c = System.now();
                    booking.Deal_Status__c = 'Under Verification';
                }
            }

            if(role == 'DOCUMENT CONTROL' && recipient.dfsle__Status__c == 'Completed' && !existingBooking.SPA_verified_by_document_control__c) {
                System.debug('DEBUG: Processing Document Control role');
                booking.SPA_verified_by_document_control__c = true;
                booking.SPA_verified_by_document_control_Date__c = System.Now();
                // booking.SPA_Status__c = 'SPA Verified by Document Control'; //v1.1 Change
                // booking.Deal_Status__c = 'SPA Generated - Execution in Progress'; //v1.1 Change
                System.debug('DEBUG: Updated Document Control verification status');
            } 

            if(role == 'FINAL AUTHORITY' && recipient.dfsle__Status__c == 'Completed'  && !existingBooking.SPA_Signed_by_Final_Authority__c) {
                booking.SPA_Signed_by_Final_Authority__c = true;
                booking.SPA_Signed_by_Final_Authority_Date__c = System.now();
                if(!ignoreDealStatus.contains(existingBooking.Deal_Status__c)) {
                    booking.Deal_Status__c = 'Sold';
                    booking.SPA_Status__c = 'SPA Executed';
                }
                System.debug('DEBUG: Updated SOL signature status');
            }
            
            salesBookingsToUpdate.put(cu.Sales_Booking__c, booking);
            System.debug('DEBUG: Updated booking: ' + JSON.serialize(booking));
        }
    }
}