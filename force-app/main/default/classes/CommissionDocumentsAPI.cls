@RestResource(urlMapping='/api/commission-documents/*')
global with sharing class CommissionDocumentsAPI {

    @HttpPost
    global static AgencyAPI.ResponseResults uploadDocuments() {
        AgencyAPI.ResponseResults returnResponse = new AgencyAPI.ResponseResults();
        RestRequest req = RestContext.request;
        String requestBodyStr = req.requestBody.toString();
        AttachmentWrapper attachment;

        try {
            attachment = (AttachmentWrapper) System.JSON.deserialize(requestBodyStr, AttachmentWrapper.class);
            if (attachment == null || String.isBlank(attachment.recordId)) {
                throw new IllegalArgumentException('Invalid request: Attachment or recordId is missing.');
            }

            if (attachment.recordId.length() >= 15) {
                Schema.SObjectType objType = ((Id) attachment.recordId).getSObjectType();

                if(objType != null){
                    String objectApiName = objType.getDescribe().getName();
                    if(objectApiName == 'Commission_Detail__c'){
                        List<CommissionPayable__c> cpList = [SELECT Id, Status__c FROM CommissionPayable__c WHERE CommissionDetail__c =: attachment.recordId];
                        if(!cpList.isEmpty()){
                            cpList[0].Status__c = 'Invoiced';
                            update cpList[0];
                        }
                        Commission_Detail__c cd = [SELECT Id,Approval_Status__c,ReUpload_Doc_Needed__c, Payment_Status__c FROM Commission_Detail__c WHERE Id =:attachment.recordId];
                        if(cd.Approval_Status__c != 'Submitted for Approval'){
                            cd.Approval_Status__c = 'Submitted for Approval';
                        }
                        if(!String.isEmpty(attachment.InvoiceDate)) {
                            cd.Supplier_Invoice_Date__c = Date.valueOf(attachment.invoiceDate);
                        }
                        if(!String.isEmpty(attachment.invoiceNumber)) {
                            cd.Supplier_Invoice_Number__c = attachment.InvoiceNumber;
                        }
                        cd.ReUpload_Doc_Needed__c = false;
                        update cd;

                        AgencyDetailsUpdateHelper.handleAttachments(attachment.base64, attachment.fileName, attachment.documentType, attachment.recordId);

                    }else{
                        throw new IllegalArgumentException('Unsupported object type: ' + objectApiName);
                    }
                }else{
                    throw new IllegalArgumentException('Invalid recordId: Cannot determine object type.');
                }
            }else{
                throw new IllegalArgumentException('Invalid recordId: recordId is null or too short.');
            }

            returnResponse.message = 'Attachments are Processed Successfully';
            returnResponse.statusCode = 200;
            returnResponse.isSuccess = true;

        }catch(Exception e){
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: ' + e.getMessage();
            returnResponse.statusCode = 400;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }
        return returnResponse;
    }

    @HttpGet
    global static void getDocuments() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<comissionDocumentWrapper> listData = new List<comissionDocumentWrapper>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');

        try {
            if (String.isEmpty(recordId)) {
                returnResponse.isSuccess = false;
                returnResponse.message = 'Missing record ID.';
                returnResponse.statusCode = 400;
                RestContext.response.responseBody = Blob.valueOf(returnResponse.toJson());
                RestContext.response.addHeader('Content-Type', 'application/json');
                return;
            }

            List<ContentDocumentLink> documentLinks = [
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :recordId
            ];

            if (documentLinks.isEmpty()) {
                returnResponse.isSuccess = true;
                returnResponse.message = 'No documents found.';
                returnResponse.statusCode = 200;
                returnResponse.TotalRecords = 0;
                returnResponse.comissionDocuments = listData;
                RestContext.response.responseBody = Blob.valueOf(returnResponse.toJson());
                RestContext.response.addHeader('Content-Type', 'application/json');
                return;
            }

            Set<Id> documentIds = new Set<Id>();
            for (ContentDocumentLink link : documentLinks) {
                documentIds.add(link.ContentDocumentId);
            }

            List<ContentVersion> versions = [
                SELECT Title, FileExtension, VersionData, ContentDocumentId
                FROM ContentVersion
                WHERE ContentDocumentId IN :documentIds
                ORDER BY VersionNumber DESC
            ];

            Map<Id, ContentVersion> latestVersions = new Map<Id, ContentVersion>();
            for (ContentVersion v : versions) {
                if (!latestVersions.containsKey(v.ContentDocumentId)) {
                    latestVersions.put(v.ContentDocumentId, v);
                }
            }

            for (ContentVersion v : latestVersions.values()) {
                comissionDocumentWrapper doc = new comissionDocumentWrapper();
                doc.fileName = v.Title;
                doc.fileExtension = v.FileExtension;
                doc.base64Content = EncodingUtil.base64Encode(v.VersionData);
                listData.add(doc);
            }

            returnResponse.setSuccessResponse(listData, 'Success');
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        RestResponse res = RestContext.response;
        res.responseBody = Blob.valueOf(returnResponse.toJson());
        res.addHeader('Content-Type', 'application/json');
    }

    global class ResponseWrapper {
        global Boolean isSuccess;
        global Integer statusCode;
        global String message;
        global Integer TotalRecords;
        global List<comissionDocumentWrapper> comissionDocuments;

        public ResponseWrapper() {
            this.isSuccess = false;
            this.message = '';
            this.statusCode = 400;
            this.TotalRecords = 0;
        }

        public void setSuccessResponse(List<comissionDocumentWrapper> data, String successMessage) {
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            this.comissionDocuments = data;
            this.TotalRecords = data.size();
        }

        public void setErrorResponse(Exception e) {
            this.isSuccess = false;
            this.message = 'Failure: ' + e.getMessage();
            this.statusCode = 400;
            this.TotalRecords = 0;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }

        public String toJson() {
            return JSON.serialize(this);
        }
    }

    global class comissionDocumentWrapper {
        public String fileName;
        public String fileExtension;
        public String base64Content;
    }

    public class AttachmentWrapper {
        public String base64;
        public String fileName;
        public String documentType;
        public String recordId;
        public String InvoiceNumber;
        public String InvoiceDate;
    }
}