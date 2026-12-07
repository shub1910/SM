public class createRefundController {
    @AuraEnabled
    public static customerUnitWrapper getCustomerUnitDetails(String accId, String refundType){
        customerUnitWrapper wrp = new customerUnitWrapper();
        if(refundType == 'EOI Refund'){
            wrp.eoiList = [SELECT Id,Account__c,Name FROM EOI__c WHERE Account__c = :accId];
        } else if(refundType == 'Token and DP Refund') {
            wrp.unitList = [SELECT Id,Account__c,Unit_Active__c,Name,Sales_Booking__r.URF_Signed_By_Buyer__c FROM Customer_Unit__c WHERE Account__c = :accId AND Sales_Booking__r.Deal_Status__c IN ('Cancelled', 'Auto Cancelled')];
        } else {
            wrp.unitList = [SELECT Id,Account__c,Unit_Active__c,Name,Sales_Booking__r.URF_Signed_By_Buyer__c FROM Customer_Unit__c WHERE Account__c = :accId];
        }
        List<CRM_MANDatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_MANDatory_Document__mdt WHERE Support_Process__c='Refund'];
        wrp.docList = new List<DocList>();
        
        for(CRM_MANDatory_Document__mdt record : myMetadataRecords) {
            DocList tempDoc = new DocList();
            tempDoc.docName = record.Document_Type__c;
            tempDoc.required = record.Is_Required__c;
            wrp.docList.add(tempDoc);
        }
        
        List<Map<String,String>> refundTypes = new List<Map<String,String>>();
        for(Schema.PicklistEntry itr : Case.Refund_Type__c.getDescribe().getPicklistValues()){
            refundTypes.add(new Map<String,String>{'label' =>  itr.getLabel(), 'value' =>  itr.getValue()});
        }
        wrp.refundTypeOptions = refundTypes;
        return wrp;
    }
    
    
    @AuraEnabled
    public static List<BankBranch__c> getBanks() {
        List<BankBranch__c> banksList = [SELECT Id, Name, BankName__c,BranchCode__c,BranchName__c,FusionBanknameID__c,FusionBranchID__c FROM BankBranch__c];
        return banksList.size() > 0 ? banksList : null;
    }
    @AuraEnabled
    public static Id createRefundCase(Case caseRecord) {
        try {
            if(String.isBlank(caseRecord.Receipt__c)) {
                throw new AuraHandledException('Receipt cannot be blank');
            }
            caseRecord.FusionBranchID__c = String.valueOf(caseRecord.FusionBranchID__c);
            insert caseRecord;
            return caseRecord.Id;
            
        } catch (DmlException e) {
            throw new AuraHandledException('Error creating case: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static receiptWrapper getReceiptDetails(String unitId, String refundType){
        List<Receipt__c> recList = new List<Receipt__c>();
        
        String query = 'SELECT Id, Name, Receipt_Amount_Number__c, Applied_Amount_Number__c, Bank_Name__c, Mode_of_Payment__c, ' +
            'Receipt_Amount_Project_Currency__c, Bank_Branch__c, Swift_Code__c, Account_IBAN__c, Bank_Account_Number__c, ' +
            'Bank_Account_Name__c, Cheque__c, Cheque_Date__c, Cheque_Type__c, Unapplied_Amount__c, Transaction_Number__c, ' +
            'Customer_Unit__c FROM Receipt__c WHERE Receipt_Status__c IN (\'Partially Applied\', \'Open\') ' +
            'AND Unapplied_Amount__c > 0 ' +
            'AND (Customer_Unit__c = :unitId OR EOI__c = :unitId)';
        
        if(refundType == 'Token and DP Refund') {
            query += ' AND (Receipt_Category__c IN (\'DP\', \'Token Amount\'))';
        }
        recList = Database.query(query);
        receiptWrapper rec = new receiptWrapper();
        if (recList.size() > 0) {
            rec.receiptDetails = recList;
            rec.isSuccess = true;
        }
        return rec;
    }
    
    // @AuraEnabled
    // public static Map<String, Object> updateDocumentsWithCase(List<String> documents, Id caseId){
    //     Map<String, Object> result = new Map<String, Object>();
    //     List<Document__c> documentsToUpdate = new List<Document__c>();
    //     if(!documents.isEmpty() && caseId != null){
    //         for(String docId : documents){
    //             if(docId != NULL){
    //                 Document__c doc = new Document__c(id = docId);
    //                 doc.Case__c = caseId;
    //                 documentsToUpdate.add(doc);
    //             }
    //         }
    //     }else{
    //         result.put('status', 'error');
    //         result.put('payload', 'No Documents found.');
    //         if(caseId == null)
    //         result.put('payload', 'Case Id cannot be blank');
    //         return result;
    //     }
        
    //     try {
    //         if(documentsToUpdate.size() > 0)
    //             update documentsToUpdate;
    //         result.put('status', 'success');
    //         result.put('payload', 'Documents successfully attached to Case.');
    //         result.put('payload-extra', 'documents added as well.');
    //     } catch (Exception e) {
    //         result.put('status', 'error');
    //         result.put('payload', e.getMessage());
    //     }
        
    //     return result;
    // }
    
    public class customerUnitWrapper{
        @AuraEnabled
        public List<EOI__c> eoiList;
        @AuraEnabled
        public List<Customer_Unit__c> unitList;
        @AuraEnabled
        public List<DocList> docList;
        @AuraEnabled
        public List<Map<String, String>> refundTypeOptions;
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