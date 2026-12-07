//History Log
//version-2---> pruthvi--Email-to-case--> Bitrix: 23950
//version-3 --> pruthvi --case recordtype change based on the assigned queue --> Bitrix:26944
public class CaseTriggerHandler {
    List<Case> recordNewList = new List<Case>();
    List<Case> recordOldList = new List<Case>();
    Map<Id, Case> recordNewMap = new Map<Id, Case>();
    Map<Id, Case> recordOldMap = new Map<Id,Case>();
    Set<Id> recursiveIds = new Set<Id>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
   
    public CaseTriggerHandler(List<Case> newList, List<Case> oldList, Map<Id, Case> newMap, Map<Id, Case> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
   
    public void BeforeInsertEvent() {
      
        // List<case> complaintSrLst = new List<case>();
        // for(case cs: this.recordNewList){
           
        //     system.debug('cs.recordtype.name>>'+ cs.recordtype.name);
        //     system.debug('cs.SuppliedEmail>>'+ cs.SuppliedEmail);
           
        //     if( cs.SuppliedEmail!=null)
        //         complaintSrLst.add(cs);
        // }
        // system.debug('complaintSrLst>>'+ complaintSrLst);
        // if(complaintSrLst!=null){
        //     //CaseTriggerHelper.populateCustomerAccountOnCase(complaintSrLst);
        // }
        // system.debug('cse.AccountId>> done');          
       
        // populateAccountManagerOnCase();
        CaseTriggerHelper.applyMortgageCaseDefaults(recordNewList);//mortage-vamsi
        CaseTriggerHelper.calculateAmountFinanceOnResale(recordNewList);
        //CaseTriggerHelper.updatePaidPercentOnHandoverCase(recordNewList);
    }
   
    public void BeforeUpdateEvent() {
        System.debug('Inside Case Before Update');
        CaseTriggerHelper.handleOwnerChangeToUser(recordNewList, recordOldMap);//version-2
        CaseTriggerHelper.handleRecordTypeChangeOnQueueMove(recordNewList, recordOldMap);//version-3
        Id refundRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND Name = 'Refund' LIMIT 1].Id;
        for(Case caseRec : recordNewList){
            if (caseRec.RecordTypeId == refundRecordTypeId && caseRec.Sync_to_Oracle__c == true) {
                System.debug('Sync to oracle ' + caseRec.Sync_to_Oracle__c);
            }
        }
        
        CaseTriggerHelper.calculateAmountFinanceOnResale(recordNewList);
        CaseTriggerHelper.updateTargetCustomerUnitOnCase(recordNewList, recordOldMap);
    }
   
    public void BeforeDeleteEvent() {
    }
   
    public void AfterInsertEvent() {
        CaseTriggerHelper.assignCustomer(recordNewMap);
        CaseTriggerHelper.resolveMortgageCaseAssociations(recordNewMap);//mortage vamsi
        EmailCaseCustomerResolver.resolve(recordNewList);//version-2
        EmailCaseAssignmentHandler.handle(recordNewList, null);//version-3
        CaseTriggerHelper.stampOriginalRecordType(recordNewList); // v2 Pruthvi — Bitrix-30426 
        // sendHighAmountCaseEmails(recordNewMap , null);
        updateRefundFTReceipts();
        // CaseTriggerHelper.generateFutureInstallmentsAndOtherCharges(recordNewList);
        //CaseTriggerHelper.createOtherChargesOnCustomerUnit(recordNewList);
    }
   
    public void AfterUpdateEvent() {
        CaseTriggerHelper.handlePopCaseClosure(recordNewMap.values(),recordOldMap);
        CaseTriggerHelper.generateBooking(recordNewMap, recordOldMap);
        System.debug('Oracle Sycn called');
        //CaseTriggerHelper.syncToOracle(recordNewMap, recordOldMap); //Commented by Komal S
        BookingCreatorService.generateAssignmentSalesBookingAndCustomerUnit(recordNewMap, recordOldMap);
        EmailCaseAssignmentHandler.handle(recordNewList, recordOldMap);//version-2
        EmailCaseAssignmentHandler.handleAfterManualCustomerUnitAssignment(recordNewList, recordOldMap);//version-2
        // sendHighAmountCaseEmails(recordNewMap , recordOldMap);
        updateRefundFTReceipts();

        CaseTriggerHelper.processFTCaseClosure(recordNewList, recordOldMap); // Added by Akshay
        CaseTriggerHelper.updateAMLCaseStatusOnReceipt(recordNewList, recordOldMap);
    }
   
    public void AfterDeleteEvent(){
    }
   
    public void AfterUndeleteEvent(){
    }

    public void populateAccountManagerOnCase(){
        Set<Id> accountIdSet = new Set<Id>();
        for(Case cse : recordNewList){
            accountIdSet.add(cse.AccountId);
        }
        Map<Id, Account> accountMap = new Map<Id, Account>([SELECT Id, Primary_Account_Manager__c FROM Account WHERE Id IN :accountIdSet]);
        for(Case cse : recordNewList){
            if(accountMap.get(cse.AccountId) != NULL){
                cse.Account_Manager__c = accountMap.get(cse.AccountId).Primary_Account_Manager__c;
            }
        }
    }
    
    // public static void sendHighAmountCaseEmails(Map<Id, Case> newCases , Map<Id, Case> oldMap) {
    //     try{
    //         List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
    //         Id popRecordType = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId();
    //         List<id> caseId = new List<Id>();
    //         for (Case c : newCases.values()) {

    //                 if(c.RecordTypeId == popRecordType){
    //                     caseId.add(c.Id);
    //                 }
    //         }

    //         Map<Id, case> caseMap = new Map<Id, case>(
    //             [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__r.Name,Existing_Customer_Unit__r.Name,Existing_Customer_Unit__r.Sales_Booking__r.Sales_Executive_1__r.Name,CreatedBy.Name,Existing_Customer_Unit__r.Sales_Booking__r.Sales_Executive_2__r.Name,Existing_Customer_Unit__r.Sales_Booking__r.Sales_Manager__r.Name FROM case WHERE id in: caseId ]
    //         );
           
    //         for (Case c : newCases.values()) {

    //                 if(c.RecordTypeId == popRecordType){
    //                     Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

    //                     email.setSubject('Crypto POP SR received '+ c.CaseNumber +' '+ caseMap.get(c.Id).Existing_Customer_Unit__r.Sales_Booking__r.name);
    //                     email.setPlainTextBody('USDT ' +  c.USDT_Amount__c +' @ ' + c.USDT_Rate__c + ' = AED '+ c.Amount__c +'\n\n'+c.Date_of_Transfer__c+' for '+caseMap.get(c.Id)?.Existing_Customer_Unit__r?.Name +'\n\n Shared by '+caseMap.get(c.Id)?.CreatedBy.Name+', '+caseMap.get(c.Id)?.Existing_Customer_Unit__r?.Sales_Booking__r?.Sales_Executive_1__r?.Name+' '+caseMap.get(c.Id)?.Existing_Customer_Unit__r?.Sales_Booking__r?.Sales_Executive_2__r?.Name+'\n\n '+caseMap.get(c.Id)?.Existing_Customer_Unit__r?.Sales_Booking__r?.Sales_Manager__r?.Name);
                       
    //                     if (
    //                         (oldMap != null && c.Amount__c != null && c.Amount__c > 25000 && oldMap.get(c.id).Amount__c != c.Amount__c) ||
    //                         (oldMap == null && c.Amount__c != null && c.Amount__c > 25000)) {
    //                             email.setToAddresses(new String[] { Label.CEO_Email });
    //                             emailsToSend.add(email);
    //                     }
    //                     else if(
    //                     (oldMap != null && c.Amount__c != null && c.Amount__c <= 25000 && oldMap.get(c.id).Amount__c != c.Amount__c)
    //                     || (oldMap == null && c.Amount__c != null && c.Amount__c <= 25000)
    //                     ){
    //                         email.setToAddresses(new String[] { Label.Crypto_Finance_Email });
    //                         emailsToSend.add(email);
    //                     }
                       
    //                 }
    //             }
   
    //         if (!emailsToSend.isEmpty()) {
    //             Messaging.sendEmail(emailsToSend);
    //         }
    //     }
    //     catch (Exception e) {
    //             System.debug('Error sending mail: ' + e.getMessage());
    //         }
    // }
    public void updateRefundFTReceipts() {
        Set<Id> recTypeIds = new Set<Id>();
        Id refundRecId;
        for (RecordType rt : [
            SELECT Id,DeveloperName
            FROM RecordType
            WHERE DeveloperName IN ('Refund','Fund_Transfer','Receipt_Multi_Allocation') AND SObjectType = 'Case'
        ]) {
            recTypeIds.add(rt.Id);
            if(rt.DeveloperName == 'Refund'){
                refundRecId = rt.Id;
            }
        }

        // Holds all Receipt Ids collected from relevant Cases
        Set<Id> receiptIds = new Set<Id>();
        Set<Id> creditMemoIds = new Set<Id>();
        Map<Id, Id> caseAccountIdLst = new Map<id,id>();
        // Extract valid receipts from cases
        for (Case cs : recordNewList) {
            
            system.debug('cs.JSON_Data__c>>'+cs.JSON_Data__c);
            
            if (recTypeIds.contains(cs.RecordTypeId) && !recursiveIds.contains(cs.Id)) {
                recursiveIds.add(cs.Id);
                if (isInsert) {
                    if(getReceiptIdsFromCase(cs)!=null && getReceiptIdsFromCase(cs).size()>0)
                        receiptIds.addAll(getReceiptIdsFromCase(cs));
                    if(getCreditMemoIdsFromCase(cs)!=null && getCreditMemoIdsFromCase(cs).size()>0)
                        creditMemoIds.addAll(getCreditMemoIdsFromCase(cs));
                } else if (isUpdate && (cs.Status == 'Closed' || cs.Status == 'Rejected') && recordOldMap.containsKey(cs.Id) && cs.Status != recordOldMap.get(cs.Id).Status) {
                    if(getReceiptIdsFromCase(cs)!=null && getReceiptIdsFromCase(cs).size()>0)
                        receiptIds.addAll(getReceiptIdsFromCase(cs));
                    if(getCreditMemoIdsFromCase(cs)!=null && getCreditMemoIdsFromCase(cs).size()>0)
                        creditMemoIds.addAll(getCreditMemoIdsFromCase(cs));
                } /*else if(isUpdate && cs.Status == 'Closed' && recordOldMap.containsKey(cs.Id)
                            && cs.Sync_AP_Invoive_to_Oracle__c != recordOldMap.get(cs.Id).Sync_AP_Invoive_to_Oracle__c
                            && cs.Sync_AP_Invoive_to_Oracle__c == true && cs.Oracle_Invoice_Id__c == null && cs.RecordTypeId == refundRecId){
                    caseAccountIdLst.put(cs.Id, cs.AccountId);
                }*///Commented by komal S
            }
        }
        /*if(!caseAccountIdLst.keySet().isEmpty()){
            syncAPInvoiceToOracle(caseAccountIdLst);
        }*///Commented by komal S

        if (receiptIds.isEmpty() && creditMemoIds.isEmpty()) {
            return;
        }
        Map<Id,Receipt__c> receiptMap = new Map<Id,Receipt__c>([SELECT Id, Requested_Refund_Amount__c FROM Receipt__c WHERE Id IN: receiptIds]);
        Map<Id,Credit_Memo__c> creditmemoMap = new Map<Id,Credit_Memo__c>([SELECT Id, Requested_Hold_Amount__c FROM Credit_Memo__c WHERE Id IN: creditMemoIds]);
        List<Receipt__c> receiptList = new List<Receipt__c>();
        List<Credit_Memo__c> CreditMemoList = new List<Credit_Memo__c>();
        /*if (isInsert) {
            for (Id recId : receiptIds) {
                receiptMap.put(recId,new Receipt__c(Id = recId, Has_Open_Cases__c = true));
            }
            for (Id cmId : creditMemoIds) {
                creditmemoMap.put(cmId,new Credit_Memo__c(Id = cmId, Has_Open_Cases__c = true));
            }
            
        } */       
        if (isUpdate || isInsert) {
            Set<Id> receiptsWithOpenCases = new Set<Id>();
            Set<Id> creditMemosWithOpenCases = new Set<Id>();
            // List<Case_Unit__c> cuList = new List<Case_Unit__c>();
            List<Case_Unit__c> cuList = [SELECT Receipt__c, Receipt__r.Requested_Refund_Amount__c,Amount__c, Case__r.Status, Case__c,
                                        Credit_Memo__r.Requested_Hold_Amount__c, Credit_Memo__c FROM Case_Unit__c
                                        WHERE (Receipt__c IN :receiptIds OR Credit_Memo__c IN: creditMemoIds) AND Case__r.Status != null ]; //AND Case__r.Status NOT IN ('Closed', 'Rejected')
            for (Case_Unit__c cu : cuList) {
                if(cu.Case__r.Status != 'Closed' && cu.Case__r.Status != 'Rejected') {
                    if(cu.Receipt__c != null) {
                        receiptsWithOpenCases.add(cu.Receipt__c);
                    } if (cu.Credit_Memo__c != null){
                        creditMemosWithOpenCases.add(cu.Credit_Memo__c);
                    }
                }
            }
             for (Case_Unit__c cu2 : cuList){
                if(recordNewMap.containsKey(cu2.Case__c)) {
                    if(cu2.Receipt__c != null && receiptMap.containsKey(cu2.Receipt__c)){
                        Decimal receiptReqAmount = receiptMap.get(cu2.Receipt__c).Requested_Refund_Amount__c;
                        Receipt__c rc = new Receipt__c();
                        rc.Id = cu2.Receipt__c;
                        if(receiptReqAmount != null && receiptReqAmount >= cu2.Amount__c){
                            rc.Requested_Refund_Amount__c = receiptReqAmount - cu2.Amount__c;
                        }
                        rc.Has_Open_Cases__c = receiptsWithOpenCases.contains(cu2.Receipt__c);
                        receiptMap.put(rc.Id,rc);
                    }
                    if(cu2.Credit_Memo__c != null && creditmemoMap.containsKey(cu2.Credit_Memo__c)){
                        Decimal creditMemoReqAmount = creditmemoMap.get(cu2.Credit_Memo__c).Requested_Hold_Amount__c;
                        Credit_Memo__c cm = new Credit_Memo__c();
                        cm.Id = cu2.Credit_Memo__c;
                        if(creditMemoReqAmount != null){
                            cm.Requested_Hold_Amount__c = creditMemoReqAmount - cu2.Amount__c;
                        }
                        cm.Has_Open_Cases__c = creditMemosWithOpenCases.contains(cu2.Credit_Memo__c);
                        creditmemoMap.put(cm.Id,cm);
                    }
                }
             }
        }
       
       if (!receiptMap.isEmpty()) {
           update receiptMap.values();
        }
        if (!creditmemoMap.isEmpty()) {
            update creditmemoMap.values();
        }
    }

    public Set<Id> getReceiptIdsFromCase(Case cs) {
        Set<Id> ids = new Set<Id>();
       
        if (!String.isBlank(cs.JSON_Data__c)) {
            List<Object> rawList = (List<Object>) JSON.deserializeUntyped(cs.JSON_Data__c);
            for (Object obj : rawList) {
                Map<String, Object> entry = (Map<String, Object>) obj;
                if (entry.containsKey('Id')) {
                    ids.add((Id) entry.get('Id'));
                }
            }
        } else if (cs.Receipt__c != null) {
            ids.add(cs.Receipt__c);
        }
       system.debug('REC ids>> '+ids);
        return ids;
    }
    
     public Set<Id> getCreditMemoIdsFromCase(Case cs) {
        Set<Id> ids = new Set<Id>();
       
        if (!String.isBlank(cs.JSON_Data__c)) {
            List<Object> rawList = (List<Object>) JSON.deserializeUntyped(cs.JSON_Data__c);
            for (Object obj : rawList) {
                Map<String, Object> entry = (Map<String, Object>) obj;
                if (entry.containsKey('CreditMemoId')) {
                    ids.add((Id) entry.get('CreditMemoId'));
                }
            }
        } 
       
       system.debug('cm ids>> '+ids);
        return ids;
    }
    
    /*public void syncAPInvoiceToOracle(Map<Id, Id> caseAccountIdLst) {
        if(!caseAccountIdLst.keySet().isEmpty()){
            ID jobID = System.enqueueJob(new APCommissionHandler(CaseAccountIdLst,'Account'));
            // InvoiceCreationOutbound.APInvoiceCalloutFromSRdetails(caseIds);
        }
    }*/ //Commented by komal S
    
}