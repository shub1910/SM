public without sharing class MultipleAllocationController {
    
    @AuraEnabled
    public static Boolean checkForActiveCases(String receiptId){
        String statusLabel = System.Label.Closing_Values_For_Case;
        List<String> statusValues = statusLabel.split(',');
        List<Case> caseList = [SELECT Id, CaseNumber, Status FROM Case WHERE Receipt__c =: receiptId AND Status NOT IN: statusValues AND RecordType.Name =: 'Receipt Multi Allocation'];
        Boolean activeCasesFound = caseList.size() > 0 ? true : false;
        String bypass = System.Label.bypass_active_case_validation;
        activeCasesFound = bypass == 'true' ? false : activeCasesFound;
        return activeCasesFound;
    }
    
    @AuraEnabled(cacheable=true)
    public static Receipt__c getReceiptDetails(Id recordId) {
        return [
            SELECT Id, Name,Unapplied_Amount__c,Fund_available_for_FT_Refund__c,
                   Receipt_Amount_Number__c,Oracle_Receipt_Status__c,Is_Receipt_Reversed__c,Receipt_Status__c,
                   Sales_Booking__c,Sales_Booking__r.Name,
                   Customer_Unit__c,
                   Customer_Unit__r.Total_Outstanding_Amount__c,
                   Customer_Unit__r.Account__r.Name,
                   Customer_Unit__r.Name,
                   Customer_Unit__r.Account__c,
                   Unidentified__c
            FROM Receipt__c
            WHERE Id = :recordId
            LIMIT 1
        ];
    }
    @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getCustomerUnitDetails(Id recordId) {
        return [
            SELECT Id,Name,Total_Outstanding_Amount__c,Account__r.Name,Unit_Active__c,
                   Sales_Booking__r.Name
            FROM Customer_Unit__c
            WHERE Sales_Booking__c = :recordId
            LIMIT 1
        ];
    }
    
   @AuraEnabled
    public static Case createCase(Case jsonData) {
        Set<Id> receiptIds = new Set<Id>();
        List<Receipt__c> receiptsList = new List<Receipt__c>();
        List<Case_Unit__c> caseUnitsToInsert = new List<Case_Unit__c>();
        Case multipleAllocationCase = jsonData;  
        insert  multipleAllocationCase;
        Set<Id> receiptsWithOpenCases = new Set<Id>();
        if(multipleAllocationCase!= null && multipleAllocationCase.Id != null) {
            List<Case> caseNumberList = [Select Id,CaseNumber From Case Where Id =:multipleAllocationCase.Id Limit 1];
            Case objCase = new Case();
            objCase.Id = caseNumberList[0].Id;
            objCase.Subject = 'SR - Receipt Multi Allocation : '+caseNumberList[0].CaseNumber;
            update objCase;
        }
        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(multipleAllocationCase.JSON_Data__c); 
        for (Object rawEntry : rawList) {
            Map<String, Object> entry = (Map<String, Object>) rawEntry;
            Case_Unit__c cu = new Case_Unit__c();
            cu.Case__c = multipleAllocationCase.Id;
            if (entry.containsKey('Customer_Unit__c')) {
                String cuId = (String) entry.get('Customer_Unit__c');
                if (String.isNotBlank(cuId)) {
                    cu.Customer_Unit__c = cuId;
                }
            }
            //cu.Amount__c = (Decimal) entry.get('amountToTransfer');
            cu.Amount__c = Decimal.valueOf( String.valueOf(entry.get('amountToTransfer')) );
            String rcId =  String.ValueOf(entry.get('Id')) != null ? String.ValueOf(entry.get('Id')) : '';
            String rcType = String.isNotBlank(rcId)?String.valueOf(Id.valueOf(rcId).getSObjectType()):'';
             if(String.isNotBlank(rcId) &&  rcType.contains('Receipt__c')){
                cu.Receipt__c = rcId;
                receiptIds.add(rcId);
            }
            caseUnitsToInsert.add(cu);
        }
        Map<Id,Receipt__c> receiptMap = new Map<Id,Receipt__c>([SELECT Id, Requested_Refund_Amount__c FROM Receipt__c WHERE Id =: multipleAllocationCase.Receipt__c]);
        if(!String.isBlank(multipleAllocationCase.Receipt__c) && multipleAllocationCase.ParentId == null && receiptMap.containsKey(multipleAllocationCase.Receipt__c)){
            Receipt__c rc = new Receipt__c();
            rc.Id = multipleAllocationCase.Receipt__c;
            Decimal receiptReqAmount = receiptMap.get(rc.Id).Requested_Refund_Amount__c != null ? receiptMap.get(rc.Id).Requested_Refund_Amount__c : 0;
            rc.Requested_Refund_Amount__c = receiptReqAmount + multipleAllocationCase.Amount__c;
            receiptsList.add(rc);
        }
        if (!caseUnitsToInsert.isEmpty()) {
            INSERT caseUnitsToInsert;
        }
        if (!receiptsList.isEmpty()) {
            UPDATE receiptsList;
        }
        
        if(multipleAllocationCase.ParentId != null) {
            List<Receipt__c> receiptToBeUpdatedList = new List<Receipt__c>();
            List<Case_Unit__c> cuList = [SELECT Receipt__c, Receipt__r.Requested_Refund_Amount__c,Amount__c, Case__r.Status, Case__c,
                                        Credit_Memo__r.Requested_Hold_Amount__c, Credit_Memo__c FROM Case_Unit__c
                                        WHERE (Receipt__c =: multipleAllocationCase.Receipt__c ) AND Case__r.Status != null ]; 
            for (Case_Unit__c cu : cuList) {
                if(cu.Case__r.Status != 'Closed' && cu.Case__r.Status != 'Rejected'){
                    if(cu.Receipt__c != null){
                        receiptsWithOpenCases.add(cu.Receipt__c);
                    } 
                }
            }
            for (Case_Unit__c cu2 : cuList) {
                    if(cu2.Receipt__c != null && receiptMap.containsKey(cu2.Receipt__c)){
                        Receipt__c rc = new Receipt__c();
                        rc.Id = cu2.Receipt__c;
                        rc.Has_Open_Cases__c = receiptsWithOpenCases.contains(cu2.Receipt__c);
                        receiptMap.put(rc.Id,rc);                        
                    }
            }
            if (!receiptMap.isEmpty()) {
                update receiptMap.values();
            }
        }
        return multipleAllocationCase;     
    }
    
    @InvocableMethod(label='Create CMDMAndTransactions' description='Create CMDMAndTransactions')
    public static void createTransactions(List<Id> caseId) {
         List<Credit_Memo__c> creditMemoList = new List<Credit_Memo__c>();
         List<Debit_Memo__c> debitMemoList = new List<Debit_Memo__c>();
         List<Transaction__c> transactionRecords = new List<Transaction__c>();
         List<Receipt__c> receiptList = new List<Receipt__c>();
         Id cmRecTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
         if (caseId != null) {
            Case caseObj = [SELECT Id,JSON_Data__c,Receipt__c,Receipt__r.Customer_Unit__c,Receipt__r.Sales_Booking__c,
                                   Amount__c,Receipt__r.Fund_Transfer_Amount__c,Receipt__r.Requested_Refund_Amount__c  
                            FROM Case 
                            WHERE Id IN:caseId LIMIT 1];
            if (!String.isBlank(caseObj.JSON_Data__c)) {
                 List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseObj.JSON_Data__c);
                 for (Object item : rawList) {
                     Map<String, Object> receipt = (Map<String, Object>) item;
                     system.debug('receipt >>'+receipt );
                     if (receipt.containsKey('Id') && receipt.containsKey('amountToTransfer') && Decimal.valueOf(String.valueOf(receipt.get('amountToTransfer'))) > 0) {
                         Credit_Memo__c cmObj = new Credit_Memo__c();
                         cmObj.Case__c = caseObj.Id;
                         cmObj.Credit_Memo_Date__c = System.Today();
                         cmObj.Credit_Memo_Type__c = 'Fund Transfer';
                         cmObj.GL_Date__c = System.Today();
                         cmObj.Synch_Credit_Memo_to_Oracle__c = true;
                         cmObj.Sales_Booking__c = String.valueOf(receipt.get('Sales_Booking__c'));
                         cmObj.Customer_Unit__c= String.valueOf(receipt.get('Customer_Unit__c'));
                         cmObj.Credit_Amount_Number__c = Decimal.valueOf(String.valueOf(receipt.get('amountToTransfer')));
                         cmObj.RecordTypeId = cmRecTypeId;  
                         creditMemoList.add(cmObj);
                     }
                 }
            }
            if(!creditMemoList.isEmpty()) {
                insert creditMemoList;
                for(Credit_Memo__c objCM : creditMemoList) {                                             
                     Debit_Memo__c debitObj = new Debit_Memo__c();
                     debitObj.Case__c = caseObj.Id;
                     debitObj.Debit_Amount_Number__c = objCM.Credit_Amount_Number__c;
                     debitObj.Debit_Memo_Date__c = System.Today();
                     debitObj.Debit_Memo_Type__c = 'Fund Transfer';
                     debitObj.Debit_Memo_Category__c = 'Actual';
                     debitObj.Sales_Booking__c = caseObj.Receipt__r.Sales_Booking__c;
                     debitObj.Customer_Unit__c= caseObj.Receipt__r.Customer_Unit__c;
                     debitObj.GL_Date__c = System.Today();
                     debitObj.Applied_Amount_Number__c = objCM.Credit_Amount_Number__c;
                     debitObj.Credit_Memo__c = objCM.Id;
                     debitMemoList.add(debitObj);
                }
            }
            
            if(!debitMemoList.isEmpty()) {
                insert debitMemoList;
                for(Debit_Memo__c objDebit : debitMemoList) {
                     Transaction__c tc = new Transaction__c();
                     tc.Receipt__c = caseObj.Receipt__c;
                     tc.Debit_Memo__c = objDebit.Id;
                     tc.GL_Date__c = System.today();
                     tc.Trnasaction_Date__c = System.today();
                     tc.Type__c = 'Fund Transfer';
                     tc.Amount_Number__c = objDebit.Applied_Amount_Number__c;
                     transactionRecords.add(tc);
                }
            }
            if(caseObj.Receipt__c != null && caseObj.Amount__c != null) {
                Receipt__c rcpt = new Receipt__c();
                rcpt.Id = caseObj.Receipt__c;
                Decimal ftAmount = caseObj.Receipt__r.Fund_Transfer_Amount__c != null ? 
                                   caseObj.Receipt__r.Fund_Transfer_Amount__c : 0;
                Decimal holdAmount = caseObj.Receipt__r.Requested_Refund_Amount__c!= null ? 
                                   caseObj.Receipt__r.Requested_Refund_Amount__c: 0;

                rcpt.Fund_Transfer_Amount__c  = ftAmount  + caseObj.Amount__c;
                //rcpt.Requested_Refund_Amount__c = holdAmount - caseObj.Amount__c;
                receiptList.add(rcpt);
            }
                     
            if(!transactionRecords.isEmpty()) {
                insert transactionRecords;
            }
            if(!receiptList.isEmpty()) {
                update receiptList;
            }

         }
    }
    
    @AuraEnabled
    public static List<DocList> getDocuments(){
        List<CRM_MANDatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_MANDatory_Document__mdt WHERE Support_Process__c='Receipt Multi Allocation'];
        List<DocList> dcList = new List<DocList>();
        for(CRM_MANDatory_Document__mdt record : myMetadataRecords) {
            DocList tempDoc = new DocList();
            tempDoc.docName = record.Document_Type__c;
            tempDoc.required = record.Is_Required__c;
            dcList.add(tempDoc);
        }
        return dcList;
    }
    
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
    }
    
    @AuraEnabled
    public static Customer_Unit__c getSalesBookingDetails(String recordId){
        return [SELECT Id, Name, Total_Outstanding_Amount__c,Account__r.Name,Sales_Booking__r.Name,Unit_Active__c
                FROM Customer_Unit__c WHERE Id =: recordId];
    }
}