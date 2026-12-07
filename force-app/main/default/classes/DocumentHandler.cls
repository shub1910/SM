public with sharing class DocumentHandler {
    
    @InvocableMethod(label='Delete Related Documents' description='Deletes related ContentDocuments based on Document Type')
    public static void deleteDocuments(List<RequestObject> requests) {
        try {
            for (RequestObject req : requests) {
                if (req.recordId == null) {
                    throw new AuraHandledException('Record ID cannot be null');
                }
                
                // Step 1: Get all ContentDocument IDs related to the record
                Set<Id> contentDocumentIds = new Set<Id>();
                for (ContentDocumentLink cdl : [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :req.recordId]) {
                    contentDocumentIds.add(cdl.ContentDocumentId);
                }

                if (contentDocumentIds.isEmpty()) {
                    continue; // No documents found, skip to next request
                }
                if(req.existingDocumetns == null ){
                    req.existingDocumetns = new List<Id>();
                }
                // Step 2: Get all ContentVersion records that match the document type
                Set<Id> contentDocumentsToDelete = new Set<Id>();
                for (ContentVersion cv : [SELECT ContentDocumentId FROM ContentVersion 
                                          WHERE ContentDocumentId IN :contentDocumentIds AND ContentDocumentId Not in : req.existingDocumetns
                                          AND Document_Type__c = :req.documentType]) {
                    contentDocumentsToDelete.add(cv.ContentDocumentId);
                }

                if (!contentDocumentsToDelete.isEmpty()) {
                    // Step 3: Delete the matching ContentDocuments
                    delete [SELECT Id FROM ContentDocument WHERE Id IN :contentDocumentsToDelete];
                }
            }
        } catch (Exception e) {
            System.debug('Error deleting documents: ' + e.getMessage());
            throw new AuraHandledException('Failed to delete documents: ' +e.getLineNumber()+'   :   '+ e.getMessage());
        }
    }

    // Wrapper Class for Flow Input Parameters
    public class RequestObject {
        @InvocableVariable(label='Record ID' required=true)
        public Id recordId;
        
        @InvocableVariable(label='Document Type' required=false)
        public String documentType;

        @InvocableVariable(label='Existing Document List' required=false)
        public List<Id> existingDocumetns;
    }
}