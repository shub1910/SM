public class DocumentUtils {

    public static ContentVersion checkIfDocumentExists(String unitName) {
        try {
            
            List<ContentDocumentLink> docLinks = [
                SELECT ContentDocumentId 
                FROM ContentDocumentLink
                WHERE ContentDocument.Title LIKE '%SPA%' 
                AND LinkedEntityId IN (
                    SELECT Id FROM Customer_Unit__c WHERE Inventory__r.Unit_Name__c = :unitName
                )
            ];

            if (!docLinks.isEmpty()) {
                Set<Id> contentDocIds = new Set<Id>();

                for (ContentDocumentLink docLink : docLinks) {
                    contentDocIds.add(docLink.ContentDocumentId);
                }

                
                List<ContentVersion> versions = [
                    SELECT Id, ContentDocumentId, Title, LastModifiedDate
                    FROM ContentVersion
                    WHERE ContentDocumentId IN :contentDocIds
                    ORDER BY LastModifiedDate DESC
                    LIMIT 1
                ];

                if (!versions.isEmpty()) {
                    return versions[0]; 
                }
            }

            return null; 
        } catch (Exception e) {
            System.debug('Error checking for existing document: ' + e.getMessage());
            return null;
        }
    }

   
    public static void deleteExistingDocuments(List<ContentVersion> existingDocs) {
        try {
            Set<Id> contentDocIdsToDelete = new Set<Id>();

            
            for (ContentVersion existingDoc : existingDocs) {
                contentDocIdsToDelete.add(existingDoc.ContentDocumentId);
            }

            List<ContentDocument> contentDocsToDelete = [
                SELECT Id 
                FROM ContentDocument 
                WHERE Id IN :contentDocIdsToDelete
            ];

            if (!contentDocsToDelete.isEmpty()) {
                delete contentDocsToDelete;  
                System.debug('Deleted ' + contentDocsToDelete.size() + ' document(s).');
            }
        } catch (Exception e) {
            System.debug('Error deleting documents: ' + e.getMessage());
            throw new AuraHandledException('Error deleting documents: ' + e.getMessage());
        }
    }
}