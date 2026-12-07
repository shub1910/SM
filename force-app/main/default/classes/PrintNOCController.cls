public class PrintNOCController {
    public string recordId {get; set;}
    public PrintNOCController(ApexPages.StandardController controller) {
        this.recordId = controller.getRecord().Id;
        System.debug('this.recordId : '+this.recordId);
        System.debug('this.controller.getRecord().Id : '+controller.getRecord().Id);
    }
    // Method to generate and return the PDF content
    public void generatePDF() {
        System.debug('Here in generatepdf');
        System.debug('generatepdf :: this.recordId : '+this.recordId);
        List<Id> caseIds = new List<Id>();
        caseIds.add(this.recordId);
        createDocument(caseIds);
    }

    public static void CreateDocument(List<Id> caseIdList) {
        Map<Id, ContentVersion> caseContentVersionMap = new Map<Id, ContentVersion>();
        List<Case> cases = [Select id,CaseNumber from Case where Id IN:caseIdList];
        
        for(Case caseRecord : cases) {
            // Generate PDF content
            PageReference pageRef = Page.GenerateNOC;
            Blob pdfContent;
            pageRef.getParameters().put('id', caseRecord.Id); // Set the ID parameter
            if (!Test.isRunningTest()) {
                pdfContent = pageRef.getContentAsPDF();
            }else{
                pdfContent = blob.valueOf('test');
            }

            // Create ContentVersion
            ContentVersion cv = new ContentVersion();
            cv.Title = caseRecord.CaseNumber+'-'+'NOC';
            cv.Document_Type__c='Generated NOC';
            cv.VersionData = pdfContent;
            cv.PathOnClient = caseRecord.CaseNumber+'-'+'NOC.pdf';
            //insert cv;
            caseContentVersionMap.put(caseRecord.Id, cv);
        }
        
        if(!caseContentVersionMap.keyset().isEmpty()) {
            //INSERT receiptDocumentMap.values();
            system.debug('caseContentVersionMap values'+caseContentVersionMap);
            //INSERT caseContentVersionMap.values();
            UPSERT caseContentVersionMap.values();
        }
            Map<Id, ContentVersion> newContentVersionMap = new Map<Id, ContentVersion>([SELECT Id, ContentDocumentId
                                                                                        FROM ContentVersion
                                                                                        WHERE Id IN: caseContentVersionMap.values()]);
            List<ContentDocumentLink> contentDocumentLinkInsertList = new List<ContentDocumentLink>();
            for(Id caseId : caseContentVersionMap.keyset()) {
                ContentVersion contentVerRec = caseContentVersionMap.get(caseId);
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = newContentVersionMap.get(contentVerRec.Id).ContentDocumentId;
                cdl.LinkedEntityId =caseId; // Id of the SObject you want to link the PDF to
                cdl.ShareType = 'V'; // 'V' means Viewer Access
                cdl.Visibility = 'AllUsers'; // Set visibility as required
                
                contentDocumentLinkInsertList.add(cdl);
            }
            
            if(!contentDocumentLinkInsertList.isEmpty()) {
                INSERT contentDocumentLinkInsertList;
            }
        // }
    }
}