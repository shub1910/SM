public without sharing class PenaltyWaiverController {
    public PenaltyWaiverController() {

    }

    @AuraEnabled
    public static List<Id> getApproverIds(Decimal penaltyAmount, String penaltyReason){
        List<Id> result = new List<Id>();
        try {
            PenaltyWaiverUtility.ApprovalDetails approverObj = PenaltyWaiverUtility.getApproverRoles(penaltyAmount, penaltyReason);
            System.debug('approverObj ' + approverObj);
            if(approverObj != null && approverObj.approverRoles != null && !approverObj.approverRoles.isEmpty()){
                List<User> users = [SELECT Id, Name, UserRoleId, UserRole.Name, UserRole.DeveloperName FROM User WHERE UserRole.Name IN :approverObj.approverRoles];
                System.debug(users.size() + ' users ' + users);
                if(users != null && !users.isEmpty()){
                    for (String roleitr : approverObj.approverRoles) {
                        Boolean usrFound = false;
                        for (User usritr : users) {
                        System.debug('usrFound ' + usrFound+' UserRole: '+usritr.UserRole.Name+' roleitr: '+roleitr +' condt: '+(!usrFound && usritr.UserRole.Name == roleitr));
                        if(!usrFound && usritr.UserRole.Name == roleitr){
                                usrFound = true;
                                result.add(usritr.Id);
                                break;
                            }
                        }
    
                        if(!usrFound){
                            result.add(UserInfo.getUserId());
                        }
                    }
                }else {
                    result = new List<Id>{
                        UserInfo.getUserId(),
                        UserInfo.getUserId(),
                        UserInfo.getUserId()
                    };
                }
            }else {
                result = new List<Id>{
                    UserInfo.getUserId(),
                    UserInfo.getUserId(),
                    UserInfo.getUserId()
                };
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<Map<String, String>> getCustomerUnits(Id accountId){
        try {
            List<Map<String, String>> customerUnitOptions = new List<Map<String, String>>();
            /*Set<Customer_Unit__c> customerUnitSet = new Set<Customer_Unit__c>();
            List<Debit_Memo__c> debitMemos = [SELECT Id, Invoice__r.Customer_Unit__r.Name, Invoice__r.Customer_Unit__c FROM Debit_Memo__c WHERE Debit_Memo_Type__c  Like '%Penalty%'  AND Invoice__r.Customer_Unit__c != null AND Invoice__r.Customer_Unit__r.Account__c = :accountId];
            for (Debit_Memo__c debitMemo : debitMemos) {
                if(debitMemo.Invoice__r?.Customer_Unit__c != null) {
                    customerUnitSet.add(debitMemo.Invoice__r?.Customer_Unit__c);
                }               
                    //customerUnitOptions.add(new Map<String, String>{'label' => debitMemo.Invoice__r.Customer_Unit__r.Name, 'value' => debitMemo.Invoice__r.Customer_Unit__c});
            }
            for(Customer_Unit__c objCU : customerUnitSet) {
                customerUnitOptions.add(new Map<String, String>{'label' => objCU.Name, 'value' => objCU.Id});
            }
            return customerUnitOptions;*/
            List<Customer_Unit__c> customerUnitList = [Select Id,Name from Customer_Unit__c Where 
                                                       Account__c =: accountId And Unit_Active__c = 'Yes'];
            for(Customer_Unit__c objCU : customerUnitList) {
                customerUnitOptions.add(new Map<String, String>{'label' => objCU.Name, 'value' => objCU.Id});
            }
            return customerUnitOptions;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Decimal getInvoiceAmountBalanceForCustomerUnit(Id customerUnitId){
        Decimal result = 0;
        try {
            List<Invoice__c> invoices = [SELECT Id, Penalty_Amount__c FROM Invoice__c WHERE Customer_Unit__c = :customerUnitId AND BalanceToPay__c > 0 AND Penalty_Amount__c != NULL];
            for(Invoice__c invItr : invoices){
                result += invItr.Penalty_Amount__c;
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static string savePenaltyWaiverRequests(List<Penaty_Waiver_Request__c> pwrs){
        try {
            insert pwrs;
            return 'success';
        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<Map<String, Object>> getPenaltyInvoices(Id customerUnitId){
        List<Map<String, Object>> result = new List<Map<String, Object>>();

        //List<Invoice__c> invoices = [SELECT Id, Name, Penalty_Amount__c, (SELECT Id, Debit_Amount_Number__c FROM Debit_Memos__r WHERE Debit_Memo_Type__c  Like '%Penalty%' AND waived_off__c = false) FROM Invoice__c WHERE Customer_Unit__c = :customerUnitId];
        List<Debit_Memo__c> debitMemoList = [SELECT Id, Name, Debit_Amount_Number__c,Invoice__c,Invoice__r.Name,
                                                    Debit_Memo_Category__c,Debit_Memo_Date__c,Debit_Memo_Type__c,Status__c,
                                                    Invoice__r.Invoice_Due_Date__c
                                            FROM Debit_Memo__c 
                                            WHERE Debit_Memo_Type__c  Like '%Penalty%' 
                                            AND waived_off__c = false 
                                            AND Customer_Unit__c = :customerUnitId
                                            AND cancelled__c = false
                                            Order By Invoice__c];
        /*for(Invoice__c itr : invoices){
            Boolean hasDebitMemo = false;
            Decimal sumPenaltyAmt = 0;
            for(Debit_Memo__c ditr : itr.Debit_Memos__r){
                hasDebitMemo = true;
                sumPenaltyAmt += ditr.Debit_Amount_Number__c != null ? ditr.Debit_Amount_Number__c : 0;
            }

            if(hasDebitMemo){
                result.add(new Map<String, Object>{
                    'isChecked' => false,
                    'Id' => itr.Id,
                    'InvoiceName' => itr.Name,
                    'penaltyAmount' => sumPenaltyAmt
                });
            }

        }*/
        for(Debit_Memo__c ditr : debitMemoList) {
                result.add(new Map<String, Object>{
                    'isChecked' => false,
                    'Id' => ditr.Id,
                    'invId' => ditr.Invoice__c,
                    'InvoiceName' => ditr.Invoice__r.Name,
                    'penaltyAmount' => ditr.Debit_Amount_Number__c,
                    'debitMemoName' => ditr.Name,
                    'debitMemoURL' => '/lightning/r/Debit_Memo__c/'+ditr.Id+'/view',
                    'invoiceURL' => '/lightning/r/Invoice__c/'+ ditr.Invoice__c+'/view',
                    'debitMemoCategory' => ditr.Debit_Memo_Category__c,
                    'debitMemoStatus' => ditr.Status__c,
                    'debitMemoDate' => ditr.Debit_Memo_Date__c,
                    'invoiceDueDate' => ditr.Invoice__r.Invoice_Due_Date__c
                });
        }
        return result;
        
    }

    @AuraEnabled
    public static void updateCaseOnDebitMemo(Id caseId,List<Id> debitMemoIdList) {
        List<Debit_Memo__c> debitMemoUpdateList = new List<Debit_Memo__c>();
        List<Debit_Memo__c> dmstoTagList = [
            SELECT Id,Name FROM Debit_Memo__c WHERE Id IN :debitMemoIdList
        ];
        String jsonBody = buildJson(dmstoTagList);
        Case objCase = new Case();
        objCase.Id = caseId;
        objCase.JSON_Data__c = jsonBody;
        update objCase;
        
        for(Id debitMemoId : debitMemoIdList) {
            debitMemoUpdateList.add(new Debit_Memo__c(Case__c = caseId,Id = debitMemoId));
        }
        update debitMemoUpdateList;
   }
   @InvocableMethod(label='Update Debit Memo' description='Update Debit Memos')
   public static void updateDebitMemos(List<Id> caseIdList) {
       List<Debit_Memo__c> actualDebitMemoList = new List<Debit_Memo__c>();
       List<Debit_Memo__c> proformaDebitMemoList = new List<Debit_Memo__c>();
       List<Debit_Memo__c> debitMemoList = [Select Id,Debit_Memo_Category__c  From Debit_Memo__c Where Case__c IN: caseIdList];
       for(Debit_Memo__c objDM : debitMemoList) {
           if(objDM.Debit_Memo_Category__c == 'Proforma') {
               objDM.waived_off__c = true;
               proformaDebitMemoList.add(objDM);
           }
           else {
               objDM.cancelled__c = true;
               objDM.Sync_Cancellation_To_Oracle__c = true;
               objDM.Cancellation_GL_Date__c= System.today();
               objDM.waived_off__c = true;  
               actualDebitMemoList.add(objDM);          
           }
       }
       if(!proformaDebitMemoList.isEmpty()) {
           update proformaDebitMemoList;
       }
       if(!actualDebitMemoList.isEmpty()) {
           List<Transaction__c> debitMemoTransactionList = UnapplyTransactions.getPositiveTransactionsForDMs(actualDebitMemoList);
           UnapplyTransactions.unapplyTransactions(debitMemoTransactionList );
           update actualDebitMemoList;
       }              
   }
   
    @AuraEnabled(cacheable=true)
    public static CaseDebitMemoWrapper getCaseDebitMemoData(Id caseId) {
        CaseDebitMemoWrapper wrapper = new CaseDebitMemoWrapper();

        // Fetch the Case to get the Customer Unit
        Case c = [
            SELECT Id, Existing_Customer_Unit__c, Penalty_Sub_Type__c
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];
        wrapper.customerUnitId = c.Existing_Customer_Unit__c;
        wrapper.penaltyReason  = c.Penalty_Sub_Type__c;

        // Fetch all Debit Memos for that Customer Unit (same logic as getPenaltyInvoices)
        List<Debit_Memo__c> allMemos = [
            SELECT Id, Name, Invoice__c,Invoice__r.Name, Debit_Amount_Number__c,Debit_Memo_Category__c,Status__c,Debit_Memo_Date__c,
            Invoice__r.Invoice_Due_Date__c
            FROM Debit_Memo__c
            WHERE Customer_Unit__c = :wrapper.customerUnitId
            AND Debit_Memo_Type__c  Like '%Penalty%' 
            AND waived_off__c = false 
            AND cancelled__c = false
            Order By Invoice__c
        ];

        // Fetch Debit Memos already tagged to this Case
        Set<Id> taggedIds = new Set<Id>();
        for (Debit_Memo__c dm : [
            SELECT Id FROM Debit_Memo__c WHERE Case__c = :caseId
        ]) {
            taggedIds.add(dm.Id);
        }

        List<DebitMemoRow> rows = new List<DebitMemoRow>();
        for (Debit_Memo__c dm : allMemos) {
            DebitMemoRow row    = new DebitMemoRow();
            row.Id              = dm.Id;
            row.debitMemoName   = dm.Name;
            row.InvoiceName     = dm.Invoice__r != null ? dm.Invoice__r.Name : '';
            row.penaltyAmount   = dm.Debit_Amount_Number__c;
            row.isChecked       = taggedIds.contains(dm.Id); // pre-select tagged ones
            row.invoiceURL = '/lightning/r/Invoice__c/'+ dm.Invoice__c+'/view';
            row.debitMemoURL = '/lightning/r/Debit_Memo__c/'+dm.Id+'/view';
            row.debitMemoCategory = dm.Debit_Memo_Category__c;
            row.debitMemoStatus = dm.Status__c;
            row.debitMemoDate = dm.Debit_Memo_Date__c;
            row.invoiceDueDate = dm.Invoice__r.Invoice_Due_Date__c;
            rows.add(row);
        }
        wrapper.invoices = rows;
        return wrapper;
    }

    @AuraEnabled
    public static void updateCaseDebitMemos(Id caseId, List<Id> selectedDebitMemoIds,Decimal penaltyAmount) {
        // Untag all previously tagged memos for this case
        List<Debit_Memo__c> existing = [
            SELECT Id FROM Debit_Memo__c WHERE Case__c = :caseId
        ];
        for (Debit_Memo__c dm : existing) {
            dm.Case__c = null;
        }
        update existing;
        // Tag newly selected memos
        if (selectedDebitMemoIds != null && !selectedDebitMemoIds.isEmpty()) {
            List<Debit_Memo__c> dmstoTagList = [
                SELECT Id,Name  FROM Debit_Memo__c WHERE Id IN :selectedDebitMemoIds
            ];
            String jsonBody = buildJson(dmstoTagList);         
            for (Debit_Memo__c dm : dmstoTagList) {
                dm.Case__c = caseId;
            }
            update dmstoTagList;
            
            List<Case> penaltyCase = [Select Id,Status from Case Where Id =:caseId Limit 1];
            Case objCase = new Case();
            objCase.Id = caseId;
            if(penaltyCase[0].Status == 'Pending With Accountant') {
               objCase.JSON_Data__c = jsonBody;
               objCase.Amount__c = penaltyAmount;
            }
            else if(penaltyCase[0].Status == 'Pending With Finance Manager') {
               objCase.JSON_Finance__c = jsonBody;
               objCase.Amount_Finance__c = penaltyAmount;
            }
            update objCase;
        }
    }
    
    @auraEnabled
    public static list<DocList> fetchCRMDocumentDetails(String penaltySubType) {
        List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c 
                                                               FROM CRM_Mandatory_Document__mdt where Support_Process__c='Penalty Waiver'
                                                               AND Penalty_Waiver_Type__c =:penaltySubType];
        System.debug('*****myMetadataRecords : ' +myMetadataRecords);
        list<DocList> lstDocList = new list<DocList>();
        for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
                    DocList tempDoc = new DocList();
                    tempDoc.docName = record.Document_Type__c;
                    tempDoc.required = record.Is_Required__c;
                    lstDocList.add(tempDoc);
        }
        return lstDocList;
    }
    
    @AuraEnabled
    public static String getCaseNumber(Id caseId) {
        return [SELECT CaseNumber FROM Case WHERE Id = :caseId LIMIT 1].CaseNumber;
    }
    
    public static String buildJson(List<Debit_Memo__c> selectedDebitMemoList) {
        List<Map<String, String>> debitMemoList = new List<Map<String, String>>();
    
        for (Debit_Memo__c dm : selectedDebitMemoList) {
            Map<String, String> debitMemoMap = new Map<String, String>();
            debitMemoMap.put('Id',   (String) dm.get('Id'));
            debitMemoMap.put('Name', (String) dm.get('Name'));
            debitMemoList.add(debitMemoMap);
        }
    
        return JSON.serialize(debitMemoList);
    }
    
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
    }

    public class CaseDebitMemoWrapper {
        @AuraEnabled public Id customerUnitId;
        @AuraEnabled public String penaltyReason;
        @AuraEnabled public List<DebitMemoRow> invoices;
    }

    public class DebitMemoRow {
        @AuraEnabled public Id Id;
        @AuraEnabled public String debitMemoName;
        @AuraEnabled public String InvoiceName;
        @AuraEnabled public Decimal penaltyAmount;
        @AuraEnabled public Boolean isChecked;
        @AuraEnabled public String invoiceURL;
        @AuraEnabled public String debitMemoURL;
        @AuraEnabled public String debitMemoCategory;
        @AuraEnabled public String debitMemoStatus;
        @AuraEnabled public Date debitMemoDate;
         @AuraEnabled public Date invoiceDueDate;
    }
}