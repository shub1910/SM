public class assignmentNOCHandler {
    public static void beforeUpdate(List<Task> newTaskList, List<Task> oldTaskList, Map<Id, Task> oldMap) {
        Id assignmentRecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
            .get('Assignment').getRecordTypeId();

        Set<Id> caseIdsToCheck = new Set<Id>();
        Set<Id> transferCertificateCaseIds = new Set<Id>();
        Set<Id> signedNOCCaseIds = new Set<Id>();
        for (Task newTask : newTaskList) {
            Task oldTask = oldMap.get(newTask.Id);
            if (oldTask != null
                && oldTask.Status != newTask.Status
                && newTask.Status == 'Completed'
                && newTask.RecordTypeId == assignmentRecordTypeId
                && newTask.WhatId != null
            ) {
                if(newTask.Subject.contains('Generation of Relevant Invoices')){
                caseIdsToCheck.add(newTask.WhatId);
                } else if (newTask.Subject.contains('Upload Transfer Certificate')){
                transferCertificateCaseIds.add(newTask.WhatId);
                } else if (newTask.Subject.contains('Generate and Send Resale NOC')){
                    signedNOCCaseIds.add(newTask.WhatId);
                }
            }
        }
        if(!transferCertificateCaseIds.isEmpty()){
            validateTransferCertificateCase(transferCertificateCaseIds, newTaskList, assignmentRecordTypeId);
        }
        if(!signedNOCCaseIds.isEmpty()){
            validateSignedNOC(signedNOCCaseIds, newTaskList, assignmentRecordTypeId);
        }
        if (!caseIdsToCheck.isEmpty()){

            Map<Id, Case> caseMap = new Map<Id, Case>([
                SELECT Id, Sales_Booking__c
                FROM Case
                WHERE Id IN :caseIdsToCheck AND Sales_Booking__c != null
            ]);

            Set<Id> salesBookingIds = new Set<Id>();
            for (Case c : caseMap.values()) {
                salesBookingIds.add(c.Sales_Booking__c);
            }

            if (salesBookingIds.isEmpty()) return;

            Set<Id> validSalesBookingIds = new Set<Id>();
            List<Invoice__c> invoicesWithNOC = [
                SELECT Id, Sales_Booking__c,
                    (SELECT Id, Item_Type__c FROM Invoice_Items__r WHERE Item_Type__c = 'NOC for resale' LIMIT 1)
                FROM Invoice__c
                WHERE Sales_Booking__c IN :salesBookingIds AND Invoice_Category__c = 'Actual' 
                AND Validated__c = true
            ];

            for (Invoice__c inv : invoicesWithNOC) {
                if (inv.Invoice_Items__r != null && !inv.Invoice_Items__r.isEmpty()) {
                    validSalesBookingIds.add(inv.Sales_Booking__c);
                }
            }

            for (Task t : newTaskList) {
                if (t.Status == 'Completed'
                    && t.RecordTypeId == assignmentRecordTypeId
                    && t.WhatId != null
                    && caseMap.containsKey((Id)t.WhatId)) {

                    Id sbId = caseMap.get((Id)t.WhatId).Sales_Booking__c;

                    if (!validSalesBookingIds.contains(sbId)) {
                        t.addError('Cannot complete this Assignment (Resale) task. The NOC invoice needs to be created & converted to Actual');
                    }
                }
            }
        }
    }

    public static void afterUpdate(List<Task> newTaskList, List<Task> oldTaskList, Map<Id, Task> oldMap) {

    }

    public static void validateSignedNOC(Set<Id> signedNOCCaseIds, List<Task> newTaskList, Id assignmentRecordTypeId) {
        Set<Id> casesWithSignedNOC = new Set<Id>();
        List<ContentDocumentLink> cdlList = [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :signedNOCCaseIds
        ];
        Map<Id, Id> contentDocToCaseMap = new Map<Id, Id>();
        for (ContentDocumentLink cdl : cdlList) {
            contentDocToCaseMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
        }
        List<ContentVersion> signedNOCVersions = [
            SELECT Id, Title, ContentDocumentId, Document_Type__c
            FROM ContentVersion
            WHERE Document_Type__c = 'Signed NOC'
            AND ContentDocumentId IN :contentDocToCaseMap.keySet()
        ];
        for (ContentVersion cv : signedNOCVersions) {
            Id caseId = contentDocToCaseMap.get(cv.ContentDocumentId);
            if (caseId != null) {
                casesWithSignedNOC.add(caseId);
            }
        }
        for (Task t : newTaskList) {
            if (signedNOCCaseIds.contains(t.WhatId) &&
                !casesWithSignedNOC.contains(t.WhatId)) {
                t.addError('Signed NOC must be uploaded to the Case before proceeding.');
            }
        }
    }

    public static void validateTransferCertificateCase(Set<Id> transferCertificateCaseIds, List<Task> newTaskList, Id assignmentRecordTypeId) {
        Set<Id> casesWithTransferCertificates = new Set<Id>();
        List<ContentDocumentLink> cdlList = [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :transferCertificateCaseIds
        ];

        Map<Id, Id> contentDocToCaseMap = new Map<Id, Id>();
        for (ContentDocumentLink cdl : cdlList) {
            contentDocToCaseMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
        }

        List<ContentVersion> transferCertVersions = [
            SELECT Id, Title, ContentDocumentId, Document_Type__c
            FROM ContentVersion
            WHERE Document_Type__c = 'Transfer Certificate'
            AND ContentDocumentId IN :contentDocToCaseMap.keySet()
        ];

        for (ContentVersion cv : transferCertVersions) {
            Id caseId = contentDocToCaseMap.get(cv.ContentDocumentId);
            if (caseId != null) {
                casesWithTransferCertificates.add(caseId);
            }
        }

        for (Task t : newTaskList) {
            if (transferCertificateCaseIds.contains(t.WhatId) &&
                !casesWithTransferCertificates.contains(t.WhatId)) {
                t.addError('Transfer Certificate must be uploaded to the Case before proceeding.');
            }
        }
    }

    @AuraEnabled
    public static string generateSOA(String caseId) {
        Id cdlId = null;
        if(String.isNotBlank(caseId)){
            Case cs = [SELECT Id, Sales_Booking__c, Existing_Customer_Unit__c FROM Case WHERE Id = :caseId LIMIT 1];
            if(cs?.Existing_Customer_Unit__c != null){

                PageReference pdfPage = Page.GenerateSOASamana;
                pdfPage.getParameters().put('id', cs.Existing_Customer_Unit__c);

                Blob pdfBlob;
                try {
                     if(!Test.isRunningTest()){
                        pdfBlob = pdfPage.getContentAsPDF();
                    }else{
                        pdfBlob = blob.valueOf('test');
                    }
                    
                } catch (Exception e) {
                    throw new AuraHandledException('PDF generation failed: ' + e.getMessage());
                }
                String base64 = EncodingUtil.Base64Encode(pdfBlob);

                ContentVersion cv = createContentVersion(base64, 'SOA.pdf', 'SOA');
                ContentDocumentLink cdl = new ContentDocumentLink();
                if(cv != null){
                    cdl = createContentLink(cv.Id, cs.Id);
                    cdlId = cdl.Id;

                    Case updateCase = new Case();
                    updateCase.Id = cs.Id;
                    updateCase.SOA_Generated__c = true;

                    UPDATE updateCase;
                }
            }
        }
        return cdlId != null ? 'Success' : 'Failed to generate NOC';
    }


    @AuraEnabled
    public static string generateNOC(String caseId) {
        Id cdlId = null;
        if(String.isNotBlank(caseId)){
            Case cs = [SELECT Id, Sales_Booking__c FROM Case WHERE Id = :caseId LIMIT 1];
            if(cs?.Sales_Booking__c != null){
                PageReference pdfPage = Page.NocDocument;
                pdfPage.getParameters().put('id', cs.Id);

                Blob pdfBlob;
                try {
                    if(!Test.isRunningTest()){
                        pdfBlob = pdfPage.getContentAsPDF();
                    }else{
                        pdfBlob = blob.valueOf('test');
                    }
                } catch (Exception e) {
                    throw new AuraHandledException('PDF generation failed: ' + e.getMessage());
                }
                String base64 = EncodingUtil.Base64Encode(pdfBlob);

                ContentVersion cv = createContentVersion(base64, 'NOC.pdf', 'NOC');
                ContentDocumentLink cdl = new ContentDocumentLink();
                if(cv != null){
                    cdl = createContentLink(cv.Id, cs.Id);
                    cdlId = cdl.Id;

                    Case updateCase = new Case();
                    updateCase.Id = cs.Id;
                    if(updateCase.NOC_Generated_Date__c == null){
                        updateCase.NOC_Generated_Date__c = System.Now();
                    }
                    updateCase.Is_NOC_Generated__c = true;

                    UPDATE updateCase;
                }
            }
        }
        return cdlId != null ? 'Success' : 'Failed to generate NOC';
    }

    @AuraEnabled
    public static string generatePaymentClearance(String caseId) {
        Id cdlId = null;
        if(String.isNotBlank(caseId)){
            Case cs = [SELECT Id, Sales_Booking__c FROM Case WHERE Id = :caseId LIMIT 1];
            if(cs?.Sales_Booking__c != null){
                PageReference pdfPage = Page.ClearanceDoc;
                pdfPage.getParameters().put('id', cs.Sales_Booking__c);

                Blob pdfBlob;
                try {
                    if(!Test.isRunningTest()){
                        pdfBlob = pdfPage.getContentAsPDF();
                    }else{
                        pdfBlob = blob.valueOf('test');
                    }
                } catch (Exception e) {
                    throw new AuraHandledException('PDF generation failed: ' + e.getMessage());
                }
                String base64 = EncodingUtil.Base64Encode(pdfBlob);

                ContentVersion cv = createContentVersion(base64, 'Payment Clearance Certificate.pdf', 'Payment Clearance Certificate');
                ContentDocumentLink cdl = new ContentDocumentLink();
                if(cv != null){
                    cdl = createContentLink(cv.Id, cs.Id);
                    cdlId = cdl.Id;
                }
            }
        }
        return cdlId != null ? 'Success' : 'Failed to generate Payment Clearance Certificate';
    }
    @InvocableMethod(label='Generate and Attach Assignment NOC PDF')
    public static void generatePDF(List<Id> recordIds) {
        if(!recordIds.isEmpty()){
            Case cs = [SELECT Id, Sales_Booking__c FROM Case WHERE Id = :recordIds[0] LIMIT 1];
            if(cs?.Sales_Booking__c != null){
                PageReference pdfPage = Page.ClearanceDoc;
                pdfPage.getParameters().put('id', cs.Sales_Booking__c);

                Blob pdfBlob;
                try {
                    if(!Test.isRunningTest()){
                        pdfBlob = pdfPage.getContentAsPDF();
                    }else{
                        pdfBlob = blob.valueOf('test');
                    }
                } catch (Exception e) {
                    System.debug('PDF generation failed: ' + e.getMessage());
                    return;
                }
                String base64 = EncodingUtil.Base64Encode(pdfBlob);

                ContentVersion cv = createContentVersion(base64, 'Payment Clearance Certificate.pdf', 'Payment Clearance Certificate');
                ContentDocumentLink cdl = new ContentDocumentLink();
                if(cv != null){
                    cdl = createContentLink(cv.Id, cs.Id);
                    
                    Case updateCase = new Case();
                    updateCase.Id = cs.Id;
                    updateCase.Payment_Clearance_Generated__c = true;
                    UPDATE updateCase;
                }
            }
        }
    }
     public static ContentVersion createContentVersion(String base64, String filename, String docType) {
        ContentVersion cv = new ContentVersion();
        cv.VersionData = EncodingUtil.base64Decode(base64);
        cv.Title = filename;
        cv.Document_Type__c = docType;
        cv.PathOnClient = filename;
        try {
            insert cv;
            return cv;
        } catch(DMLException e) {
            System.debug(e);
            return null;
        }
    }
    
    public static ContentDocumentLink createContentLink(String contentVersionId, String recordId) {
        if (contentVersionId == null || recordId == null) { return null; }
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id =: contentVersionId
        ].ContentDocumentId;
        cdl.LinkedEntityId = recordId;
        // ShareType is either 'V', 'C', or 'I'
        // V = Viewer, C = Collaborator, I = Inferred
        cdl.ShareType = 'V';
        try {
            insert cdl;
            return cdl;
        } catch(DMLException e) {
            System.debug(e);
            return null;
        }
    }
}