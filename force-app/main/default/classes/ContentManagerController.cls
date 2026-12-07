public without sharing class ContentManagerController {
    @AuraEnabled
    public static void deleteContentRecords(String contentDocumentId) {
        if (String.isEmpty(contentDocumentId)) {
            throw new AuraHandledException('ContentDocumentId cannot be null or empty.');
        }

        try {
            
            ContentDocument docToDelete = [SELECT Id FROM ContentDocument WHERE Id = :contentDocumentId LIMIT 1];
            DELETE docToDelete;
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting content records: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void updateDocumentType(String contentDocId, String documentType, String eoiRecordId, String documentName) {
        try {

            contentVersion cvRec = [SELECT Id, Document_Type__c, Title FROM ContentVersion WHERE ContentDocumentId =:contentDocId ORDER BY VersionNumber DESC LIMIT 1];
            cvRec.Document_Type__c = documentType;
            cvRec.Title = documentName;
            UPDATE cvRec;

            if(String.isNotBlank(eoiRecordId)) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = contentDocId;
                cdl.LinkedEntityId = eoiRecordId; 
                cdl.ShareType = 'V';  
                cdl.Visibility = 'AllUsers';
                INSERT cdl;
            }
            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void updateDocTypeOnCV(String contentVersionId, String documentType){
        try {
            List<ContentVersion> contentVersion = [SELECT Id, Document_Type__c FROM ContentVersion WHERE Id =:contentVersionId LIMIT 1];
            contentVersion[0].Document_Type__c = documentType;
            UPDATE contentVersion;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }


    @AuraEnabled
    public static String deleteContentDocList(List<String> contentDocumentIdList) {
        if (contentDocumentIdList.isEmpty()) {
            throw new AuraHandledException('No Records Found For Deletion');
        }

        try {
            Set<String> contentSetIds = new Set<String> (contentDocumentIdList);
            List<ContentDocument> docsToDelete = [SELECT Id FROM ContentDocument WHERE Id IN:contentSetIds];
            DELETE docsToDelete;
            return 'SUCCESS';
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting content records: ' + e.getMessage());
        }
    }
}