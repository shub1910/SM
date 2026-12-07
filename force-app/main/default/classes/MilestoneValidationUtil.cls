public class MilestoneValidationUtil {

    
    public static Set<Id> getValidatedTnIdsWithProof(Set<Id> terminationNoticeIds) {
        if (terminationNoticeIds == null || terminationNoticeIds.isEmpty()) {
            return new Set<Id>();
        }

        // 1. Query the links and store them in a map: DocumentId -> LinkedEntityId (TN ID)
        Map<Id, Id> docIdToTnIdMap = new Map<Id, Id>();
        Set<Id> allContentDocumentIds = new Set<Id>();

        for (ContentDocumentLink cdl : [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :terminationNoticeIds
        ]) {
            docIdToTnIdMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
            allContentDocumentIds.add(cdl.ContentDocumentId);
        }

        if (allContentDocumentIds.isEmpty()) {
            return new Set<Id>();
        }

        // 2. Query ContentVersions that have the correct document type
        Set<Id> validatedTnIdsWithProof = new Set<Id>();
        for (ContentVersion cv : [
            SELECT ContentDocumentId, Document_Type__c
            FROM ContentVersion
            WHERE ContentDocumentId IN :allContentDocumentIds
            AND Document_Type__c IN ('DLD Delivery Proof', 'Public Announcement Proof') // <-- Match your exact values
        ]) {
            Id relatedTnId = docIdToTnIdMap.get(cv.ContentDocumentId);
            if (relatedTnId != null) {
              
                validatedTnIdsWithProof.add(relatedTnId);
            }
        }
        
        return validatedTnIdsWithProof;
    }
}