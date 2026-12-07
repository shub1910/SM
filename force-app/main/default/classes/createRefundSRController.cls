public class createRefundSRController {
    @AuraEnabled
    public static customerUnitWrapper getCustomerUnitDetails(String accId, String refundType){
        customerUnitWrapper wrp = new customerUnitWrapper();
        if(refundType == 'EOI Refund'){
            wrp.eoiList = [SELECT Id,Account__c,Name FROM EOI__c WHERE Account__c = :accId];
        } else if(refundType == 'Token and DP Refund') {
            wrp.unitList = [SELECT Id,Account__c,Unit_Active__c,Name,Sales_Booking__r.URF_Signed_By_Buyer__c,Sales_Booking__c FROM Customer_Unit__c WHERE Account__c = :accId AND Sales_Booking__r.Deal_Status__c IN ('Cancelled', 'Auto Cancelled')];
        } else {
            wrp.unitList = [SELECT Id,Account__c,Unit_Active__c,Name,Sales_Booking__r.URF_Signed_By_Buyer__c,Sales_Booking__c FROM Customer_Unit__c WHERE Account__c = :accId];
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
            caseRecord.FusionBranchID__c = String.valueOf(caseRecord.FusionBranchID__c);
            insert caseRecord;
            // Parse JSON into a list of wrapper objects
            List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseRecord.JSON_Data__c);
            List<Case_Unit__c> caseUnitsToInsert = new List<Case_Unit__c>();
            Set<Id> receiptIds = new Set<Id>();
            Set<Id> creditIds = new Set<Id>();

            for (Object rawEntry : rawList) {
                Map<String, Object> entry = (Map<String, Object>) rawEntry;
                Case_Unit__c cu = new Case_Unit__c();
                cu.Case__c = caseRecord.Id;
                cu.Customer_Unit__c = !String.isBlank(caseRecord.Existing_Customer_Unit__c) ? caseRecord.Existing_Customer_Unit__c : null;
                Decimal amt = (Decimal)entry.get('refundAmount');
                cu.Amount__c =amt;
                String rcId =  String.ValueOf(entry.get('Id')) != null ? String.ValueOf(entry.get('Id')) : '';
                String cmId =  String.ValueOf(entry.get('CreditMemoId')) != null ? String.ValueOf(entry.get('CreditMemoId')) : '';           
                String rcType = String.isNotBlank(rcId)?String.valueOf(Id.valueOf(rcId).getSObjectType()):'';
                String cmType = String.isNotBlank(cmId)?String.valueOf(Id.valueOf(cmId).getSObjectType()):'';
                system.debug('rcType>>'+rcType);
                system.debug('cmType>>'+cmType);
                if(String.isNotBlank((String) entry.get('Id')) &&  rcType.contains('Receipt__c')){
                    cu.Receipt__c = (String) entry.get('Id');
                    receiptIds.add((String) entry.get('Id'));
                    }
                if(String.isNotBlank((String) entry.get('CreditMemoId')) && cmType.contains('Credit_Memo__c')){
                    cu.Credit_Memo__c = (String) entry.get('CreditMemoId');
                    creditIds.add((String) entry.get('CreditMemoId'));
                }
                caseUnitsToInsert.add(cu);
            }
            Map<Id,Receipt__c> receiptMap = new Map<Id,Receipt__c>([SELECT Id, Requested_Refund_Amount__c FROM Receipt__c WHERE Id IN: receiptIds]);
            Map<Id,Credit_Memo__c> creditMemoMap = new Map<Id,Credit_Memo__c>([SELECT Id, Requested_Hold_Amount__c FROM Credit_Memo__c WHERE Id IN: creditIds]);
            List<Receipt__c> receiptsList = new List<Receipt__c>();
            List<Credit_Memo__c> CreditMemoList = new List<Credit_Memo__c>();
            for (Object rawEntry2 : rawList) {
                Map<String, Object> entry2 = (Map<String, Object>) rawEntry2;
                String recId = (String) entry2.get('Id');
                String creditMemoId = (String) entry2.get('CreditMemoId');
                if(!String.isBlank(recId) && receiptMap.containsKey(recId)){
                    Receipt__c rc = new Receipt__c();
                    rc.Id = recId;
                    Decimal receiptReqAmount = receiptMap.get(recId).Requested_Refund_Amount__c != null ? receiptMap.get(recId).Requested_Refund_Amount__c : 0;
                    Decimal FTReqAmount = (Decimal) entry2.get('refundAmount') != null ? (Decimal) entry2.get('refundAmount') : 0;
                    rc.Requested_Refund_Amount__c = receiptReqAmount + FTReqAmount;
                    receiptsList.add(rc);
                }
                if(!String.isBlank(creditMemoId) && creditMemoMap.containsKey(creditMemoId)){
                    Credit_Memo__c cm = new Credit_Memo__c();
                    cm.Id = creditMemoId;
                    Decimal cmReqAmount = creditMemoMap.get(creditMemoId).Requested_Hold_Amount__c != null ? creditMemoMap.get(creditMemoId).Requested_Hold_Amount__c : 0;
                    Decimal ReqAmount = (Decimal) entry2.get('refundAmount') != null ? (Decimal) entry2.get('refundAmount') : 0;
                    cm.Requested_Hold_Amount__c = cmReqAmount + ReqAmount;
                    CreditMemoList.add(cm);
                }
            }

            if (!caseUnitsToInsert.isEmpty()) {
                insert caseUnitsToInsert;
            }
            if (!receiptsList.isEmpty()) {
                UPDATE receiptsList;
            }
            if (!CreditMemoList.isEmpty()) {
                UPDATE CreditMemoList;
            }
            return caseRecord.Id;

        } catch (DmlException e) {
            throw new AuraHandledException('Error creating case: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static receiptWrapperFinal getReceiptDetails(String unitId, String refundType){
        List<Receipt__c> receipts = new List<Receipt__c>();
        List<ReceiptWrapper> results = new List<ReceiptWrapper>();
        // receiptWrapperFinal finalResults = new receiptWrapperFinal();
        List<Receipt__c> recList = new List<Receipt__c>();
        List<Credit_Memo__c> creditMemoList = new List<Credit_Memo__c>();        
        Set<Id> receiptIds = new Set<Id>();
        String query = 'SELECT Id, Name, Receipt_Amount_Number__c, Applied_Amount_Number__c, Bank_Name__c, Mode_of_Payment__c, ' +
            'Receipt_Amount_Project_Currency__c, Bank_Branch__c, Swift_Code__c, Account_IBAN__c, Bank_Account_Number__c, ' +
            'Bank_Account_Name__c, Cheque__c, Cheque_Date__c, Cheque_Type__c, Unapplied_Amount__c, Transaction_Number__c, ' +
            'Customer_Unit__c, Sales_Booking__c FROM Receipt__c WHERE Receipt_Status__c IN (\'Partially Applied\', \'Open\') ' +
            'AND Unapplied_Amount__c > 0 ' +
            'AND (Customer_Unit__c = :unitId OR EOI__c = :unitId)';

        if(refundType == 'Token and DP Refund') {
            query += ' AND (Receipt_Category__c IN (\'DP\', \'Token Amount\'))';
        }
        receipts = Database.query(query);
        Map<Id, Credit_Memo__c> creditMemosMap = new Map<Id, Credit_Memo__c>([SELECT Id,Name,Customer_Unit__c,Customer_Name__c,Sales_Booking__c,Customer_Unit__r.Name,Unapplied_Amount__c,
                                                                            Applied_Amount_Number__c,Credit_Amount_Number__c, Credit_Memo_Date__c FROM Credit_Memo__c WHERE 
                                                                            (Customer_Unit__c = :unitId) 
                                                                            AND Unapplied_Amount__c > 0
                                                                            AND Fund_available_for_FT_Refund__c > 0 //Added by Komal S
                                                                            AND Credit_Memo_Type__c = 'Fund Transfer' //Added by Komal S
                                                                            AND cancelled__c = false
                                                                            ORDER BY createdDate DESC LIMIT 100]);

        for (Receipt__c r : receipts) {
            receiptIds.add(r.Id);
        }

        // Fetch open Case_Units__c related to those receipts
        Map<Id, Decimal> receiptToCaseUnitsMap = new Map<Id, Decimal>();
        if (!receiptIds.isEmpty()) {
            List<Case_Unit__c> caseUnits = [
                SELECT Id, Amount__c, Receipt__c, Credit_Memo__c, Case__r.Status
                FROM Case_Unit__c
                WHERE (Receipt__c IN :receiptIds OR Credit_Memo__c IN: creditMemosMap.keySet())
                AND Case__r.Status NOT IN ('Closed', 'Rejected','Reversed')
            ];
            
            for (Case_Unit__c cu : caseUnits) {
                if (!receiptToCaseUnitsMap.containsKey(cu.Receipt__c) && cu.Receipt__c != null) {
                    receiptToCaseUnitsMap.put(cu.Receipt__c, 0);
                } else if (!receiptToCaseUnitsMap.containsKey(cu.Credit_Memo__c) && cu.Credit_Memo__c != null){
                    receiptToCaseUnitsMap.put(cu.Credit_Memo__c, 0);
                }
                decimal amt = receiptToCaseUnitsMap.containsKey(cu.Receipt__c) ? receiptToCaseUnitsMap.get(cu.Receipt__c) : (receiptToCaseUnitsMap.containsKey(cu.Credit_Memo__c) ? receiptToCaseUnitsMap.get(cu.Credit_Memo__c) : 0);
                Id parentid = receiptToCaseUnitsMap.containsKey(cu.Receipt__c) ? cu.Receipt__c : cu.Credit_Memo__c;
                receiptToCaseUnitsMap.put(parentid, cu.Amount__c+amt);
            }
        }
        
        if(!receipts.isEmpty()){
            for (Receipt__c rec : receipts) {
                receiptWrapper wrap = new receiptWrapper();
                // wrap.receiptDetails = new List<Receipt__c>();  // ✅ Initialize list
                // wrap.receiptDetails.add(rec);
                recList.add(rec);
                wrap.receiptId = receiptToCaseUnitsMap.containsKey(rec.Id) ? rec.Id : null;
                wrap.parentId = rec.Id;
                wrap.receipt = rec;
                wrap.totalCaseUnitAmount = receiptToCaseUnitsMap.containsKey(rec.Id) ? receiptToCaseUnitsMap.get(rec.Id) : 0;
                results.add(wrap);
                system.debug('wrapReceipts>>'+wrap);
            }
        }
        if(!creditMemosMap.keySet().isEmpty()){
            for (Credit_Memo__c cm : creditMemosMap.values()) {
                receiptWrapper wrap = new receiptWrapper();
                creditMemoList.add(cm);
                wrap.creditMemo = cm;
                wrap.parentId = cm.Id;
                wrap.receiptId = receiptToCaseUnitsMap.containsKey(cm.Id) ? cm.Id : null;
                wrap.totalCaseUnitAmount = receiptToCaseUnitsMap.containsKey(cm.Id) ? receiptToCaseUnitsMap.get(cm.Id) : 0;
                results.add(wrap);
                system.debug('wrapCredits>>'+wrap);
            }
        }
        
        // }
        // receiptWrapper rec = new receiptWrapper();
        // if (recList.size() > 0) {
        //     rec.receiptDetails = recList;
        //     rec.isSuccess = true;
        // }
            system.debug('results>>'+results.size());
            system.debug('results>>'+results);
            receiptWrapperFinal wrap2 = new receiptWrapperFinal();
            wrap2.isSuccess = (!recList.isEmpty() || !creditMemoList.isEmpty()) ? true : false;
            wrap2.receiptDetails = new List<Receipt__c>();
            wrap2.receiptDetails.addAll(recList);
            wrap2.creditMemoDetails = new List<Credit_Memo__c>();
            wrap2.creditMemoDetails.addAll(creditMemoList);
            wrap2.wrapperData = new List<receiptWrapper>();
            wrap2.wrapperData.addAll(results);
        return wrap2;
    }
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

     public class receiptWrapperFinal {
        @auraEnabled
        public List<Receipt__c> receiptDetails;
        @auraEnabled
        public List<Credit_Memo__c> creditMemoDetails;
        @auraEnabled
        public List<receiptWrapper> wrapperData;
        @auraEnabled
        public Boolean isSuccess;
    }

    public class receiptWrapper {
        @auraEnabled
        public Decimal totalCaseUnitAmount;
        @auraEnabled
        public String receiptId;
        @auraEnabled
        public String parentId;
        @auraEnabled
        public Receipt__c receipt;
        @auraEnabled
        public Credit_Memo__c creditMemo;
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