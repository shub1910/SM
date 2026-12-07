/**
 * S3Controller — AuraEnabled facade for all S3 document operations.
 * Handles file uploads, document metadata, previews, migrations, and
 * picklist lookups. All callout-heavy work is delegated to S3Service;
 * async uploads are offloaded to S3AttachmentUploadQueueable.
 */
public without sharing class S3Controller {


    @AuraEnabled
    public static Document_Repo__c createDocument(S3Service.UploadRequest req) {
            return S3Service.createDocRecord(req);
    }
    
    /** Uploads the file binary to S3 and updates the document status. Requires a valid documentId. */
    @AuraEnabled
    public static String uploadFile(S3Service.UploadRequest req) {
            return S3Service.uploadFile(req);
    }
    
   
    /**
     * Converts a list of AttachmentInput items into UploadRequests, creates Document_Repo__c
     * records synchronously, then enqueues S3AttachmentUploadQueueable for the actual S3 callouts.
     * Skips entries missing a parent record, fileName, or base64 data.
     */
    public static void uploadAttachmentsAsync(List<S3Service.AttachmentInput> attachments) {
        if (attachments == null || attachments.isEmpty()) return;

        List<S3Service.UploadRequest> requests = new List<S3Service.UploadRequest>();
        for (S3Service.AttachmentInput att : attachments) {
            if (att == null || (String.isBlank(att.recordId) && (att.recordIds == null || att.recordIds.isEmpty()))) continue;
            if (String.isBlank(att.fileName) || String.isBlank(att.base64)) {
                Logger.createLog('EXCEPTION', null, null, null, null, 'S3 Upload Skipped: missing fileName or base64 for documentType=' + att.documentType, null);
                continue;
            }

            String ext = att.fileName.contains('.') ? att.fileName.substringAfterLast('.').toLowerCase() : '';

            S3Service.UploadRequest req = new S3Service.UploadRequest();
            req.base64Data   = att.base64;
            req.fileName     = att.fileName;
            req.documentType = att.documentType;
            req.contentType  = S3Service.setMimeType(ext);
            req.parentRefs   = (att.recordIds != null && !att.recordIds.isEmpty()) ? att.recordIds : new List<String>{ att.recordId };
            req.parentType   = String.isNotBlank(att.parentType) ? att.parentType : (att.recordIds != null && !att.recordIds.isEmpty())
                    ? S3Service.derivedParentType(req.parentRefs)
                    : S3Service.parentLabel(att.recordId);
            requests.add(req);
        }

        if (requests.isEmpty()) return;

        for (S3Service.UploadRequest req : requests) {
            Document_Repo__c doc = S3Service.createDocRecord(req);
            req.documentId = doc.Id;
        }

        System.enqueueJob(new S3AttachmentUploadQueueable(requests));
    }

        /** Returns a Document_Repo__c record + pre-signed PUT URL for direct browser upload. */
        @AuraEnabled
        public static Map<String, Object> createDocumentWithPresignedUrl(S3Service.UploadRequest req) {
            Document_Repo__c doc = S3Service.createDocRecord(req);
            return S3Service.buildPresignedResponse(doc, req);
        }

        @AuraEnabled
        public static Map<String, Object> replaceDocumentWithPresignedUrl(S3Service.UploadRequest req ) {
            Document_Repo__c doc = S3Service.updateDocRecord(req);
            return S3Service.buildPresignedResponse(doc, req);
        }

        @AuraEnabled
        public static void confirmUpload(String documentId) {
            if (String.isBlank(documentId)) throw new AuraHandledException('Id is required.');
            Document_Repo__c doc = new Document_Repo__c(Id = (Id) documentId);
            doc.Upload_Status__c = 'Success';
            doc.Upload_Error__c  = null;
            update doc;
            // No callout needed — metadata already on the S3 object
        }


    /** Marks the latest ContentVersion of a native document as migrated so it no longer appears in the non-migrated list. */
    @AuraEnabled
    public static void markContentVersionMigrated(String contentDocumentId) {
        Id cdId = requireId(contentDocumentId);
        List<ContentVersion> cvs = [
            SELECT Id FROM ContentVersion
            WHERE ContentDocumentId = :cdId AND IsLatest = true LIMIT 1
        ];
        if (!cvs.isEmpty()) {
            cvs[0].Is_Migrated__c = true;
            update cvs[0];
        }
    }

    /** Deletes a document: ContentDocument files are removed; Document_Repo__c (S3) records are soft-deleted. Routes by the Id's object type. */
    @AuraEnabled
    public static void deleteDocument(String documentId) {
        Id docId = requireId(documentId);
        if (docId.getSObjectType() == ContentDocument.SObjectType) {
            S3Service.deleteContentDocument(docId);
        } else {
            S3Service.deleteDoc(docId);
        }
    }

    /** Returns all active documents linked to a single parent record. */
    @AuraEnabled
    public static List<S3Service.DocumentRow> getDocuments(String recordId) {
        return S3Service.getDocRows(requireId(recordId));
    }

    /** Returns a map of parent record Id → documents for multiple parent records at once. */
    @AuraEnabled
    public static Map<Id, List<S3Service.DocumentRow>> getListDocuments(List<String> recordIds) {
        Set<Id> ids = new Set<Id>();
        for (String idStr : recordIds) {
            if (!String.isBlank(idStr)) {
                ids.add((Id)idStr);
            }
        }
        return S3Service.getDocRows(ids);
    }

    /** Migrates a Salesforce ContentDocument to S3, creating a Document_Repo__c record in its place. */
    @AuraEnabled
    public static Document_Repo__c migrateContentDocument(Id contentDocumentId) {
       return S3Service.migrateContentDocument(contentDocumentId, null);
    }

    /** Re-uploads a previously failed migrated document to S3 using its original ContentDocument source. */
    @AuraEnabled
    public static void retryMigrateDocument(String documentId) {
        S3Service.retryMigrateDocument(requireId(documentId));
    }

    /** Same as the AuraEnabled overload but accepts an explicit parentType — used for programmatic/batch migrations. */
    public static Document_Repo__c migrateContentDocument(Id contentDocumentId, String parentType) {
       return S3Service.migrateContentDocument(contentDocumentId, parentType);
    }

    /** Generates a pre-signed S3 GET URL for previewing a document. Throws if the upload previously failed. */
    @AuraEnabled
    public static String getPreviewUrl(String documentId) {
        return S3Service.previewUrl(requireId(documentId));
    }

    @AuraEnabled
    public static S3Service.S3File getFile(String documentId) {
        return S3Service.getFile(requireId(documentId));
    }

    /** Returns the SObject label (e.g. "Account", "EOI") for a given record Id. */
    @AuraEnabled
    public static String getParentRecordType(String recordId) {
        return S3Service.parentLabel(requireId(recordId));
    }

    /** Returns the maximum allowed file size in MB as configured in S3Config. */
    @AuraEnabled
    public static Decimal fetchMaxAllowedFileSize() {
        return S3Config.maxSizeMB();
    }

    /** Returns active picklist entries for any SObject field — used by LWC dropdowns. */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getPicklistValues(String objectName, String fieldName) {
        if (String.isBlank(objectName) || String.isBlank(fieldName))
            throw new S3Service.S3Exception('Object and Field names required.');

        Schema.SObjectType sType = Schema.getGlobalDescribe().get(objectName);
        if (sType == null) throw new S3Service.S3Exception('Invalid object.');

        Schema.SObjectField sField = sType.getDescribe().fields.getMap().get(fieldName);
        if (sField == null) throw new S3Service.S3Exception('Invalid field.');

        Schema.DescribeFieldResult fd = sField.getDescribe();
        if (fd.getType() != Schema.DisplayType.Picklist)
            throw new S3Service.S3Exception('Not a picklist.');

        List<PicklistOption> opts = new List<PicklistOption>();
        for (Schema.PicklistEntry e : fd.getPicklistValues()) {
            if (e.isActive()) opts.add(new PicklistOption(e.getLabel(), e.getValue()));
        }
        return opts;
    }

    /**
     * Returns picklist options driven by a Constants__mdt JSON map keyed by the parent record's
     * object label (e.g. "EOI"). JSON__c shape: { "EOI": ["Trade License","Passport", ...] }.
     * Falls back to all active values on Document_Repo__c.Document_Type__c when the label isn't
     * mapped or JSON is empty.
     */
    @AuraEnabled(cacheable=true)
    public static List<PicklistOption> getConstantPicklist(String type, String recordId) {
        if (String.isBlank(type)) return new List<PicklistOption>();

        String label = S3Service.parentLabel(recordId);
        List<Constants__mdt> configs = [
            SELECT JSON__c FROM Constants__mdt WHERE Type__c = :type LIMIT 1
        ];

        List<PicklistOption> opts = configs.isEmpty() ? null : parseJsonPicklist(configs[0].JSON__c, label);
        if (opts != null && !opts.isEmpty()) return opts;

        return getPicklistValues('Document_Repo__c', 'Document_Type__c');
    }

    private static List<PicklistOption> parseJsonPicklist(String jsonValue, String key) {
        if (String.isBlank(jsonValue) || String.isBlank(key)) return null;
        Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(jsonValue);
        if (!jsonMap.containsKey(key) || !(jsonMap.get(key) instanceof List<Object>)) return null;
        List<PicklistOption> opts = new List<PicklistOption>();
        for (Object v : (List<Object>) jsonMap.get(key)) {
            String s = String.valueOf(v);
            if (String.isNotBlank(s)) opts.add(new PicklistOption(s, s));
        }
        return opts;
    }

    /** Flow-invocable action that uploads a base64-encoded file directly to S3. */
    @InvocableMethod(label='Upload File to S3' category='S3 Integration')
    public static List<S3Service.FlowResponse> uploadFromFlow(List<S3Service.FlowRequest> requests) {
        List<S3Service.FlowResponse> responses = new List<S3Service.FlowResponse>();
        for (S3Service.FlowRequest req : requests) {
            S3Service.FlowResponse resp = new S3Service.FlowResponse();
            S3Service.UploadRequest ur = new S3Service.UploadRequest();
            ur.fileName    = req.fileName;
            ur.base64Data  = req.base64Data;
            ur.contentType = req.contentType;
            S3Service.uploadFile(ur);
            resp.isSuccess = true;
            resp.message   = 'Uploaded.';
            responses.add(resp);
        }
        return responses;
    }

    // ─── Helpers ───

    private static Id requireId(String val) {
        if (String.isBlank(val)) throw new AuraHandledException('Id is required.');
        return (Id) val;
    }

    // ─── DocLink Utilities ───

    public static DocLink__c buildDocLink(Id documentId, Id recordId) {
        String objApiName = Id.valueOf(recordId).getSObjectType().getDescribe().getName();
        String objLabel   = Id.valueOf(recordId).getSObjectType().getDescribe().getLabel();
        String fieldName  = objApiName.endsWith('__c') ? objApiName : objApiName + '__c';
        DocLink__c lk = new DocLink__c(
            Document__c      = documentId,
            Parent_Record__c = recordId,
            Object__c        = objLabel,
            Deleted__c       = false
        );
        try { lk.put(fieldName, Id.valueOf(recordId)); } catch (Exception ex) {}
        return lk;
    }

    @AuraEnabled
    public static void createDocLink(String documentId, String recordId) {
        Id docId = requireId(documentId);
        Id recId = requireId(recordId);
        List<DocLink__c> existing = [
            SELECT Id FROM DocLink__c
            WHERE Document__c = :docId
              AND Parent_Record__c = :recId
              AND (Deleted__c = false OR Deleted__c = null)
            LIMIT 1
        ];
        if (!existing.isEmpty()) return;
        insert buildDocLink(docId, recId);
    }

    public static Document_Repo__c generateAndUploadPdf(
        PageReference pdfPage, String fileName, String docType,
        String parentId, String parentType
    ) {
        Blob pdfBlob;
        try {
            pdfBlob = Test.isRunningTest() ? Blob.valueOf('test') : pdfPage.getContentAsPDF();
        } catch (Exception e) {
            throw new AuraHandledException('PDF generation failed: ' + e.getMessage());
        }
        S3Service.UploadRequest req = new S3Service.UploadRequest();
        req.base64Data   = EncodingUtil.Base64Encode(pdfBlob);
        req.fileName     = fileName;
        req.documentType = docType;
        req.parentRef    = parentId;
        req.parentType   = parentType;
        req.contentType  = 'application/pdf';
        Document_Repo__c doc = S3Service.createDocRecord(req);
        req.documentId = doc.Id;
        System.enqueueJob(new S3AttachmentUploadQueueable(new List<S3Service.UploadRequest>{ req }));
        return doc;
    }

    public static Set<Id> getLinkedParentIds(Set<Id> parentIds, String docType) {
        Set<Id> result = new Set<Id>();
        for (DocLink__c lk : [
            SELECT Parent_Record__c FROM DocLink__c
            WHERE Parent_Record__c IN :parentIds
              AND Document__r.Document_Type__c = :docType
              AND (Deleted__c = false OR Deleted__c = null)
              AND (Document__r.isDeleted__c = false OR Document__r.isDeleted__c = null)
              AND Document__r.Upload_Status__c = 'Success'
        ]) {
            result.add(lk.Parent_Record__c);
        }
        return result;
    }

    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        public PicklistOption(String l, String v) { this.label = l; this.value = v; }
    }
}