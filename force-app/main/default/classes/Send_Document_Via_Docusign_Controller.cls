public without sharing class Send_Document_Via_Docusign_Controller {
    
    @AuraEnabled(cacheable=true)
    public static string sendSPAViaDocusign(Id salesBookingId, String documentType){

        Id bookingId;
        System.debug('bookingId==>'+salesBookingId);
        Schema.SObjectType sobjectType = Id.valueOf(salesBookingId).getSObjectType();
        String sobjectName = sobjectType.getDescribe().getName();
        if(sobjectName == 'Case'){
            Case cs = [SELECT Id, New_Customer_Unit__r.Sales_Booking__c, New_Sales_Booking__c FROM Case WHERE Id =: salesBookingId];
            bookingId = cs?.New_Sales_Booking__c != null ? cs.New_Sales_Booking__c : cs.New_Customer_Unit__r.Sales_Booking__c;
        } else {
            bookingId = salesBookingId;
        }

        List<Customer_Unit__c> lstCu = [SELECT Id, Sales_Booking__r.RC_Send__c, SPA_Status__c, Sales_Booking__r.SPA_Send_To_buyer__c FROM Customer_Unit__c WHERE Sales_Booking__c =:bookingId];
        Set<Id> cuIds = new Set<Id>();
        for(Customer_Unit__c cu : lstCu){
            cuIds.add(cu.Id);
        }

        String documentTypeforlikeQuery = '%'+documentType+'%';
        
        List<ContentDocumentLink> cdls = [
            SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, ContentDocument.FileType, ContentDocument.FileExtension, ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.VersionData, ContentDocument.LatestPublishedVersion.Document_Type__c
            FROM ContentDocumentLink
            WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE : documentTypeforlikeQuery AND LinkedEntityId IN :cuIds
            ORDER BY SystemModstamp DESC LIMIT 1
        ];

        System.debug('cdls=='+cdls);
        String result = 'No Documents to send' ;
        if(cdls!= null && cdls.size()>0){
            try {
                if(documentType == 'URRF' && lstCu[0].Sales_Booking__r.RC_Send__c == true){   
                    result= 'URRF already sent to Buyer!!'; 
                } else if(documentType != 'Generated Booking Form' && lstCu[0].Sales_Booking__r.SPA_Send_To_buyer__c) {
                    result= 'SPA already sent to Buyer!!'; 
                } else {
                    if(!Test.isRunningTest()){ //'d9626e9b-3d85-4a90-ae3a-93964015a6c6'
                       Database.executeBatch(new Batch_SendSPA_Documents_Docusign(bookingId, documentType,System.Label.SPA_DocuSign_Temp_Id), 1); 
                    }
                    result = 'success';
                }
            } catch (Exception e) {  result = e.getMessage();  }
        }
        return result;
    }
    // Add this method to your existing Send_Document_Via_Docusign_Controller class
    @AuraEnabled
    public static string sendURRFViaDocusign(Id salesBookingId, String documentType){
        Id bookingId;
        System.debug('bookingId==>'+salesBookingId);
        Schema.SObjectType sobjectType = Id.valueOf(salesBookingId).getSObjectType();
        String sobjectName = sobjectType.getDescribe().getName();
        if(sobjectName == 'Case'){
            Case cs = [SELECT Id, New_Customer_Unit__r.Sales_Booking__c, New_Sales_Booking__c FROM Case WHERE Id =: salesBookingId];
            bookingId = cs?.New_Sales_Booking__c != null ? cs.New_Sales_Booking__c : cs.New_Customer_Unit__r.Sales_Booking__c;
        } else {
            bookingId = salesBookingId;
        }

        List<Customer_Unit__c> lstCu = [Select Id, Sales_Booking__r.RC_Send__c, SPA_Status__c from Customer_Unit__c where Sales_Booking__c =:bookingId];
        Set<Id> cuIds = new Set<Id>();
        for(Customer_Unit__c cu : lstCu){
            cuIds.add(cu.Id);
        }

        string documentTypeforlikeQuery = '%'+documentType+'%';
        
        List<ContentDocumentLink> cdls = [
            SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, ContentDocument.FileType, ContentDocument.FileExtension, ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.VersionData, ContentDocument.LatestPublishedVersion.Document_Type__c
            FROM ContentDocumentLink
            WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE : documentTypeforlikeQuery AND LinkedEntityId IN :cuIds
            ORDER BY SystemModstamp DESC
        ];

        System.debug('cdls=='+cdls);

        String result = 'No Documents to send';
        if(cdls != null && cdls.size() > 0){
            try {
                if(documentType == 'URRF' && lstCu[0].Sales_Booking__r.RC_Send__c == true){   
                    result = 'URRF already sent to Buyer!!'; 
                } else {
                    // Send URRF document using DocuSign
                    if(!Test.isRunningTest()){
                        // Use SendSPADocumentsFuture class to send the document
                        SendSPADocumentsFuture.sendDocumentForSignature(cuIds, 'URRF', Label.Docusign_URRF);
                    }
                    result = 'success';
                }
            } catch (Exception e) {
                result = e.getMessage();
            }
        }

        return result;
    }

    // Add this method to your existing Send_Document_Via_Docusign_Controller class
    @AuraEnabled
    public static string sendAgencyAgreementViaDocusign(Id agencyId, String documentType){
        try {
            // Validate agency ID
            if(agencyId == null) {
                return 'Invalid Agency ID';
            }
            
            system.debug('agencyIds-->'+ agencyId);
            
            // Get the agency record , Agreement_Status__c
            Agency__c agency = [SELECT Id, Name, Agreement_Sent__c FROM Agency__c WHERE Id = :agencyId LIMIT 1];
            if (agency.Agreement_Sent__c == true) {
                return 'Agreement already sent to Agency!';
            }
            
            // Create a set of agency IDs
            Set<Id> agencyIds = new Set<Id>{agencyId};
            
            // Query for documents
            string documentTypeforlikeQuery = '%'+documentType+'%';
            
            system.debug('agencyIds-->'+ agencyId);
            
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, 
                    ContentDocument.FileType, ContentDocument.FileExtension, 
                    ContentDocument.LatestPublishedVersionId, 
                    ContentDocument.LatestPublishedVersion.VersionData, 
                    ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery 
                AND LinkedEntityId IN :agencyIds
                ORDER BY SystemModstamp DESC
            ];
            
            System.debug('cdls=='+cdls);
            
            // Check if documents exist
            if(cdls == null || cdls.isEmpty()){
                return 'No Agency Agreement documents found to send';
            }
            
            // Send document using DocuSign
            if(!Test.isRunningTest()){
                // Use SendAgencyAgreementFuture class to send the document
                SendAgencyAgreementFuture.sendDocumentForSignature(agencyIds, documentType, Label.Agency_Agreement_DocuSign_Template);
            }
            
            return 'success';
        } catch (Exception e) {
            System.debug('Error sending agency agreement: ' + e.getMessage());
            return e.getMessage();
        }
    }
    
    @AuraEnabled
    public static string sendFGRAgreementViaDocusign(Id bookingId, String documentType){
        try {
            // Validate agency ID
            if(bookingId == null) {
                return 'Invalid Booking ID';
            }
            
            //Label -> FGR_Agreement_Sent = FGR Agreement already sent!  
            // Get the agency record , Agreement_Status__c
            Fixed_Guaranteed_Returns__c fgr = [SELECT Id, Name, Sales_Booking__r.FGR_Agreement_Sent__c FROM Fixed_Guaranteed_Returns__c WHERE Sales_Booking__c = :bookingId LIMIT 1];
            if (fgr.Sales_Booking__r.FGR_Agreement_Sent__c == true) {
                return Label.FGR_Agreement_Sent;
            }
            
            // Create a set of agency IDs
            Set<Id> fgrIds = new Set<Id>{fgr.Id};
            
            // Query for documents
            string documentTypeforlikeQuery = '%'+documentType+'%';
            
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, 
                    ContentDocument.FileType, ContentDocument.FileExtension, 
                    ContentDocument.LatestPublishedVersionId, 
                    ContentDocument.LatestPublishedVersion.VersionData, 
                    ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery 
                AND LinkedEntityId IN :fgrIds
                ORDER BY SystemModstamp DESC
            ];
            
            System.debug('cdls=='+cdls);
            
            //Label -> No_FGR_Agreement  = 'No FGR Agreement documents found to send'
            // Check if documents exist
            if(cdls == null || cdls.isEmpty()){
                return Label.No_FGR_Agreement;
            }
            
            // Send document using DocuSign
            if(!Test.isRunningTest()){
                // Use SendAgencyAgreementFuture class to send the document
                SendFGRAgreementFuture.sendDocumentForSignature(fgrIds, documentType, Label.FGR_Agreement_DocuSIgn_TempID);
            }
            
            return 'success';
        } catch (Exception e) {
            System.debug('Error sending FGR agreement: ' + e.getMessage());
            return e.getMessage();
        }
    }
// updated by suresh
@AuraEnabled
public static String sendFGRAgreementROIViaDocusign(Id bookingId, String documentType) {

    System.debug('sendFGRAgreementROIViaDocusign | bookingId = ' + bookingId);

    //Label -> Invalid_Booking_ID = 'Invalid Booking ID'
    if (bookingId == null) {
        return Label.Invalid_Booking_ID;
    }

    try {

        List<Fixed_Guaranteed_Returns__c> fgrList = [
            SELECT Id, Sales_Booking__c, Sales_Booking__r.FGR_Agreement_Sent__c
            FROM Fixed_Guaranteed_Returns__c
            WHERE Sales_Booking__c = :bookingId AND Status__c != 'Rejected'
           ORDER BY LastModifiedDate DESC
            LIMIT 1
        ];

        if (fgrList.isEmpty()) {
            return Label.No_FGR_Record;
        }

        Fixed_Guaranteed_Returns__c fgr = fgrList[0];

        if (fgr.Sales_Booking__r.FGR_Agreement_Sent__c) {
            return Label.FGR_Agreement_Sent;
        }

        //Label -> Generated_FGR ='Generated FGR Agreement'
        String docType = Label.Generated_FGR;
        
        List<ContentDocumentLink> cdlList = [
            SELECT ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :fgr.Id
            AND ContentDocument.LatestPublishedVersion.Document_Type__c = :docType
            ORDER BY SystemModstamp DESC LIMIT 1   
        ];

        //Label -> No_FGR_Agreement = 'No FGR Agreement PDF found to send!'
        if (cdlList.isEmpty()) {
            return Label.No_FGR_Agreement;
        }
		
        //Label -> FGR_Agreement_DocuSIgn_TempID = 'b767060b-5e1e-4226-83a6-83e9eabd0315'
        SendFGRAgreementFuture.sendDocumentForSignature(
            new Set<Id>{ fgr.Id },
            docType,
            Label.FGR_Agreement_DocuSIgn_TempID
        );

        update new Sales_Booking__c(
            Id = bookingId,
            FGR_Agreement_Sent__c = true
        );

        return 'success';

    } catch (Exception e) {
        System.debug('ERROR sendFGRAgreementROIViaDocusign: ' + e.getMessage());
        return 'Error: ' + e.getMessage();
    }
}


    @AuraEnabled
    public static string sendAgencyNOCViaDocusign(Id agencyId, String documentType,List<String> documentIds){
        try {
            // Validate agency ID
            if(agencyId == null) {
                return 'Invalid Agency ID';
            }
            
            // Get the agency record , Agreement_Status__c
            Agency__c agency = [SELECT Id, Name, NOC_Sent__c FROM Agency__c WHERE Id = :agencyId LIMIT 1];
            if (agency.NOC_Sent__c == true) {
                return 'NOC already sent to Agency!';
            }
            
            // Create a set of agency IDs
            Set<Id> agencyIds = new Set<Id>{agencyId};
            
            // Query for documents
            string documentTypeforlikeQuery = '%'+documentType+'%';
            
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, 
                    ContentDocument.FileType, ContentDocument.FileExtension, 
                    ContentDocument.LatestPublishedVersionId, 
                    ContentDocument.LatestPublishedVersion.VersionData, 
                    ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery 
                AND LinkedEntityId IN :agencyIds
                AND ContentDocumentId in:documentIds
                ORDER BY SystemModstamp DESC
            ];
            
            System.debug('cdls=='+cdls);
            
            // Check if documents exist
            if(cdls == null || cdls.isEmpty()){
                return 'No NOC documents found to send';
            }
            
            // Send document using DocuSign
            if(!Test.isRunningTest()){
                // Use SendAgencyAgreementFuture class to send the document
                SendAgencyNOCFuture.sendDocumentForSignatureUsingDocIds(agencyIds, documentType, Label.Agency_NOC_DocuSign_Template,documentIds);
            }
            
            return 'success';
        } catch (Exception e) {
            System.debug('Error sending NOC: ' + e.getMessage());
            return e.getMessage();
        }
    }
    @AuraEnabled
    public static string sendFGRNOCViaDocusign(Id bookingId, String documentType){
        try {
            // Validate agency ID
            if(bookingId == null) {
                return 'Invalid Booking ID';
            }
            
            // Get the agency record , Agreement_Status__c
            Fixed_Guaranteed_Returns__c fgr = [SELECT Id, Name, Sales_Booking__r.FGR_Agreement_Sent__c FROM Fixed_Guaranteed_Returns__c WHERE Sales_Booking__c = :bookingId LIMIT 1];
            if (fgr.Sales_Booking__r.FGR_Agreement_Sent__c == true) {
                return 'FGR NOC already sent!';
            }
            
            // Create a set of agency IDs
            Set<Id> fgrIds = new Set<Id>{fgr.Id};
            
            // Query for documents
            string documentTypeforlikeQuery = '%'+documentType+'%';
            
            List<ContentDocumentLink> cdls = [
                SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, 
                    ContentDocument.FileType, ContentDocument.FileExtension, 
                    ContentDocument.LatestPublishedVersionId, 
                    ContentDocument.LatestPublishedVersion.VersionData, 
                    ContentDocument.LatestPublishedVersion.Document_Type__c
                FROM ContentDocumentLink
                WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE :documentTypeforlikeQuery 
                AND LinkedEntityId IN :fgrIds
                ORDER BY SystemModstamp DESC
            ];
            
            System.debug('cdls=='+cdls);
            
            // Check if documents exist
            if(cdls == null || cdls.isEmpty()){
                return 'No FGR NOC documents found to send';
            }
            
            // Send document using DocuSign
            if(!Test.isRunningTest()){
                // Use SendAgencyAgreementFuture class to send the document
                SendFGRNOCFuture.sendDocumentForSignature(fgrIds, documentType, Label.FGR_NOC_DocuSIgn_TempID);
            }
            
            return 'success';
        } catch (Exception e) {
            System.debug('Error sending FGR NOC: ' + e.getMessage());
            return e.getMessage();
        }
    }

    // This method is created to send the Handover Letter on button click via docusign-Amar Mishra
    @AuraEnabled
    public static string sendHandoverLetterViaDocusing(Id salesBookingId, String documentType){

        Id bookingId;
        System.debug('bookingId==>'+salesBookingId);
        System.debug('sendHandoverLetterViaDocusing called with salesBookingId: ' + salesBookingId + ', documentType: ' + documentType);
        Schema.SObjectType sobjectType = Id.valueOf(salesBookingId).getSObjectType();
        String sobjectName = sobjectType.getDescribe().getName();
        if(sobjectName == 'Case'){
            System.debug('Inside if as record id is of case');
            Case cs = [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__c, New_Sales_Booking__c FROM Case WHERE Id =: salesBookingId];
            bookingId = cs?.New_Sales_Booking__c != null ? cs.New_Sales_Booking__c : cs.Existing_Customer_Unit__r.Sales_Booking__c;
        } else {
            bookingId = salesBookingId;
        }
        if(bookingId == null){
            return 'No Sales Booking associated with this Case';
        }
        List<Customer_Unit__c> lstCu = [SELECT Id, Sales_Booking__r.Is_Handover_Letter_Sent__c FROM Customer_Unit__c WHERE Sales_Booking__c =:bookingId];
        Set<Id> cuIds = new Set<Id>();
        for(Customer_Unit__c cu : lstCu){
            cuIds.add(cu.Id);
        }
        cuIds.add(salesBookingId);

        String documentTypeforlikeQuery = '%'+documentType+'%';
        
        List<ContentDocumentLink> cdls = [
            SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId, ContentDocument.FileType, ContentDocument.FileExtension, ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.VersionData, ContentDocument.LatestPublishedVersion.Document_Type__c
            FROM ContentDocumentLink
            WHERE ContentDocument.LatestPublishedVersion.Document_Type__c LIKE : documentTypeforlikeQuery AND LinkedEntityId IN :cuIds
            ORDER BY SystemModstamp DESC LIMIT 1
        ];

        System.debug('cdls=='+cdls);
        String result;
        if(cdls!= null && cdls.size()>0){ 
            try {
                
                if(documentType == 'Handover Letter' && lstCu[0].Sales_Booking__r.Is_Handover_Letter_Sent__c){   
                    result= 'Handover letter has been already sent!!'; 
                }else if(documentType == 'Handover Letter' && !lstCu[0].Sales_Booking__r.Is_Handover_Letter_Sent__c){
                        Sales_Booking__c sbToUpdate = new Sales_Booking__c(Id = bookingId, Is_Handover_Letter_Sent__c = true);
                        update sbToUpdate;
                       Database.executeBatch(new Batch_Send_Handover_Letter_via_Docusign(bookingId, salesBookingId, documentType,System.Label.Handover_Letter_DocuSign_Temp_Id), 1); 
                    result = 'success';
                }
            } catch (Exception e) {  result = e.getMessage();  }
        }else{
            result  = 'No Documents to send' ;
        }
        return result;
    }

}