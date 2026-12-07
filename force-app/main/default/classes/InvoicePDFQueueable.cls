public class InvoicePDFQueueable implements Queueable, Database.AllowsCallouts {
    
    List<Id> commissionIds;
    Integer index;
    
    public InvoicePDFQueueable(List<Id> commissionIds) {
        this(commissionIds, 0);
    }
    
    public InvoicePDFQueueable(List<Id> commissionIds, Integer index) {
        this.commissionIds = commissionIds;
        this.index = index;
    }
    
    public void execute(QueueableContext qc) {
        
        Id commissionId = commissionIds[index];
        generatePDF(commissionId);
        
        if (index + 1 < commissionIds.size()) {
            System.enqueueJob(
                new InvoicePDFQueueable(commissionIds, index + 1)
            );
        }
    }
    
    public static Id generatePDF(Id commissionId) {
        String invoiceNumber = getInvoiceNumber();
        if(invoiceNumber == NULL) {
            return NULL;
        }
        
        PageReference pageRef = Page.InvoicePDF;
        pageRef.getParameters().put('id', commissionId);
        pageRef.getParameters().put('invoiceNo', invoiceNumber);

        
        Blob pdf = Test.isRunningTest()
            ? Blob.valueOf('TEST PDF')
            : pageRef.getContentAsPDF();
        
        ContentVersion cv = new ContentVersion(
            Title = invoiceNumber,
            PathOnClient = invoiceNumber + '.pdf',
            VersionData = pdf,
            Document_Type__c = 'Broker Invoice',
            Invoice_Status__c = 'Proforma'
        );
        
        insert cv;
        
        cv = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];
        
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cv.ContentDocumentId,
            LinkedEntityId = commissionId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        
        insert cdl;
        
        Database.update(
            new Commission_Detail__c(
                Id = commissionId, Invoice_Created_Date_Time__c = system.Now(),
                Invoice_Created__c = true, Supplier_Invoice_Number__c = invoiceNumber, Supplier_Invoice_Date__c = system.today()),
            false
        );
        
        return cv.Id;
    }
    
    public static String getInvoiceNumber() {
        List<AP_Invoice__c> inovices = [SELECT Id, Name FROM AP_Invoice__c ORDER BY Createddate DESC LIMIT 1];
        if(inovices.isEmpty()) {
            return null;
        }
        return inovices[0].Name;
        
        /*Sequence_Setting__c seq =
            [SELECT Id, Prefix__c, Last_Number__c
             FROM Sequence_Setting__c
             WHERE Name = 'INVOICE'
             LIMIT 1
             FOR UPDATE];
        
        Long lastNumber =
            seq.Last_Number__c == null
            ? 0
            : Long.valueOf(String.valueOf(seq.Last_Number__c));
        
        Long nextNumber = lastNumber + 1;
        seq.Last_Number__c = nextNumber;
        
        update seq;
        
        return seq.Prefix__c + String.valueOf(nextNumber).leftPad(5, '0');*/
    }
}