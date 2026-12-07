public without sharing class UploadFileController {

    @AuraEnabled
    public static string getLatestDocument(String base64, String filename,String recordId, String contentDocumentId){
        ContentVersion cv = updateContentVersion(base64, filename, contentDocumentId);   
        return 'Success';
    }
    
    @AuraEnabled
    public static List<DocWrapper> newVersion(String base64, String filename,String contentDocumentId,String recordId, String docType) {   
        try {
            ContentVersion cv = new ContentVersion();
            cv.VersionData = EncodingUtil.base64Decode(base64);
            cv.Title = filename;
            cv.ContentDocumentId = contentDocumentId;
            cv.Document_Type__c = docType;
            cv.PathOnClient = filename;
            INSERT cv;
            System.debug(cv);
            List<DocWrapper> dcList = getDocumentListfromcontent(recordId);
            return dcList;    
        } catch(exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static ContentVersion updateContentVersion(String base64, String filename,String contentDocumentId) {   
        ContentVersion cvList=[SELECT Title, Id, ContentDocumentId,IsLatest, VersionData, Document_Type__c, FileType FROM ContentVersion WHERE ContentDocumentId =: contentDocumentId AND IsLatest = true];
        System.debug('CV List of COntentDocId '+cvList); 
        cvList.VersionData = EncodingUtil.base64Decode(base64); 
        cvList.Title = filename;         
        try {     
            UPDATE cvList;  
            System.debug('cv '+cvList);
            return cvList;    
        } catch(Exception e) {   
            System.debug(e.getMessage());   
            return null;   
        }  
    }  
    
    @AuraEnabled
    public static string updateDocumentType(String contentDocId, String doctype) {
        System.debug('contentDocId ==>'+ contentDocId);
        List<ContentVersion> cvList = [SELECT Title, Id, ContentDocumentId,IsLatest, Document_Type__c, FileType FROM ContentVersion WHERE ContentDocumentId =:contentDocId AND IsLatest = true LIMIT 1];
        System.debug('cvList ==>'+ cvList);
        if(!cvList.isEmpty()) {
            for(ContentVersion cv : cvList) {
                cv.Document_Type__c=doctype;
            }
            UPDATE cvlist;
            System.debug('Updated CVLIST '+cvList);
        }   
        return 'Success';
    }

@AuraEnabled
public static FileUploadWrapper uploadDocument(String base64, String filename, String recordId, String docType) {
    if (String.isBlank(base64) || String.isBlank(filename)) {
        throw new AuraHandledException('Base64 data or filename is missing');
    }

    FileUploadWrapper result = new FileUploadWrapper();

    try {
        // Create ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.VersionData = EncodingUtil.base64Decode(base64);
        cv.Title = filename;
        cv.PathOnClient = filename;
        cv.Document_Type__c = docType;
        insert cv;

        result.contentVersionId = cv.Id;
        result.contentDocumentId =  [SELECT ContentDocumentId FROM ContentVersion WHERE Id =: cv.Id ].ContentDocumentId;

        if (!String.isBlank(recordId)) {
            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.ContentDocumentId = result.contentDocumentId;
            cdl.LinkedEntityId = recordId;
            cdl.ShareType = 'V'; 
            insert cdl;
        }

    } catch (Exception e) {
        throw new AuraHandledException('Error uploading file: ' + e.getMessage());
    }

    return result;
}

    public class FileUploadWrapper {
        @AuraEnabled public String contentVersionId;
        @AuraEnabled public String contentDocumentId;
    }

    @AuraEnabled
    public static void deleteFile(String contentDocId, String recordId) {
        try {
            List<ContentDocument> docs = new List<ContentDocument>();

            if (String.isBlank(contentDocId) && String.isNotBlank(recordId)) {

                Set<Id> docIds = new Set<Id>();
                for (ContentDocumentLink cdl : [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :recordId]) docIds.add(cdl.ContentDocumentId);
                if (!docIds.isEmpty()) docs = [SELECT Id FROM ContentDocument WHERE Id IN :docIds];

            } else if (String.isNotBlank(contentDocId)) {
                docs = [SELECT Id FROM ContentDocument WHERE Id = :contentDocId LIMIT 1];
            }

            if (!docs.isEmpty()) delete docs;
        } catch (Exception e) {
            throw new AuraHandledException('An Error Occured');
        }
    }




    @AuraEnabled
    public static List<DocWrapper> getDocumentListfromcontent(String recordId) {
        List<DocWrapper> wrapperList = new List<DocWrapper>();
        list<ContentDocumentLink> docList = [SELECT LinkedEntityId, ContentDocumentId, ContentDocument.CreatedDate, ContentDocument.Title, ContentDocument.ContentSize, ContentDocument.FileType 
                                             FROM ContentDocumentLink  
                                             WHERE LinkedEntityId  =:recordId];
        if(docList.size()>0){
            Set<Id> ids = new Set<Id>();
            for(ContentDocumentLink cdl : docList){
                ids.add(cdl.ContentDocumentId);
                System.debug('ContentDocumentId '+ids);
            }
            List<ContentVersion> cvList = [SELECT Title, Id, ContentDocumentId, IsLatest, ContentDocument.Title, 
                                           Document_Type__c, FileType, ContentDocument.CreatedDate, 
                                           CreatedBy.Name
                                           FROM ContentVersion 
                                           WHERE ContentDocumentId IN: ids AND IsLatest = true 
                                           ORDER BY ContentDocument.CreatedDate DESC];
            for(ContentVersion cv : cvList){
                
                DocWrapper dw = new DocWrapper();
                dw.name = cv.Title;
                dw.documentID = cv.ContentDocumentId;
                dw.documentType = cv.Document_Type__c;
                dw.createdDate = cv.ContentDocument.CreatedDate;
                dw.createdByName = cv.CreatedBy.Name;
                wrapperList.add(dw);
            }
            System.debug('CVList '+cvList);
        }
        return wrapperList;
    }
    
    @AuraEnabled
    public static list<ContentVersion> getPriviewURLForDoc(String documentId){
        list<Contentversion> contversionlist=[SELECT Id,ContentDocumentId,Title,Filetype from ContentVersion WHERE ContentDocumentId=:documentId AND IsLatest=true];
        return contversionlist;
    }

    public class DocWrapper {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String documentID { get; set; }
        @AuraEnabled public String documentType { get; set; }
        @AuraEnabled public DateTime createdDate { get; set; }
        @AuraEnabled public String createdByName { get; set; }
    }
    @AuraEnabled
    public static String uploadFile(String base64, String filename, String recordId, String docType) {  
        ContentVersion cv = createContentVersion(base64, filename, docType);      
        ContentDocumentLink cdl = createContentLink(cv.Id, recordId);    
        if (cv == null || cdl == null) { return null; }
        System.debug('cdl.ContentDocumentId '+cdl.ContentDocumentId);    
        return cdl.ContentDocumentId;  
    }

    private static ContentVersion createContentVersion(String base64, String filename, String docType) {   
        ContentVersion cv = new ContentVersion();  
        cv.VersionData = EncodingUtil.base64Decode(base64); 
        cv.Title = filename;    cv.Document_Type__c = docType; 
        cv.PathOnClient = filename;    
        try {     
            INSERT cv;  
            System.debug('cv '+cv);
            return cv;    
        } catch(Exception e) {   
            System.debug(e.getMessage());   
            return null;   
        }  
    }  
    
    private static ContentDocumentLink createContentLink(String contentVersionId, String recordId) { 
        if (contentVersionId == null || recordId == null) {
            return null;
        }  
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =: contentVersionId ].ContentDocumentId;
        cdl.LinkedEntityId = recordId;    
        cdl.ShareType = 'V';  
        try {    
            INSERT cdl;   
            return cdl;  
        } catch(Exception e) {  
            System.debug(e.getMessage());  
            return null;    
        } 
    }
    //method to make sure the status changes to EOI received only when the property consultant uploads all the required documents from the document related list - amar mishra
    public class wrapperEOI {
        @AuraEnabled public String response { get; set; }
        @AuraEnabled public List<String> missedDocuments { get; set; }

    public wrapperEOI() {
            missedDocuments = new List<String>();
        }
    }

    @AuraEnabled
    public static wrapperEOI updateEOIStatus(String recordId) {
        wrapperEOI resultWrapper = new wrapperEOI();
        Set<String> missedDocs = new Set<String>();

        if (String.isNotBlank(recordId) && recordId instanceof Id) {
            Id recId = (Id) recordId;
            Schema.SObjectType sobjectType = recId.getSObjectType();
            String sobjectName = sobjectType.getDescribe().getName();

            if (sobjectName == 'EOI__c') {
                EOI__c eoi = [SELECT Id, Status__c, Resident_Type__c FROM EOI__c WHERE Id = :recordId LIMIT 1];

                // Only proceed if status is 'Pending Documents Upload'
                if (eoi.Status__c != 'Pending Documents Upload') {
                    return null;
                }

                List<ContentDocumentLink> docLinks = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :recordId];
                if (docLinks.isEmpty()) return null;

                Set<Id> contentDocIds = new Set<Id>();
                for (ContentDocumentLink cdl : docLinks) {
                    contentDocIds.add(cdl.ContentDocumentId);
                }

                List<ContentVersion> contentVersions = [
                    SELECT Document_Type__c 
                    FROM ContentVersion 
                    WHERE ContentDocumentId IN :contentDocIds AND IsLatest = true
                ];

                Set<String> uploadedDocTypes = new Set<String>();
                for (ContentVersion cv : contentVersions) {
                    uploadedDocTypes.add(cv.Document_Type__c);
                }

                Set<String> requiredDocs = new Set<String>();

                if (eoi.Resident_Type__c == 'UAE') {
                    requiredDocs.add('National ID');
                    requiredDocs.add('Cash Payment Proof');
                } else {
                    requiredDocs.add('Passport');
                    requiredDocs.add('Cash Payment Proof');
                }

                for (String req : requiredDocs) {
                    if (!uploadedDocTypes.contains(req)) {
                        missedDocs.add(req);
                    }
                }

                if (missedDocs.isEmpty()) {
                    eoi.Status__c = 'EOI Received';
                    update eoi;
                    resultWrapper.response = 'Success';
                } else {
                    resultWrapper.response = 'Pending';
                    resultWrapper.missedDocuments.addAll(missedDocs);
                }

                return resultWrapper;
            }
        }

        return null;
    }
}