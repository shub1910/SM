public without sharing class DocumentListUploadFileController {
    
    @AuraEnabled(cacheable=true)
    public static String getLeadId(string leadId) {
        system.debug('leada '+leadId);
        list<Lead> ld = [SELECT Id, Name FROM Lead WHERE Id = :leadId];
        if(ld.size() > 0)
            return ld[0].Name;
        else
            return null;
    }
    
    @AuraEnabled
    public static String getObjectName(Id parentId) {
        String objectName = parentId.getSObjectType().getDescribe().getName();
        if(objectName == 'Lead') {
            objectName = 'Lead__c';
        }
        return objectName;
    }
    
    @AuraEnabled     
    public static List<DocumentWrapper> getData(Id parentId)
    { 
        List<DocumentWrapper> documentList = new List<DocumentWrapper>();
        List<Document__c> existingDocumentRecords = new List<Document__c>();
        String objectName;
        Boolean isBookingDocuments = false;
        system.debug('parentId '+parentId);
        if(parentId != null)
            objectName = parentId.getSObjectType().getDescribe().getName();
        
        if(objectName == 'Sales_Booking__c') {
            existingDocumentRecords = [SELECT Id, Name, Document_Type__c ,File_URL__c,View_Document__c,Lead__c,FileExtension__c,Customer_Unit__c,Customer_Unit__r.Name
                                       FROM Document__c 
                                       WHERE Sales_Booking__c =: parentId];
            isBookingDocuments = true;
        }
        if(objectName == 'Lead') {
            existingDocumentRecords = [SELECT Id, Name, Document_Type__c,File_URL__c,View_Document__c,Lead__c,FileExtension__c
                                       FROM Document__c 
                                       WHERE Lead__c =: parentId];
            objectName = 'Lead__c';
        }
        if(objectName == 'EOI__c') {
            existingDocumentRecords = [SELECT Id, Name, Document_Type__c,File_URL__c,View_Document__c,Lead__c,FileExtension__c,
                                        EOI__r.Name
                                        FROM Document__c 
                                        WHERE EOI__c =: parentId];
        }
        if(objectName == 'Buyer__c') {
            system.debug('buyer id found');
            existingDocumentRecords = [SELECT Id, Name, Document_Type__c,File_URL__c,View_Document__c,Lead__c,FileExtension__c,
                                        EOI__r.Name
                                        FROM Document__c 
                                        WHERE Buyer__c =: parentId];
        }
        if(objectName == 'Agency__c') {
            existingDocumentRecords = [SELECT Id, Name, Document_Type__c,File_URL__c,View_Document__c,Lead__c,FileExtension__c,
                                        EOI__r.Name
                                        FROM Document__c 
                                        WHERE Agency__c =: parentId];
        }
        if(objectName == 'Agency_Employee__c') {
            existingDocumentRecords = [SELECT Id, Name, Document_Type__c,File_URL__c,View_Document__c,Lead__c,FileExtension__c,
                                        EOI__r.Name
                                        FROM Document__c 
                                        WHERE Agency_Employee__c =: parentId];
        }
        Map<Id, List<Id>> documentFilesMap = new Map<Id, List<Id>>();
        Set<Id> documentIdSet = new Set<Id>();
        for(Document__c documentRec :  existingDocumentRecords) {
            documentIdSet.add(documentRec.Id);
        }
        if(!documentIdSet.isEmpty()) {
            for(ContentDocumentLink contentDocLinkRec : [SELECT Id, LinkedEntityId
                                                         FROM ContentDocumentLink
                                                         WHERE LinkedEntityId IN: documentIdSet]) 
            {
                if(!documentFilesMap.containsKey(contentDocLinkRec.LinkedEntityId)) {
                    documentFilesMap.put(contentDocLinkRec.LinkedEntityId, new List<Id>());
                }
                documentFilesMap.get(contentDocLinkRec.LinkedEntityId).add(contentDocLinkRec.Id);
            }
        }
        
        for(Document__c documentRec :  existingDocumentRecords) {
            DocumentWrapper obj = new DocumentWrapper();
            obj.documentNumber = documentRec.Name;
            obj.documentType = documentRec.Document_Type__c;
            obj.sObjectName = objectName;
            obj.documentID = documentRec.Id;
            obj.documentIDURL = '/'+documentRec.Id;
            obj.sObjId = parentId;
            obj.documentName = '';
            obj.blobFile = null;
            obj.isUploaded = documentFilesMap.containsKey(documentRec.Id) && !documentFilesMap.get(documentRec.Id).isEmpty() ? TRUE : FALSE;
            obj.hasUrl = documentRec.File_URL__c  != null ? true : false;
            //obj.leadId = documentRec.Lead__r.Lead_Id__c;
            obj.fileType = documentRec.FileExtension__c;
            obj.isSalesBookingDocuments = isBookingDocuments;
            obj.UnitName = (isBookingDocuments) ? documentRec.Customer_Unit__r.Name : null;
            obj.UnitId = (isBookingDocuments) ? documentRec.Customer_Unit__c : null;
            string url;
            if(documentRec.FileExtension__c == 'pdf'){
                url = ''+'/apex/PreviewPdf?id='+documentRec.Id+'&docName='+documentRec.Name; 
                
            }else{
                url = ''+'/lightning/cmp/c__GetSharepointFileHelper?c__recordId='+documentRec.Id+'&c__parentId='+documentRec.Lead__c; 
            }
            //obj.hasUrl = true;
            system.debug(' = '+url);
            obj.fileUrl = url;
            documentList.add(obj);
        }
        return documentList;
    }
    
    @auraEnabled
    public static Blob getContentVersionBlob(string conId){
        ContentVersion contentVersion = [
            SELECT VersionData, FileExtension, Title
            FROM ContentVersion
            WHERE Id = :conId
            LIMIT 1
        ];
        return contentVersion.VersionData;//EncodingUtil.base64Encode(contentVersion.VersionData);
    }
    
    @auraEnabled
    public static Map<Id, Blob> getContentVersionBlobs(List<Id> cvIds){
        Map<Id, Blob> result = new Map<Id, Blob>();
        List<ContentVersion> contentVersions = [
            SELECT VersionData, FileExtension, Title
            FROM ContentVersion
            WHERE Id IN :cvIds
        ];
        for(ContentVersion itr : contentVersions){
            result.put(itr.Id, itr.VersionData);
        }
        // return contentVersion.VersionData;//EncodingUtil.base64Encode(contentVersion.VersionData);
        return result;
    }

    @AuraEnabled
    public static Map<Id, String> getUploadedFilesSize(List<Id> contentVersionIds){
        Map<Id, String> result = new Map<Id, String>();
        try {
            for(ContentVersion itr : [select id,ContentSize  from ContentVersion  where id IN :contentVersionIds]){
                Long longValue =  itr.ContentSize ;
                String controllerValue = '';
                if (longValue < 1024)
                    controllerValue =  string.valueOf(longValue) + ' Bytes';
                else if (longValue >= 1024 && longValue < (1024*1024)){
                    //KB
                    Decimal kb = Decimal.valueOf(longValue);
                    kb = kb.divide(1024,2);
                    controllerValue = string.valueOf(kb) + ' KB';
                }else if (longValue >= (1024*1024) && longValue < (1024*1024*1024)){
                    //MB
                    Decimal mb = Decimal.valueOf(longValue);
                    mb = mb.divide((1024*1024),2);
                    controllerValue = string.valueOf(mb) + ' MB';
                }

                result.put(itr.Id, controllerValue);
            }
            return result;
          
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static String getUploadedFileSize(String contentVersionId){
        try {
          Long longValue =  [select id,ContentSize  from ContentVersion  where id =: contentVersionId].ContentSize ;
          String controllerValue = '';

            if (longValue < 1024)

                controllerValue =  string.valueOf(longValue) + ' Bytes';

            else if (longValue >= 1024 && longValue < (1024*1024)){

                //KB
                Decimal kb = Decimal.valueOf(longValue);
                kb = kb.divide(1024,2);
                controllerValue = string.valueOf(kb) + ' KB';

            }else if (longValue >= (1024*1024) && longValue < (1024*1024*1024)){

                //MB
                Decimal mb = Decimal.valueOf(longValue);
                mb = mb.divide((1024*1024),2);
                controllerValue = string.valueOf(mb) + ' MB';
            }
            return controllerValue;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled     
    public static String uploadData(String documentListJSON)
    {
        system.debug('uploadData called ');
        String result = '';
        try{
            List<DocumentWrapper> documentList = (List<DocumentWrapper>) JSON.deserialize(documentListJSON, List<DocumentWrapper>.class);
            Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
            Map<String, ContentVersion> documentFileInsertMap = new Map<String, ContentVersion>();
            Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();
            List<ContentVersion> updateCVsWIthDocType = new List<ContentVersion>();
            Set<Id> parentIds = new Set<Id>();
            Map<Id, List<String>> parentIdToDocType = new Map<Id, List<String>>();

            for(DocumentWrapper docRec : documentList) {
                system.debug('docRec '+docRec.sObjId);
                system.debug('docRec blobfile '+docRec.blobFile);
                if(String.isNotBlank(docRec.documentName)) {
                    Document__c documentRec = new Document__c();
                    documentRec.Document_Type__c = docRec.documentType;
                     documentRec.SObjectId__c  = docRec.sObjId;
                     documentRec.FileExtension__c = docRec.fileType;
                    if(String.isNotBlank(docRec.sObjectName) && String.isNotBlank(docRec.sObjId)) {
                        documentRec.put(docRec.sObjectName, docRec.sObjId);
                    }
                    if(String.isNotBlank(docRec.documentID)) {
                        documentRec.Id = docRec.documentID;
                    } 
                    documentRec.File_Name__c = docRec.documentName;
                    documentRec.Agency_file_uploaded_from_salesforce__c = true;
                    documentInsertMap.put(docRec.documentNumber, documentRec);
                    if(docRec.contentVersionId != null) {
                        ContentVersion cvu = new ContentVersion();
                        cvu.Document_Type__c = docRec.documentType;
                        cvu.Id = docRec.contentVersionId;
                        updateCVsWIthDocType.add(cvu);
                        if(String.isNotBlank(docRec.recordId)){
                            parentIds.add(docRec.recordId);
                            if(parentIdToDocType.containsKey(docRec.recordId)){
                                parentIdToDocType.get(docRec.recordId).add(docRec.documentType);
                            }else{
                                parentIdToDocType.put(docRec.recordId, new List<String>{docRec.documentType});
                            }
                        }
                        ContentVersion cv = new ContentVersion();
                        cv.Title = docRec.leadId;
                        cv.PathOnClient = docRec.documentName;
                        cv.VersionData = getContentVersionBlob(docRec.contentVersionId);//docRec.blobFile;//Blob.valueOf(docRec.blobFile);
                        cv.IsMajorVersion = true;
                        documentFileInsertMap.put(docRec.documentNumber, cv);
                        //DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,docRec.documentType,docRec.fileType,'',docRec.sObjId);
                        ////moved below because at this point we wont have doc id 
                    }
                }
            }
            if(updateCVsWIthDocType != null && !updateCVsWIthDocType.isEmpty()){
                update updateCVsWIthDocType;
                deleteOlderFiles(new List<Id>(parentIds)[0]);
            }
            if(!documentInsertMap.values().isEmpty()) {
                UPSERT documentInsertMap.values();
                for(Document__c doc : documentInsertMap.values()){
                    system.debug('doc.Document_Type__c '+doc.Agency_file_uploaded_from_salesforce__c);
                    DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,doc.document_Type__c,doc.FileExtension__c,doc.Id,doc.SObjectId__c);
                }
                if(!documentFileInsertMap.values().isEmpty()) {
                    result = 'Success - Documents with File created successfully';
                }
            } else {
                result = 'Warning - No files uploaded for process!';
            }
        } catch(Exception ex) {
            result = 'Error : '+ex.getMessage();
            system.debug('error line '+ex.getLineNumber());
        }
        return result;
    }
    
    private static void deleteOlderFiles(Id parentId){
        List<ContentDocumentLink> cdls = [SELECT LinkedEntityId, ContentDocumentId, ContentDocument.CreatedDate, ContentDocument.Title, ContentDocument.ContentSize, ContentDocument.FileType, ContentDocument.LatestPublishedVersionId, ContentDocument.LatestPublishedVersion.Document_Type__c, ContentDocument.LatestPublishedVersion.CreatedDate
                FROM ContentDocumentLink  WHERE LinkedEntityId  = :parentId Order BY ContentDocument.LatestPublishedVersion.CreatedDate DESC];
        List<ContentDocument> toDeleteCDs = new List<ContentDocument>();
        Map<String, Id> docTypeToLatestCV = new Map<String, Id>();
        for(ContentDocumentLink itr : cdls){
            if(itr.ContentDocumentId != null && itr.ContentDocument.LatestPublishedVersionId != null && String.isNotBlank(itr.ContentDocument.LatestPublishedVersion.Document_Type__c)){
                if(docTypeToLatestCV.containsKey(itr.ContentDocument.LatestPublishedVersion.Document_Type__c)){
                    toDeleteCDs.add(new ContentDocument(Id = itr.ContentDocumentId));
                }else{
                    docTypeToLatestCV.put(itr.ContentDocument.LatestPublishedVersion.Document_Type__c, itr.ContentDocument.LatestPublishedVersionId);
                }
            }
        }

        if(!toDeleteCDs.isEmpty())  delete toDeleteCDs;

    }

    @AuraEnabled     
    public static list<Document__c> uploadDataAndReturnDocuments(String documentListJSON,string currentDocumentNumberToBeSend)
    {
        list<Document__c> docListToReturn = new list<Document__c>();
        system.debug('uploadDataAndReturnDocuments called ');
        String result = '';
        try{
            List<DocumentWrapper> documentList = (List<DocumentWrapper>) JSON.deserialize(documentListJSON, List<DocumentWrapper>.class);
            Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
            Map<String, ContentVersion> documentFileInsertMap = new Map<String, ContentVersion>();
            Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();
            
            for(DocumentWrapper docRec : documentList) {
                system.debug('docRec '+docRec.sObjId);
                system.debug('recordId '+docRec.recordId);
                system.debug('fileType '+docRec.fileType);
                system.debug('blobFile '+docRec.blobFile);
                system.debug('docRec.documentName ====> '+ docRec.documentName);
                if(String.isNotBlank(docRec.documentName)) {
                    Document__c documentRec = new Document__c();
                    documentRec.Document_Type__c = docRec.documentType;
                    documentRec.SObjectId__c  = docRec.sObjId;
                    if(currentDocumentNumberToBeSend == documentRec.Document_Type__c){
                        documentRec.FileExtension__c = docRec.fileType;
                    }
                    
                    if(String.isNotBlank(docRec.sObjectName) && String.isNotBlank(docRec.sObjId)) {
                        documentRec.put(docRec.sObjectName, docRec.sObjId);
                    }
                    if(String.isNotBlank(docRec.documentID)) {
                        documentRec.Id = docRec.documentID;
                    }
                    documentRec.File_Name__c = docRec.documentName;
                    documentRec.Agency_file_uploaded_from_salesforce__c = true;
                    documentInsertMap.put(docRec.documentNumber, documentRec);
                    if(docRec.contentVersionId != null) {
                        ContentVersion cv = new ContentVersion();
                        cv.Title = docRec.leadId;
                        cv.PathOnClient = docRec.documentName;
                        system.debug('cv.PathOnClient ==> ' + cv.PathOnClient + 'docRec.documentName ==> ' + docRec.documentName);
                        cv.VersionData = getContentVersionBlob(docRec.contentVersionId);//docRec.blobFile;//Blob.valueOf(docRec.blobFile);
                        cv.IsMajorVersion = true;
                        documentFileInsertMap.put(docRec.documentNumber, cv);
                        //DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,docRec.documentType,docRec.fileType,'',docRec.sObjId);
                        //moved below because at this point we wont have doc id 
                    }
                }
            }
            if(!documentInsertMap.values().isEmpty()) {
                UPSERT documentInsertMap.values();
                for(Document__c doc : documentInsertMap.values()){
                    system.debug('doc.Document_Type__c '+doc.Agency_file_uploaded_from_salesforce__c);
                    system.debug('current document type ==> ' + currentDocumentNumberToBeSend);
                    if(currentDocumentNumberToBeSend == doc.Document_Type__c)//recently added, so that only the uploaded doc get sent to the sharepoint
                        DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,doc.document_Type__c,doc.FileExtension__c,doc.Id,doc.SObjectId__c);
                }
                system.debug('documentInsertMap '+documentInsertMap);
                if(!documentFileInsertMap.values().isEmpty()) {
                    docListToReturn.addAll(documentInsertMap.values());
                }
            } else {
                docListToReturn =  null;
            }
        } catch(Exception ex) {
            docListToReturn = null;
        }
        return docListToReturn;
    }
    
    @AuraEnabled     
    public static String uploadOtherData(String ContentVersionId, String fileName, String recordId,String leadId,string fileType)
    {
        system.debug('uploadOtherData called ');
        String result = '';
        try{
            Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
            Map<String, contentVersion> documentFileInsertMap = new Map<String, contentVersion>();
                
            Document__c documentRec = [SELECT Id, Name,Document_type__c FROM Document__c WHERE Id =: recordId];
            documentRec.Agency_file_uploaded_from_salesforce__c = true;
            documentInsertMap.put(documentRec.Name, documentRec);
            update documentRec;
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            cv.VersionData = getContentVersionBlob(ContentVersionId);//EncodingUtil.base64Decode(fileBlob);
            cv.IsMajorVersion = true;
            documentFileInsertMap.put(documentRec.Name, cv);
            DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,documentRec.Document_Type__c,fileType,documentRec.Id, leadId);
            result = 'Success - Documents with File created successfully';
            
        } catch(Exception ex) {
            result = 'Error : '+ex.getMessage();
        }
        return result;
    }
    @AuraEnabled     
    public static String getPriviewURL(String documentId){
        return [select id,View_Document__c, Name, Document_Type__c from Document__c where id =: documentId].View_Document__c;
    }

    @AuraEnabled
    public static string updateContentVersion(Id cvId, String docType){
        ContentVersion cv = new ContentVersion(Id = cvId, Document_Type__c = docType);
        update cv;
        return cv.Id;
    }
    @AuraEnabled
    public static string updateAgency(String recordId , String otherBankValue){
        try {
            Agency__c agency = new Agency__c(id=recordId);
            agency.Other_Bank_Value__c = otherBankValue;
            agency.Other_Bank_Attribute__c = 'Others';
            update agency;
            return 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    
    public static void insertfileData(Map<String, contentVersion> documentFileInsertMap, Map<String, Document__c> documentInsertMap, Map<String, Map<String, String>> docnametoproofOfPaymentDocMap, string recordId){
        system.debug('recordId '+recordId);
        String objName = String.valueOf((Id.valueOf(recordId)).getSObjectType());
        String autoNumber = '';
        if(objName == 'Buyer__c'){
            autoNumber = [SELECT id,Buyer_Number__c from Buyer__c where id =: recordId].Buyer_Number__c;
        }
        // else if(objName == 'Lead'){
        //     autoNumber = [SELECT id,lead_Id__c from lead where id =: recordId].lead_Id__c;
        // }
        else if(objName == 'Sales_Booking__c'){
            autoNumber = [SELECT id,Name from Sales_Booking__c where id =: recordId].Name;
        }
        Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();
        for(string key : documentFileInsertMap.keyset()){ 
            ContentVersion cv = documentFileInsertMap.get(key);
            Map<String, String> proofOfPaymentDocMap = docnametoproofOfPaymentDocMap.get(key);
            Try{
                SharepointIntegrationHelper.fileWrapper wrapper = new SharepointIntegrationHelper.fileWrapper();
                wrapper.VersionData = cv.VersionData;
                wrapper.PathOnClient = autoNumber+'-'+proofOfPaymentDocMap.get('docType');
                wrapper.DocType = proofOfPaymentDocMap.get('docType');
                wrapper.documentId = cv.ContentDocumentId;
                wrapper.fileName = cv.title+proofOfPaymentDocMap.get('docType');
                wrapper.fileExtension = proofOfPaymentDocMap.get('fileType');
                wrapper.fileBody = cv.VersionData;
                wrapper.fileType = cv.FileType;
                Schema.SObjectType sobjectType = (Id.valueOf(recordId)).getSObjectType();
                system.debug('sobjectType '+sobjectType);
                if(string.valueOf(sobjectType) == 'Agency__c' || string.valueOf(sobjectType) == 'Agency_Employee__c' || string.valueOf(sobjectType) == 'Broker_Agreement__c'){
                    // SyncDocsToAmazonQueue docs = new SyncDocsToAmazonQueue(wrapper,docId);
                    // system.enqueueJob(docs);
                }
                else{
                    // Sharepoint not working.
                    /* SharePointQuable docs = new SharePointQuable(wrapper,recordId,docId,string.valueOf(sobjectType));
                    system.enqueueJob(docs); */
                    //SharepointIntegrationHelper.callSharepointFileCreationEndpoint(JSON.serialize(wrapper),recordId,docId,string.valueOf(sobjectType));
                }
                //delete files here once above done
            }catch(exception e){
                system.debug('ERROR >'+e.getmessage());
                 system.debug('LINE  >'+e.getLineNumber());
            }
        }
    }


    /*
    Class Name : insertfileData()
    Description: To save files and call sharepoint to upload the same files.
    Author: Harshal Patil
    Created Date: 08/01/2023
    */
    public static void insertfileData(Map<String, contentVersion> documentFileInsertMap, Map<String, Document__c> documentInsertMap, string docType, string fileType, string docId, string recordId){
        system.debug('recordId '+recordId);
        String objName = String.valueOf((Id.valueOf(recordId)).getSObjectType());
        String autoNumber = '';
        if(objName == 'Buyer__c'){
            autoNumber = [SELECT id,Buyer_Number__c from Buyer__c where id =: recordId].Buyer_Number__c;
        }
        // else if(objName == 'Lead'){
        //     autoNumber = [SELECT id,lead_Id__c from lead where id =: recordId].lead_Id__c;
        // }
        else if(objName == 'Sales_Booking__c'){
            autoNumber = [SELECT id,Name from Sales_Booking__c where id =: recordId].Name;
        }
        Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();
        for(string key : documentFileInsertMap.keyset()){ 
            ContentVersion cv = documentFileInsertMap.get(key);
            Try{
                SharepointIntegrationHelper.fileWrapper wrapper = new SharepointIntegrationHelper.fileWrapper();
                wrapper.VersionData = cv.VersionData;
                wrapper.PathOnClient = autoNumber+'-'+docType;
                wrapper.DocType = docType;
                wrapper.documentId = cv.ContentDocumentId;
                wrapper.fileName = cv.title+docType;
                wrapper.fileExtension = fileType;
                wrapper.fileBody = cv.VersionData;
                wrapper.fileType = cv.FileType;
                Schema.SObjectType sobjectType = (Id.valueOf(recordId)).getSObjectType();
                system.debug('sobjectType '+sobjectType);
                if(string.valueOf(sobjectType) == 'Agency__c' || string.valueOf(sobjectType) == 'Agency_Employee__c' || string.valueOf(sobjectType) == 'Broker_Agreement__c'){
                    // SyncDocsToAmazonQueue docs = new SyncDocsToAmazonQueue(wrapper,docId);
                    // system.enqueueJob(docs);
                }
                else{
                    // Sharepoint not working.
                    /* SharePointQuable docs = new SharePointQuable(wrapper,recordId,docId,string.valueOf(sobjectType));
                    system.enqueueJob(docs); */
                    //SharepointIntegrationHelper.callSharepointFileCreationEndpoint(JSON.serialize(wrapper),recordId,docId,string.valueOf(sobjectType));
                }
                //delete files here once above done
            }catch(exception e){
                system.debug('ERROR >'+e.getmessage());
                 system.debug('LINE  >'+e.getLineNumber());
            }
        }
    }
    
    public class newDocumentUploadWrapper {        
        @AuraEnabled
        public string recordId;
        
        @AuraEnabled
        public Blob fileBody;
        
        @AuraEnabled
        public string fileName;
    }
}