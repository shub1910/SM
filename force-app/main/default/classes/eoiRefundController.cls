public class eoiRefundController {
    @AuraEnabled
    public static eoiWrapper getEOIDetails(String accId){
        eoiWrapper wrp = new eoiWrapper();
        wrp.eoiList = [Select Id, Name,Account__c,Status__c, Deposit_Amount__c from EOI__c where Account__c != null and Status__c in ('Allocated','Confirmed') and Account__c =:accId and Deposit_Amount__c != null];
        List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='Refund'];
        wrp.docList = new List<DocList>();
    
            for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
                DocList tempDoc = new DocList();
                tempDoc.docName = record.Document_Type__c;
                tempDoc.required = record.Is_Required__c;
                wrp.docList.add(tempDoc);
            }
       return wrp; 
    }
    
    @AuraEnabled
    public static receiptWrapper getReceiptDetails(String eoiId){
        List<Receipt__c> recList = new List<Receipt__c>();
        recList = [Select Id, Name, Receipt_Amount_Number__c, Applied_Amount_Number__c, Receipt_Amount_Project_Currency__c, Unapplied_Amount__c from Receipt__c where EOI__c != null and EOI__r.Status__c  in ('Allocated','Confirmed') and EOI__c =: eoiId];
        receiptWrapper rec = new receiptWrapper();
        if(recList.size() > 0){
            rec.receiptDetails = recList;
            rec.isSuccess = true;
        }
        return rec;
    }

    @AuraEnabled
    public static Map<String, Object> updateDocumentsWithCase(List<String> documents, Id caseId){
        Map<String, Object> result = new Map<String, Object>();
        List<Document__c> documentsToUpdate = new List<Document__c>();
        if(!documents.isEmpty() && caseId != null){
            for(String docId : documents){
                if(docId != NULL){
                    Document__c doc = new Document__c(id = docId);
                    doc.Case__c = caseId;
                    documentsToUpdate.add(doc);
                }
            }
        }else{
            result.put('status', 'error');
            result.put('payload', 'No Documents found.');
            if(caseId == null)
            result.put('payload', 'Case Id cannot be blank');
            return result;
        }

        try {
            if(documentsToUpdate.size() > 0)
                update documentsToUpdate;
            result.put('status', 'success');
            result.put('payload', 'Documents successfully attached to Case.');
            result.put('payload-extra', 'documents added as well.');
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload', e.getMessage());
        }

        return result;
    }
    
    public class eoiWrapper{
         @AuraEnabled
        public List<EOI__c> eoiList;
        @AuraEnabled
        public List<DocList> docList;
    }
    
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
    }
    
    public class receiptWrapper{
        @auraEnabled
        public List<Receipt__c> receiptDetails;
        @auraEnabled
        public Boolean isSuccess;
    }
    
    public class bankDetails{
        @AuraEnabled public String bankName{ get;set; }
        @AuraEnabled public String bankAccountName{ get;set; }
        @AuraEnabled public String bankAccountNo{ get;set; }
        @AuraEnabled public String accIBAN{ get;set; }
        @AuraEnabled public String swiftCode{ get;set; }
        @AuraEnabled public String bankBranch{ get;set; }
        
    }

}