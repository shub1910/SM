/*
Class Name: TaskTriggerHandler
Class Description: Handler Class for task Trigger
Author: Karishma
Created Date: 06/12/2023
*/
public without sharing class TaskTriggerHandler {
    List<Task> recordNewList = new List<Task>();
    List<Task> recordOldList = new List<Task>();
    Map<Id, Task> recordNewMap = new Map<Id, Task>();
    Map<Id, Task> recordOldMap = new Map<Id,Task>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    private static final List<String> excludedOtherChargesList = (AppSetting__mdt.getInstance('Excluded_Other_Charges').Long_Text_Area_Value__c).split(',');
    
    public TaskTriggerHandler(){
        
    }
    
    public TaskTriggerHandler(List<Task> newList, List<Task> oldList, Map<Id, Task> newMap, Map<Id, Task> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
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
        processGenesysTasks(recordNewList);
    }
    
    public void BeforeUpdateEvent() {
        validatiosOnCaseRelatedTaskClosure2();
        assignmentNOCHandler.beforeUpdate(recordNewList, recordOldList, recordOldMap);
        checkIfCreateInvoiceFromCaseClicked();
        validateTaskOwnerRefund(recordNewList, recordOldMap); 
        validateFundTransferTaskClosure(); // Added by Akshay 
        DewaBillValidationHandler.validateOnTaskCompletion(recordNewList, recordOldMap); 
    }
    
    public void BeforeDeleteEvent() {
        enforceDeleteRestriction();
    }
    
    public void AfterInsertEvent() {
        
        Set<Id> caseIds = new Set<Id>();
        for (Task t : recordNewList) {
            if (
                t.WhatId != null &&
                String.valueOf(t.WhatId.getSObjectType()) == 'Case' &&
                t.Subject != null &&
                t.Subject.startsWith('Call Customers & Book Appointment')
            ) {
                caseIds.add(t.WhatId);
            }
        }
        if (!caseIds.isEmpty()) {
            Database.executeBatch( new GenerateHandoverChargesDocBatch(caseIds),10);
        }
        
        Set<Id> taskIds = new Set<Id>();
        for (Task t : recordNewList) {
            taskIds.add(t.Id);
        }
        deleteWhatsAppTasks(taskIds);
    }
    
    public void AfterUpdateEvent() {
        createInvoiceForNOCAndTitleDeedCharges();
        updateCaseStatusOnTaskClosure2();
        CreateCreditMemosFromCases(); //creating credit memos from cases - amar mishra
        createInvoiceAndInvoiceItemsAfterDownPaymentCollection();
        setTokenAcknowledgementOnNewBooking(); // Added by Akshay — set Token_Acknowledgement__c = true on new SB when KYC task completes
        createPreviousTask(); //New Addition for reopen previous task - Abhay Gupta
        sendTaskRejectedNotification();// NEW Addition for Bell Notifications - Ikram Khan
        stampOnboardingApproversOnReviewTaskCompletion(); // Gowtham
    }

     /*
     * When a "Review Agent Details Update" / "Review Bank Details Update" task is
     * moved to Completed, stamp the linked ADU/BDU Agency_Onboarding__c record with
     * the user who completed the task and the completion date:
     *   - Agent Details review  -> ADU_APPROVED_BY__c / ADU_APPROVED_DATE__c
     *   - Bank  Details review  -> BDU_APPROVED_BY__c / BDU_APPROVED_DATE__c
     */
    public void stampOnboardingApproversOnReviewTaskCompletion() {

    if (recordNewList == null || recordNewList.isEmpty()) {
        return;
    }

    Map<Id, Agency_Onboarding__c> onboardingUpdates = new Map<Id, Agency_Onboarding__c>();
    Id currentUserId = UserInfo.getUserId();
    Date today = Date.today();

    for (Task t : recordNewList) {

        if (t.WhatId == null || String.isBlank(t.Subject)) {
            continue;
        }

        if (t.WhatId.getSObjectType() != Agency_Onboarding__c.SObjectType) {
            continue;
        }

        Task oldTask = (recordOldMap != null) ? recordOldMap.get(t.Id) : null;

        if (t.Status != 'Completed' ||
            (oldTask != null && oldTask.Status == 'Completed')) {
            continue;
        }

        Agency_Onboarding__c ao = onboardingUpdates.get(t.WhatId);

        if (ao == null) {
            ao = new Agency_Onboarding__c(Id = t.WhatId);
            onboardingUpdates.put(t.WhatId, ao);
        }

        if (t.Subject == 'Review Agent Details Update') {
            ao.ADU_APPROVED_BY__c = currentUserId;
            ao.ADU_APPROVED_DATE__c = today;
        }
        else if (t.Subject == 'Review Bank Details Update') {
            ao.BDU_APPROVED_BY__c = currentUserId;
            ao.BDU_APPROVED_DATE__c = today;
        }
    }

    if (!onboardingUpdates.isEmpty()) {
        update onboardingUpdates.values();
    }
}
    
    public void processGenesysTasks(List<Task> tasks) {
        Id genesysRecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Genesys').getRecordTypeId();
        Set<Id> callingListIds = new Set<Id>();
        
        for (Task task : tasks) {
            if (task.Source__c == 'Genesys') {
                task.RecordTypeId = genesysRecordTypeId;
                
                if (task.WhatId != null && task.Queue_Name__c != null
                    && (task.Queue_Name__c.containsIgnoreCase('Robo') || task.Queue_Name__c.containsIgnoreCase('Preview'))
                    && task.WhatId.getSObjectType() == Calling_List__c.SObjectType) {
                        callingListIds.add(task.WhatId);
                    }
            }
            if (task.Call_Start_Date_Time__c != null) {
                //task.Call_Start_Date_Time__c = convertToGST(task.Call_Start_Date_Time__c);
            }
        }
        
        if (callingListIds.isEmpty()) return;
        
        Map<Id, Calling_List__c> parentMap = new Map<Id, Calling_List__c>(
            [SELECT Id, OwnerId FROM Calling_List__c WHERE Id IN :callingListIds]
        );
        
        Set<String> eligibleDispositions = getTaskCallDispositionValues();
        
        for (Task t : tasks) {
            if (t.WhatId == null || !parentMap.containsKey(t.WhatId) || t.Queue_Name__c == null) {
                continue;
            }
            
            Boolean isRobo    = t.Queue_Name__c.containsIgnoreCase('Robo');
            Boolean isPreview = t.Queue_Name__c.containsIgnoreCase('Preview');
            
            if (isRobo) {
                Boolean isEligibleDisposition = t.Call_Disposition__c != null
                    && eligibleDispositions.contains(t.Call_Disposition__c);
                Boolean isOpen = t.Status == 'Open';
                
                if (isEligibleDisposition && isOpen) {
                    t.OwnerId = parentMap.get(t.WhatId).OwnerId;
                } else {
                    t.Status = 'Completed';
                }
            } else if (isPreview) {
                t.OwnerId = parentMap.get(t.WhatId).OwnerId;
            }
        }
    }
    
    public void deleteWhatsAppTasks(Set<Id> taskIds) {
        List<Task> tasksToDelete = [SELECT Id
                                    FROM Task
                                    WHERE Id IN :taskIds
                                    AND Subject LIKE 'WhatsApp%'];
        
        if (!tasksToDelete.isEmpty()) {
            delete tasksToDelete;
        }
    }
    
    private static Set<String> getTaskCallDispositionValues() {
        Set<String> values = new Set<String>();
        
        List<AppSetting__mdt> settings = [SELECT Long_Text_Area_Value__c
                                          FROM AppSetting__mdt
                                          WHERE DeveloperName = 'Task_Call_Disposition'
                                          LIMIT 1];
        
        if (settings.isEmpty() || String.isBlank(settings[0].Long_Text_Area_Value__c)) {
            return values;
        }
        
        for (String value : settings[0].Long_Text_Area_Value__c.split(',')) {
            if (String.isNotBlank(value)) {
                values.add(value.trim());
            }
        }
        
        return values;
    }
    
    public void createPreviousTask() {
        String NMI = 'Need More Information';
        List<String> taskNamesToConsider = new List<String>{'Generate FGR', 'FGR Sales Admin HOD Approval', 'FGR Finance Approval'};
            List<Task> validTasks = new List<Task>();
        
        for (Task t : this.recordNewList) {
            Task oldTask = this.recordOldMap.get(t.Id);
            if (t.Status == NMI && oldTask.Status != NMI && String.isNotBlank(t.Subject)/* && !t.Subject.startsWithIgnoreCase('NMI:')*/) {
                validTasks.add(t);
            }
        }
        
        if (validTasks.isEmpty()) {
            return;
        }
        
        Map<String, Id> queueNameToId = new Map<String, Id>();
        List<String> queueNames = System.Label.FGR_Agreement_Queues.split(';');
        for (Group g : [SELECT Id, Name FROM Group WHERE Type = 'Queue' AND Name IN:queueNames]) {
            queueNameToId.put(g.Name, g.Id);
        }
        
        Map<String, Id> taskNameToQueueId = new Map<String, Id>{
            'Generate FGR'                 => queueNameToId.get('FGR Sales Admin Queue'),
                'FGR Sales Admin HOD Approval' => queueNameToId.get('Sales Admin HOD Queue'),
                'FGR Finance Approval'         => queueNameToId.get('FGR Finance Queue')
                };
                    
                    Map<String, String> previousTaskStatusMap = new Map<String, String>{
                        'Generate FGR'                 => 'Submitted',
                            'FGR Sales Admin HOD Approval' => 'FGR Generated',
                            'FGR Finance Approval'         => 'FGR Sales Admin HOD Approved'
                            };
                                
                                Map<String, String> previousTaskMap = new Map<String, String>{
                                    'FGR Sales Admin HOD Approval' => 'Generate FGR',
                                        'FGR Finance Approval'         => 'FGR Sales Admin HOD Approval',
                                        'Send FGR Agreement'           => 'FGR Finance Approval',
                                        'Sales admin to validate the bank details' => 'PC input information- to confirm bank details with attached client'
                                        };
                                            
                                            List<Task> tasksToInsert = new List<Task>();
        List<Fixed_Guaranteed_Returns__c> FGRsToBeUpdated = new List<Fixed_Guaranteed_Returns__c>();
        
        Map<Id, Task> tasksMap = new Map<Id, Task>([SELECT 
                                                    Id, Subject, Status, WhatId, 
                                                    Fixed_Guaranteed_Returns__r.Sales_Booking__r.Sales_Executive_1__c,
                                                    Fixed_Guaranteed_Returns__r.Sales_Booking__r.Sales_Executive_1__r.IsActive,
                                                    Fixed_Guaranteed_Returns__r.Sales_Booking__r.Sales_Manager__c,
                                                    Fixed_Guaranteed_Returns__r.Sales_Booking__r.Sales_Manager__r.IsActive,
                                                    Fixed_Guaranteed_Returns__r.Sales_Booking__r.Head_Of_Sales__c,
                                                    Fixed_Guaranteed_Returns__r.Sales_Booking__r.Head_Of_Sales__r.IsActive
                                                    FROM Task 
                                                    WHERE Id IN:this.recordNewMap.keySet()]);
        
        for (Task t : validTasks) {
            String baseName = t.Subject.startsWithIgnoreCase('NMI:') ? t.Subject.substringAfter('NMI:').substringBefore(' : ').trim() : t.Subject.substringBefore(' : ').trim();
            String recordIdentifier = t.Subject.substringAfter(' : ').trim();
            
            if (baseName == 'Sales admin to validate the bank details') {
                Id ownerId = UserInfo.getUserId();
                Task taskRec = tasksMap.get(t.Id);
                
                if (taskRec.Fixed_Guaranteed_Returns__r != null) {
                    Sales_Booking__c sb = taskRec.Fixed_Guaranteed_Returns__r.Sales_Booking__r;
                    
                    if (sb != null) {
                        
                        if (sb.Sales_Executive_1__c != null && sb.Sales_Executive_1__r.IsActive) {
                            ownerId = sb.Sales_Executive_1__c;
                        } 
                        else if (sb.Sales_Manager__c != null && sb.Sales_Manager__r.IsActive) {
                            ownerId = sb.Sales_Manager__c;
                        } 
                        else if (sb.Head_Of_Sales__c != null && sb.Head_Of_Sales__r.IsActive) {
                            ownerId = sb.Head_Of_Sales__c;
                        }
                    }
                }
                
                tasksToInsert.add(new Task(
                    Subject = 'NMI: PC input information- to confirm bank details with attached client',
                    Status = 'Open',
                    WhatId = t.WhatId,
                    Priority = t.Priority,
                    NMI_Comments__c = t.NMI_Comments__c,
                    Task_Type__c = 'FGR',
                    OwnerId = ownerId,
                    Fixed_Guaranteed_Returns__c = t.Fixed_Guaranteed_Returns__c,
                    Case__c = t.Case__c,
                    RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByName().get('FGR').getRecordTypeId()
                ));
                
                continue;
            }
            
            if (previousTaskMap.containsKey(baseName) && String.isNotBlank(recordIdentifier)) {
                String previousTaskName = previousTaskMap.get(baseName);
                String newStatus = previousTaskStatusMap.containsKey(previousTaskName) ? previousTaskStatusMap.get(previousTaskName) : 'Open';
                
                tasksToInsert.add(new Task(
                    Subject = 'NMI: ' + previousTaskName + ' : ' + recordIdentifier,
                    Status = 'Open',
                    WhatId = t.WhatId,
                    Priority = t.Priority,
                    NMI_Comments__c = t.NMI_Comments__c,
                    Task_Type__c = 'FGR',
                    OwnerId = taskNameToQueueId.get(previousTaskName),
                    RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByName().get('FGR').getRecordTypeId()
                ));
                
                FGRsToBeUpdated.add(new Fixed_Guaranteed_Returns__c(Id = t.WhatId, Status__c = newStatus));
            }
        }
        
        if (!tasksToInsert.isEmpty()) {
            insert tasksToInsert;
        }
        
        if (!FGRsToBeUpdated.isEmpty()) {
            update FGRsToBeUpdated;
        }
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
    
    //method to prevent deletion of task from non system admin users - amar mishra
    private void enforceDeleteRestriction() {
        String currentProfileName = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;
        
        if (currentProfileName != 'System Administrator') {
            for (Task objTask : recordOldList) {
                objTask.addError('You dont have delete privileges');
            }
        }
    }
    public void validatiosOnCaseRelatedTaskClosure2(){
        Set<Id> caseIdSet = new Set<Id>();
        Set<Id> caseIdListForKYCVerificationTaskClosure = new Set<Id>();
        Set<Id> caseIdListForGenerateNOCTaskClosure = new Set<Id>();
        Set<Id> caseIdListForGenerateSPATaskClosure = new Set<Id>();
        Set<Id> caseIdListForNocTitleDeedTaskClosure = new Set<Id>();
        Set<Id> caseIdListForLetterOfUndertakingTaskClosure = new Set<Id>();
        Set<Id> caseIdListForNOCEligibilityAndPaymentVerifications = new Set<Id>();
        Set<Id> caseIdListforProformaInvoices = new Set<Id>();
        Set<Id> caseIdListforCollectOldSPA = new Set<Id>();
        set<Id> caseIdListforCollectDocumentsAndPDCs = new Set<Id>();
        Set<Id> caseIdListforAccountClearenceFromOldBuyer = new Set<Id>();
        Set<Id> caseIdListForResaleNOCTaskClosure = new Set<Id>();//added by suresh
        Map<Id,String> caseIdForAccountClearenceFromOldBuyerMessageMap = new Map<Id,String>();
        Map<Id,String> caseIdForCollectDocumentsAndPDCsMessageMap = new Map<Id,String>();
        Map<Id,List<ContentDocumentLink>> caseToNOCDocumentMap = new Map<Id,List<ContentDocumentLink>>();
        Map<Id,List<ContentDocumentLink>> caseToOldSPADocumentMap = new Map<Id,List<ContentDocumentLink>>();
        Map<Id,String> caseIdToNOCEligibilityAndPaymentVerificationsMessageMap = new Map<Id,String>();
        Map<Id,String> caseIdForProformaInvoicesMessageMap = new Map<Id,String>();
        Map<Id,Case> caseMap = new Map<Id,Case>();
        Map<Id,String> caseIdToKycVerificationMessageMap = new Map<Id,String>();
        Map<Id,String> caseIdToForNocTitleDeedMap = new Map<Id,String>();
        Map<Id,String> caseIdToBuyerExpiryMessageMap = new Map<Id,String>();//added by suresh
        for(task tsk : recordNewList){
            
            if(
                tsk.Subject != null &&
                tsk.WhatId != null &&
                String.valueOf(tsk.WhatId.getSObjectType()) == 'Case' &&
                tsk.Status == 'Completed' &&
                recordOldMap.get(tsk.Id).Status != 'Completed'
            ){
                
                caseIdSet.add(tsk.WhatId);
                
                // Assignment Validation
                if(tsk.Task_Type__c == 'Assignment' && tsk.Subject.startsWith('Upload Transfer Certificate'))
                {
                    caseIdListForResaleNOCTaskClosure.add(tsk.WhatId);
                }
                
                else if(tsk.Task_Type__c == 'Lost SPA'){
                    if(tsk.Subject.startsWith('Verify KYC Details for Buyer')){
                        caseIdListForKYCVerificationTaskClosure.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Generate SPA :')){
                        caseIdListForGenerateSPATaskClosure.add(tsk.WhatId);
                    }  else if(tsk.Subject.startsWith('Generate NOC :')){
                        caseIdListForGenerateNOCTaskClosure.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Generate Letter of Undertaking :')){
                        caseIdListForLetterOfUndertakingTaskClosure.add(tsk.WhatId);
                    }  else if((tsk.Subject.startsWith('Generate NOC for Title Deed')) || (tsk.Subject.contains('Verify Old Invoices & Create New Invoices'))){
                        caseIdListForNocTitleDeedTaskClosure.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Check NOC Eligibility & Payment Verifications')){
                        caseIdListForNOCEligibilityAndPaymentVerifications.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Cancel Pending Invoices & Return/Discard PDCs for Old Buyer')){
                        caseIdListforProformaInvoices.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Account Clearance for the Old Buyer')){
                        caseIdListforAccountClearenceFromOldBuyer.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Collect the Old SPA and Issue NOC')){
                        caseIdListforCollectOldSPA.add(tsk.WhatId);
                    } else if(tsk.Subject.startsWith('Collect Documents and PDCs')){
                        caseIdListforCollectDocumentsAndPDCs.add(tsk.WhatId);
                    }
                } else if(tsk.Status == 'Rejected' && recordOldMap.get(tsk.Id).Status != 'Rejected'){
                    
                }
            }
        }
        
        if(caseIdSet != null && caseIdSet.size() > 0){
            if(caseIdListForResaleNOCTaskClosure.size() > 0){
                caseIdToBuyerExpiryMessageMap = validateBuyerDocumentExpiry(caseIdListForResaleNOCTaskClosure);
            }
            if(caseIdListForKYCVerificationTaskClosure != null && caseIdListForKYCVerificationTaskClosure.size() > 0){
                caseIdToKycVerificationMessageMap = isKYCVerified(caseIdListForKYCVerificationTaskClosure);
            }
            if(caseIdListForGenerateSPATaskClosure != null && caseIdListForGenerateSPATaskClosure.size() > 0){
                //caseToSPADocumentMap = getAssociatedDocuments(caseIdListForGenerateSPATaskClosure, 'Generated SPA');
                caseMap = new Map<Id,Case>([SELECT Id, CaseNumber, Is_SPA_Generated__c,Is_NOC_Generated__c,Letter_of_Undertaking__c FROM Case WHERE Id IN :caseIdListForGenerateSPATaskClosure]);
            }
            
            if(caseIdListForGenerateNOCTaskClosure != null && caseIdListForGenerateNOCTaskClosure.size() > 0){
                //caseToNOCDocumentMap = getAssociatedDocuments(caseIdListForGenerateNOCTaskClosure, 'Generated NOC');
                caseMap = new Map<Id,Case>([SELECT Id, CaseNumber,Is_SPA_Generated__c,Letter_of_Undertaking__c, Is_NOC_Generated__c FROM Case WHERE Id IN :caseIdListForGenerateNOCTaskClosure]);
            }
            // if(caseIdListForNocTitleDeedTaskClosure != null && caseIdListForNocTitleDeedTaskClosure.size() > 0){
            //     // caseIdToForNocTitleDeedMap = validateInvoiceItems(caseIdListForNocTitleDeedTaskClosure);
            // }
            if(caseIdListForLetterOfUndertakingTaskClosure != null && caseIdListForLetterOfUndertakingTaskClosure.size() > 0){
                caseMap = new Map<Id,Case>([SELECT Id, CaseNumber,Is_SPA_Generated__c, Is_NOC_Generated__c, Letter_of_Undertaking__c FROM Case WHERE Id IN :caseIdListForLetterOfUndertakingTaskClosure]);
            }
            if(caseIdListForNOCEligibilityAndPaymentVerifications != null && caseIdListForNOCEligibilityAndPaymentVerifications.size() > 0){
                caseIdToNOCEligibilityAndPaymentVerificationsMessageMap = isEligibleAndOpenActualInvoices(caseIdListForNOCEligibilityAndPaymentVerifications);
            }
            if(caseIdListforProformaInvoices != null && caseIdListforProformaInvoices.size() > 0){
                caseIdForProformaInvoicesMessageMap = validateProformaInvoices(caseIdListforProformaInvoices);
            }
            if(caseIdListforAccountClearenceFromOldBuyer != null && caseIdListforAccountClearenceFromOldBuyer.size() > 0){
                caseIdForAccountClearenceFromOldBuyerMessageMap = validateAccountClearanceFromOldBuyer(caseIdListforAccountClearenceFromOldBuyer);
            }
            if(caseIdListforCollectOldSPA != null && caseIdListforCollectOldSPA.size() > 0){
                caseToOldSPADocumentMap = getAssociatedDocuments(caseIdListforCollectOldSPA, 'Old SPA');
            }
            if(caseIdListforCollectDocumentsAndPDCs != null && caseIdListforCollectDocumentsAndPDCs.size() > 0){
                caseIdForCollectDocumentsAndPDCsMessageMap = validateCollectDocumentsAndPDCs(caseIdListforCollectDocumentsAndPDCs);
            }
            
        }
        for(task tsk : recordNewList){
            if(tsk.Task_Type__c == 'Assignment' && tsk.Subject.contains('Upload Transfer Certificate')){
                
                if(
                    caseIdToBuyerExpiryMessageMap.get( tsk.WhatId) != null){
                        
                        tsk.addError( caseIdToBuyerExpiryMessageMap.get(tsk.WhatId));
                    }
            }
            if(tsk.WhatId != NULL && String.valueof(tsk.WhatId.getsobjecttype()) == 'Case' && tsk.status == 'Completed' && tsk.subject != null && (tsk.Task_Type__c == 'Lost SPA')){
                if(tsk.Subject.contains('Verify KYC Details for Buyer')){
                    if(caseIdToKycVerificationMessageMap != NULL && caseIdToKycVerificationMessageMap.get(tsk.WhatId) != NULL){
                        tsk.addError(caseIdToKycVerificationMessageMap.get(tsk.WhatId));
                    }
                }
                else if (tsk.Subject.contains('Generate SPA :')) {
                    if (caseMap == NULL || caseMap.get(tsk.WhatId) == NULL || !caseMap.get(tsk.WhatId).Is_SPA_Generated__c) {
                        tsk.addError('This task can be closed only after SPA is Generated on the Case.');
                    }
                } else if (tsk.Subject.contains('Generate NOC :')) {
                    if (caseMap == NULL || caseMap.get(tsk.WhatId) == NULL || !caseMap.get(tsk.WhatId).Is_NOC_Generated__c) {
                        tsk.addError('This task can be closed only after NOC is Generated on the Case.');
                    }
                } else if((tsk.Subject.contains('Generate NOC for Title Deed')) || (tsk.Subject.contains('Verify Old Invoices & Create New Invoices'))){
                    if(caseIdToForNocTitleDeedMap != NULL && caseIdToForNocTitleDeedMap.get(tsk.WhatId) != NULL){
                        tsk.addError(caseIdToForNocTitleDeedMap.get(tsk.WhatId));
                    }
                }  else if (tsk.Subject.contains('Generate Letter of Undertaking')) {
                    if (caseMap == NULL || caseMap.get(tsk.WhatId) == NULL || !caseMap.get(tsk.WhatId).Letter_of_Undertaking__c) {
                        tsk.addError('This task can be closed only after Letter of Untertaking is Generated on the Case.');
                    }
                }  else if(tsk.Subject.contains('Check NOC Eligibility & Payment Verifications')){
                    if(caseIdToNOCEligibilityAndPaymentVerificationsMessageMap != NULL && caseIdToNOCEligibilityAndPaymentVerificationsMessageMap.get(tsk.WhatId) != NULL){
                        tsk.addError(caseIdToNOCEligibilityAndPaymentVerificationsMessageMap.get(tsk.WhatId));
                    }
                }  else if(tsk.Subject.contains('Cancel Pending Invoices & Return/Discard PDCs for Old Buyer')){
                    if(caseIdForProformaInvoicesMessageMap != NULL && caseIdForProformaInvoicesMessageMap.get(tsk.WhatId) != NULL){
                        tsk.addError(caseIdForProformaInvoicesMessageMap.get(tsk.WhatId));
                    }
                } else if(tsk.Subject.contains('Account Clearance for the Old Buyer')){
                    if(caseIdForAccountClearenceFromOldBuyerMessageMap != NULL && caseIdForAccountClearenceFromOldBuyerMessageMap.get(tsk.WhatId) != NULL){
                        tsk.addError(caseIdForAccountClearenceFromOldBuyerMessageMap.get(tsk.WhatId));
                    }
                } else if(tsk.Subject.contains('Collect the Old SPA and Issue NOC')){
                    if(caseToOldSPADocumentMap == NULL || caseToOldSPADocumentMap.get(tsk.WhatId) == NULL || caseToOldSPADocumentMap.get(tsk.WhatId).size() == 0){
                        tsk.addError('Collect & Upload Old SPA document before closing this task.');
                    }
                } else if(tsk.Subject.contains('Collect Documents and PDCs')){
                    if(caseIdForCollectDocumentsAndPDCsMessageMap != NULL && caseIdForCollectDocumentsAndPDCsMessageMap.get(tsk.WhatId) != NULL){
                        tsk.addError(caseIdForCollectDocumentsAndPDCsMessageMap.get(tsk.WhatId));                    }
                }
            }
        }
    }
    
    private Map<Id,String> validateBuyerDocumentExpiry(Set<Id> caseIds){
        Map<Id,String> result = new Map<Id,String>();
        for(Buyer__c buyer : [SELECT Id,Name,Case__c, Passport_Expiry_Date__c,Emirates_ID_Expiry_Date__c FROM Buyer__c WHERE Case__c IN :caseIds]){
            List<String> expiredFields = new List<String>();
            
            if(
                buyer.Passport_Expiry_Date__c != null &&
                buyer.Passport_Expiry_Date__c < Date.today()
            ){
                expiredFields.add('Passport Expiry Date');
            }
            
            if(
                buyer.Emirates_ID_Expiry_Date__c != null &&
                buyer.Emirates_ID_Expiry_Date__c < Date.today()
            ){
                expiredFields.add( 'Emirates ID Expiry Date');
            }
            
            if(!expiredFields.isEmpty()){
                
                result.put( buyer.Case__c,'Buyer ' +buyer.Name + ' has expired fields: ' + String.join(expiredFields, ', '));
            }
        }
        
        return result;
    }
    public Map<Id, String> validateCollectDocumentsAndPDCs(Set<Id> caseIds) {
        // Fetch Cases with related Customer Units
        Map<Id, Case> caseMap = new Map<Id, Case>(
            [SELECT Id, New_Customer_Unit__c, New_Sales_Booking__c FROM Case WHERE Id IN :caseIds]
        );
        
        Map<Id, String> caseIdToErrorMessage = new Map<Id, String>();
        Set<Id> customerUnitIds = new Set<Id>();
        
        // Collect Customer Unit IDs
        for (Case cs : caseMap.values()) {
            if (cs.New_Customer_Unit__c != null) {
                customerUnitIds.add(cs.New_Customer_Unit__c);
            }
        }
        
        // Query PDC records for collected checks
        Map<Id, List<PDC__c>> customerUnitToPDCMap = new Map<Id, List<PDC__c>>();
        List<PDC__c> pdcRecords = [
            SELECT Id, Customer_Unit__c, Inventory_cheque_status__c
            FROM PDC__c
            WHERE Customer_Unit__c IN :customerUnitIds AND Inventory_cheque_status__c = 'Collected'
        ];
        
        // Organizing PDCs by Customer Unit
        for (PDC__c pdc : pdcRecords) {
            if (!customerUnitToPDCMap.containsKey(pdc.Customer_Unit__c)) {
                customerUnitToPDCMap.put(pdc.Customer_Unit__c, new List<PDC__c>());
            }
            customerUnitToPDCMap.get(pdc.Customer_Unit__c).add(pdc);
        }
        
        // Query Payment Line Items for Customer Units
        Map<Id, Integer> customerUnitToPaymentPlanCount = new Map<Id, Integer>();
        List<AggregateResult> paymentLineItemCounts = [
            SELECT Selected_Payment_Plan__r.Customer_Unit__c custUnit, COUNT(Id) recordCount
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :customerUnitIds
            GROUP BY Selected_Payment_Plan__r.Customer_Unit__c
        ];
        
        // Store counts of Payment Line Items
        for (AggregateResult ar : paymentLineItemCounts) {
            customerUnitToPaymentPlanCount.put(
                (Id) ar.get('custUnit'),
                (Integer) ar.get('recordCount')
            );
        }
        
        // Validation Logic
        for (Id caseId : caseMap.keySet()) {
            Case cs = caseMap.get(caseId);
            Id customerUnitId = cs.New_Customer_Unit__c;
            
            if (customerUnitId != null) {
                Integer paymentPlanCount = customerUnitToPaymentPlanCount.get(customerUnitId);
                Integer collectedPDCCount = customerUnitToPDCMap.containsKey(customerUnitId) 
                    ? customerUnitToPDCMap.get(customerUnitId).size() 
                    : 0;
                
                // If collected PDCs are fewer than required payment plans, throw validation error
                if (paymentPlanCount != null && collectedPDCCount < paymentPlanCount) {
                    caseIdToErrorMessage.put(caseId, 'Please collect all required PDCs for the new buyer.');
                }
            }
        }
        
        return caseIdToErrorMessage;
    }
    
    
    Public Map<Id, String> validateAccountClearanceFromOldBuyer(Set<Id> caseIds) {
        Map<Id, Case> caseMap = new Map<Id, Case>([SELECT Id, Paid_Percent_On_Customer_Unit__c, 
                                                   Existing_Customer_Unit__r.Paid_Percentage__c, 
                                                   Sales_Booking__c 
                                                   FROM Case 
                                                   WHERE Id IN :caseIds]);
        Set<Id> salesbookingIds =  new Set<Id>();
        Map<Id, Buyer__c> buyerMap = new Map<Id, Buyer__c>();
        
        for(Case cs : caseMap.values()){
            salesbookingIds.add(cs.Sales_Booking__c);
        }
        
        for(Buyer__c byr :[SELECT Id, Sales_Booking__c, Country_of_Residence__c, Status__c, Primary_Party__c FROM Buyer__c  WHERE Status__c = 'Active' AND Primary_Party__c = TRUE  AND Sales_Booking__c IN :salesbookingIds]){
            buyerMap.put(byr.Sales_Booking__c,byr);
        }
        
        Map<Id, String> caseIdToErrorMessage = new Map<Id, String>();
        
        for (Id caseId : caseMap.keySet()) {
            Case caseRec = caseMap.get(caseId);
            Buyer__c buyer = buyerMap.get(caseRec.Sales_Booking__c);
            
            if (buyer == null || caseRec.Existing_Customer_Unit__r.Paid_Percentage__c == 100) {
                continue; // Skip if no buyer found or fully paid
            }
            
            Decimal paidPercent = caseRec.Paid_Percent_On_Customer_Unit__c;
            Decimal existingPaidPercent = caseRec.Existing_Customer_Unit__r.Paid_Percentage__c;
            
            if (paidPercent == null || existingPaidPercent == null) {
                continue; // Skip null values
            }
            
            Decimal requiredExtraPercent;
            if (buyer.Country_of_Residence__c == 'United Arab Emirates') {
                if (paidPercent > 85) {
                    caseIdToErrorMessage.put(caseId, 'You need to pay the remaning amount.');
                    continue;
                }
                requiredExtraPercent = paidPercent + 15;
            } else {
                if (paidPercent > 75) {
                    caseIdToErrorMessage.put(caseId, 'You need to pay the remaning amount.');
                    continue;
                }
                requiredExtraPercent = paidPercent + 25;
            }
            
            if (existingPaidPercent < requiredExtraPercent) {
                Decimal remainingAmount = requiredExtraPercent - existingPaidPercent;
                caseIdToErrorMessage.put(caseId, 'You need to pay an extra ' + remainingAmount + '%.');
            }
        }
        
        return caseIdToErrorMessage;
    }
    
    Public Map<Id, String> isEligibleAndOpenActualInvoices(Set<Id> caseIdListForNOCEligibilityAndPaymentVerifications) {
        Map<Id, String> caseIdToMessageMap = new Map<Id, String>();
        Map<Id, String> projectStatusMap = new Map<Id, String>();
        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, Existing_Customer_Unit__c, Sales_Booking__c 
            FROM Case 
            WHERE Id IN :caseIdListForNOCEligibilityAndPaymentVerifications
        ]);
        
        Set<Id> salesBookingIds = new Set<Id>();
        Set<Id> customerUnitIds = new Set<Id>();
        Set<Id> projectIds = new Set<Id>();
        
        for (Case c : caseMap.values()) {
            if (c.Sales_Booking__c != null) {
                salesBookingIds.add(c.Sales_Booking__c);
            }
            if (c.Existing_Customer_Unit__c != null) {
                customerUnitIds.add(c.Existing_Customer_Unit__c);
            }
        }
        
        Map<Id, List<Invoice__c>> salesBookingToInvoicesMap = new Map<Id, List<Invoice__c>>();
        List<Invoice__c> invoiceList = [
            SELECT Id, Sales_Booking__c 
            FROM Invoice__c 
            WHERE Sales_Booking__c IN :salesBookingIds
            AND Payment_Term__c != null 
            AND Invoice_Category__c = 'Actual' 
            AND Invoice_Status__c = 'Open'
        ];
        
        for (Invoice__c inv : invoiceList) {
            if (!salesBookingToInvoicesMap.containsKey(inv.Sales_Booking__c)) {
                salesBookingToInvoicesMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
            }
            salesBookingToInvoicesMap.get(inv.Sales_Booking__c).add(inv);
        }
        
        
        Map<Id, Decimal> existingCustomerUnitToPaidPercentMap = new Map<Id, Decimal>();
        List<Customer_Unit__c> existingCustomerUnits = [
            SELECT Id, Paid_Percentage__c ,Project__r.Property_Status__c
            FROM Customer_Unit__c 
            WHERE Id IN :customerUnitIds
        ];
        
        for (Customer_Unit__c ecu : existingCustomerUnits) {
            existingCustomerUnitToPaidPercentMap.put(ecu.Id, ecu.Paid_Percentage__c);
            if (ecu.Project__c != null) {
                // projectIds.add(ecu.Project__c);
                projectStatusMap.put(ecu.Id, ecu.Project__r.Property_Status__c);
            }
        }
        
        // if (!projectIds.isEmpty()) {
        //     for (Project__c proj : [SELECT Id, Property_Status__c FROM Project__c WHERE Id IN :projectIds]) {
        //         projectStatusMap.put(proj.Id, proj.Property_Status__c);
        //     }
        // }
        
        for (Id caseId : caseMap.keySet()) {
            Case c = caseMap.get(caseId);
            Boolean hasOpenInvoices = salesBookingToInvoicesMap.containsKey(c.Sales_Booking__c)
                && salesBookingToInvoicesMap.get(c.Sales_Booking__c).size() > 0;
            String propertyStatus = projectStatusMap.get(c.Existing_Customer_Unit__c);
            Decimal eligibilityPercentage = (propertyStatus == 'Offplan') ? 40 : 100;
            Decimal paidPercent = existingCustomerUnitToPaidPercentMap.containsKey(c.Existing_Customer_Unit__c)
                ? existingCustomerUnitToPaidPercentMap.get(c.Existing_Customer_Unit__c)
                : 0;
            
            if (hasOpenInvoices) {
                caseIdToMessageMap.put(caseId, 'Please ensure all the invoices should be paid.');
            } else if (paidPercent < 40 && propertyStatus == 'Offplan') {
                caseIdToMessageMap.put(caseId, 'Please ensure atleast 40% payment is done.');
            } else if (paidPercent < 100 && propertyStatus == 'Ready') {
                caseIdToMessageMap.put(caseId, 'Please ensure 100% payment is done.');
            }
        }
        
        return caseIdToMessageMap;
    }
    
    public static Map<Id, String> validateProformaInvoices(Set<Id> caseIdList) {
        Map<Id, String> caseIdToMessageMap = new Map<Id, String>();
        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, Sales_Booking__c, Existing_Customer_Unit__c 
            FROM Case 
            WHERE Id IN :caseIdList
        ]);
        
        Set<Id> salesBookingIds = new Set<Id>();
        Set<Id> customerUnitIds = new Set<Id>();
        
        for (Case c : caseMap.values()) {
            if (c.Sales_Booking__c != null) {
                salesBookingIds.add(c.Sales_Booking__c);
            }
            if (c.Existing_Customer_Unit__c != null) {
                customerUnitIds.add(c.Existing_Customer_Unit__c);
            }
        }
        
        // Query Open Proforma Invoices
        Map<Id, List<Invoice__c>> salesBookingToProformaInvoicesMap = new Map<Id, List<Invoice__c>>();
        List<Invoice__c> proformaInvoiceList = [
            SELECT Id, Sales_Booking__c 
            FROM Invoice__c 
            WHERE Sales_Booking__c IN :salesBookingIds
            AND Payment_Term__c != null 
            AND Invoice_Status__c = 'Open'
            AND Invoice_Category__c = 'Proforma'
        ];
        
        for (Invoice__c inv : proformaInvoiceList) {
            if (!salesBookingToProformaInvoicesMap.containsKey(inv.Sales_Booking__c)) {
                salesBookingToProformaInvoicesMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
            }
            salesBookingToProformaInvoicesMap.get(inv.Sales_Booking__c).add(inv);
        }
        
        // Query PDC records where Inventory_cheque_status__c = 'Collected'
        Map<Id, List<PDC__c>> customerUnitToPDCMap = new Map<Id, List<PDC__c>>();
        List<PDC__c> pdcRecords = [
            SELECT Id, Customer_Unit__c,Inventory_cheque_status__c 
            FROM PDC__c 
            WHERE Customer_Unit__c IN :customerUnitIds
            AND Inventory_cheque_status__c = 'Collected'
        ];
        
        for (PDC__c pdc : pdcRecords) {
            if (!customerUnitToPDCMap.containsKey(pdc.Customer_Unit__c)) {
                customerUnitToPDCMap.put(pdc.Customer_Unit__c, new List<PDC__c>());
            }
            customerUnitToPDCMap.get(pdc.Customer_Unit__c).add(pdc);
        }
        
        // Add validation messages if Proforma invoices or PDCs exist
        for (Id caseId : caseMap.keySet()) {
            Case c = caseMap.get(caseId);
            
            Boolean hasOpenProformaInvoices = salesBookingToProformaInvoicesMap.containsKey(c.Sales_Booking__c) &&
                salesBookingToProformaInvoicesMap.get(c.Sales_Booking__c).size() > 0;
            Boolean hasCollectedPDCs = customerUnitToPDCMap.containsKey(c.Existing_Customer_Unit__c) &&
                customerUnitToPDCMap.get(c.Existing_Customer_Unit__c).size() > 0;
            
            if (hasOpenProformaInvoices) {
                caseIdToMessageMap.put(caseId, 'Please cancel all Proforma invoices.');
            }
            
            if (hasCollectedPDCs) {
                caseIdToMessageMap.put(caseId, 'Please return PDCs for the old buyer.');
            }
        }
        
        return caseIdToMessageMap;
    }
    
    
    
    // public Map<Id, String> validateInvoiceItems(Set<Id> caseIds) {
    //     Map<Id, String> caseIdToReturnMessageMap = new Map<Id, String>();
    
    //     if (caseIds == null || caseIds.isEmpty()) {
    //         return caseIdToReturnMessageMap;
    //     }
    
    //     Map<Id, Id> caseIdToSalesBookingMap = new Map<Id, Id>();
    //     for (Case c : [SELECT Id, sales_Booking__c FROM Case WHERE Id IN :caseIds]) {
    //         if (c.Sales_Booking__c != null) {
    //             caseIdToSalesBookingMap.put(c.Id, c.Sales_Booking__c);
    //         }
    //     }
    
    //     if (caseIdToSalesBookingMap.isEmpty()) {
    //         return caseIdToReturnMessageMap;
    //     }
    
    //     Map<Id, String> salesBookingToPropertyStatusMap = new Map<Id, String>();
    //     for (Sales_Booking__c salesBooking : [
    //         SELECT Id, Project__r.Property_Status__c 
    //         FROM Sales_Booking__c 
    //         WHERE Id IN :caseIdToSalesBookingMap.values()
    //     ]) {
    //         salesBookingToPropertyStatusMap.put(salesBooking.Id, salesBooking.Project__r.Property_Status__c);
    //     }
    
    //     Map<Id, Id> salesBookingToInvoiceMap = new Map<Id, Id>();
    //     for (Invoice__c inv : [SELECT Id, Sales_Booking__c FROM Invoice__c WHERE Sales_Booking__c IN :caseIdToSalesBookingMap.values()]) {
    //         salesBookingToInvoiceMap.put(inv.Id, inv.Sales_Booking__c);
    //     }
    
    //     if (salesBookingToInvoiceMap.isEmpty()) {
    //         return caseIdToReturnMessageMap;
    //     }
    
    //     Map<Id, List<Invoice_Item__c>> caseIdToInvoiceItemsMap = new Map<Id, List<Invoice_Item__c>>();
    //     List<Invoice_Item__c> invoiceItems = [
    //         SELECT Id, Invoice__c, Item_Type__c
    //         FROM Invoice_Item__c
    //         WHERE Invoice__c IN :salesBookingToInvoiceMap.keySet() AND Status__c ='Paid'
    //     ];
    
    //     for (Invoice_Item__c item : invoiceItems) {
    //         Id salesBookingId = salesBookingToInvoiceMap.get(item.Invoice__c);
    //         for (Id caseId : caseIdToSalesBookingMap.keySet()) {
    //             if (caseIdToSalesBookingMap.get(caseId) == salesBookingId) {
    //                 if (!caseIdToInvoiceItemsMap.containsKey(caseId)) {
    //                     caseIdToInvoiceItemsMap.put(caseId, new List<Invoice_Item__c>());
    //                 }
    //                 caseIdToInvoiceItemsMap.get(caseId).add(item);
    //             }
    //         }
    //     }
    
    //     for (Id caseId : caseIdToInvoiceItemsMap.keySet()) {
    //         List<Invoice_Item__c> relatedInvoiceItems = caseIdToInvoiceItemsMap.get(caseId);
    //         Boolean hasReadyError = false;
    //         Boolean hasOffplanError = false;
    
    //         Id salesBookingId = caseIdToSalesBookingMap.get(caseId);
    //         String propertyStatus = salesBookingToPropertyStatusMap.get(salesBookingId);
    
    //         if (propertyStatus == null) {
    //             caseIdToReturnMessageMap.put(caseId, 'No property status found for the associated Sales Booking.');
    //             continue;
    //         }
    //         // for (Invoice_Item__c item : relatedInvoiceItems) {
    //         //     String itemType = item.Item_Type__c;
    
    //         //     if (propertyStatus == 'Ready' && (itemType == 'NOC for Pre-Sale BCC Received' || itemType == 'NOC for Title Deed')) {
    //         //         hasReadyError = false;
    //         //     }
    
    //         //     if (propertyStatus == 'Offplan' && (itemType != 'NOC for Pre-Sale BCC Not Received' && itemType != 'NOC for Pre-Title Deed')) {
    //         //         hasOffplanError = true;
    //         //     }
    //         // }
    
    //         set<String> itemTypes = new set<String>();
    //         for (Invoice_Item__c item : relatedInvoiceItems) {
    //             String itemType = item.Item_Type__c;
    //             itemTypes.add(itemType);
    //         }
    //         if (propertyStatus == 'Ready' && (!itemTypes.contains('NOC for Pre-Sale BCC Received') || !itemTypes.contains('NOC for Title Deed'))) {
    //             hasReadyError = true;
    //         }
    
    //         if (propertyStatus == 'Offplan' && (!itemTypes.contains('NOC for Pre-Sale BCC Not Received') || !itemTypes.contains('NOC for Pre-Title Deed'))) {
    //             hasOffplanError = true;
    //         }
    
    
    //         if (hasReadyError) {
    //             caseIdToReturnMessageMap.put(caseId,
    //                                          'For Ready Property, check invoices created for "NOC for Pre-Sale BCC Received" and "NOC for Title Deed".');
    //         }
    //         if (hasOffplanError) {
    //             caseIdToReturnMessageMap.put(caseId,
    //                                          'For Offplan Property, check invoices created for "NOC for Pre-Sale BCC Not Received" and "NOC for Pre-Title Deed".');
    //         }
    //     }
    
    //     return caseIdToReturnMessageMap;
    // }
    
    
    public Map<Id,String> isKYCVerified(Set<Id> caseIdListForKYCVerificationTaskClosure){
        Map<Id,Sales_Booking__c> salesBookingMap = new Map<Id,Sales_Booking__c>();
        Map<Id,String> caseIdToReturnMessageMap = new Map<Id,String>();
        Map<Id,Map<String,List<Buyer__c>>> caseIdToApprovalStatusToBuyerListMap = new Map<Id,Map<String,List<Buyer__c>>>();
        List<Buyer__c> buyerList = [SELECT Id, KYC_Approval_Status__c, Case__c, Sales_Booking__c, Trade_License_Number__c
                                    FROM Buyer__c
                                    WHERE Case__c 
                                    IN :caseIdListForKYCVerificationTaskClosure];
        for(Buyer__c buyr : buyerList){
            if(!caseIdToApprovalStatusToBuyerListMap.containsKey(buyr.Case__c)){
                //Map<String,List<Buyer__c>> approvalStatusToBuyerList = new Map<String,List<Buyer__c>>();
                //approvalStatusToBuyerList.put(buyr.KYC_Approval_Status__c, buyr);
                caseIdToApprovalStatusToBuyerListMap.put(buyr.Case__c, new Map<String,List<Buyer__c>>());
            }
            if(!caseIdToApprovalStatusToBuyerListMap.get(buyr.Case__c).containsKey(buyr.KYC_Approval_Status__c)){
                caseIdToApprovalStatusToBuyerListMap.get(buyr.Case__c).put(buyr.KYC_Approval_Status__c, new List<Buyer__c>());
            }
            caseIdToApprovalStatusToBuyerListMap.get(buyr.Case__c).get(buyr.KYC_Approval_Status__c).add(buyr);
        }
        
        for(String caseId : caseIdToApprovalStatusToBuyerListMap.keySet()){
            if(caseIdToApprovalStatusToBuyerListMap.get(caseId) != NULL) {
                if((caseIdToApprovalStatusToBuyerListMap.get(caseId).get('Under Verification') != NULL
                    && caseIdToApprovalStatusToBuyerListMap.get(caseId).get('Under Verification').size() > 0)
                   || (caseIdToApprovalStatusToBuyerListMap.get(caseId).get('KYC On Hold') != NULL
                       && caseIdToApprovalStatusToBuyerListMap.get(caseId).get('KYC On Hold').size() > 0)){
                           caseIdToReturnMessageMap.put(caseId, 'Please make sure all the Buyers are verified before closing this task.');
                       } else if(caseIdToApprovalStatusToBuyerListMap.get(caseId).get('KYC Approved') != NULL && (caseIdToApprovalStatusToBuyerListMap.get(caseId).get('KYC Rejected') == NULL || caseIdToApprovalStatusToBuyerListMap.get(caseId).get('KYC Rejected').size() == 0)){
                           String sbId = caseIdToApprovalStatusToBuyerListMap.get(caseId).get('KYC Approved')[0].Sales_Booking__c;
                           salesBookingMap.put(sbId, new Sales_Booking__c(Id = sbId,
                                                                          KYC_Done__c    = true,
                                                                          KYC_Done_Date__c = system.today())
                                              );
                       }
            }
        }
        
        if(salesBookingMap.size() > 0){
            update salesBookingMap.values();
        }
        return caseIdToReturnMessageMap;
    }
    
    
    public void updateCaseStatusOnTaskClosure2(){
        List<Case> caseListToUpdate = new List<Case>();
        Set<Id> caseIdListForFinanceApprovalTasksClosure = new Set<Id>();
        Set<Id> caseIdListForDocumentGenerationTasksClosure = new Set<Id>();
        //Map<Id,List<Task>> caseToOpenTasksMap = new Map<Id, List<Task>>();
        Map<Id,Map<String,List<Task>>> caseIdToOpenTaskSubjectToTaskRecordMap = new Map<Id,Map<String,List<Task>>>();
        
        for(task tsk : recordNewList){
            if(tsk.subject != null && tsk.WhatId != null && String.valueof(tsk.WhatId.getsobjecttype()) == 'Case'
               && tsk.Status == 'Completed' && recordOldMap.get(tsk.Id).Status != 'Completed'){
                   if(tsk.Subject.contains('Account Clearance for the Old Buyer') || tsk.Subject.contains('Generate Letter of Undertaking')){
                       caseIdListForFinanceApprovalTasksClosure.add(tsk.WhatId);
                   }
                   if(tsk.Subject.startswith('Validate Seller POA') || tsk.Subject.startswith('Validate Buyer POA')){
                       //|| tsk.Subject.contains('Old SPA/CRF for Old SPA check')
                       caseIdListForDocumentGenerationTasksClosure.add(tsk.WhatId);
                   }
               }
        }
        
        Map<Id, String> caseIdToPropertyStatusMap = new Map<Id, String>();
        for (Case c : [SELECT Id, Property_Status__c FROM Case WHERE Id IN :caseIdListForFinanceApprovalTasksClosure]) {
            caseIdToPropertyStatusMap.put(c.Id, c.Property_Status__c);
        }
        
        if((caseIdListForFinanceApprovalTasksClosure != null && caseIdListForFinanceApprovalTasksClosure.size() > 0)
           || (caseIdListForDocumentGenerationTasksClosure != null && caseIdListForDocumentGenerationTasksClosure.size() > 0)){
               Set<Id> caseIdSetToFetchOpenTasks = new Set<Id>();
               caseIdSetToFetchOpenTasks.addAll(caseIdListForFinanceApprovalTasksClosure);
               caseIdSetToFetchOpenTasks.addAll(caseIdListForDocumentGenerationTasksClosure);
               caseIdToOpenTaskSubjectToTaskRecordMap = getOpenTasksOnCase(caseIdSetToFetchOpenTasks);
           }
        
        
        for(String caseId : caseIdListForFinanceApprovalTasksClosure){
            if(caseIdToOpenTaskSubjectToTaskRecordMap == NULL
               || caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId) == NULL
               || ((caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Generate Letter of Undertaking ') == NULL
                    || caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Generate Letter of Undertaking ').size() == 0)
                   && (caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Account Clearance for the Old Buyer ') == NULL
                       || caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Account Clearance for the Old Buyer ').size() == 0))){
                           String propertyStatus = caseIdToPropertyStatusMap.get(caseId);
                           String newStatus;
                           if (propertyStatus == 'Ready') {
                               newStatus = 'Payment Verification Pending';
                           } else if (propertyStatus == 'Offplan') {
                               newStatus = 'Old SPA Collection Pending';
                           } 
                           caseListToUpdate.add(new Case(Id= caseId, Status= newStatus));
                       }
        }
        for(String caseId : caseIdListForDocumentGenerationTasksClosure){
            if(caseIdToOpenTaskSubjectToTaskRecordMap == NULL
               || caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId) == NULL
               || ((caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Validate Buyer POA ') == NULL
                    || caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Validate Buyer POA ').size() == 0)
                   && (caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Validate Seller POA ') == NULL
                       || caseIdToOpenTaskSubjectToTaskRecordMap.get(caseId).get('Validate Seller POA ').size() == 0))){
                           caseListToUpdate.add(new Case(Id= caseId, Status= 'Pending for Finance'));
                           
                       }
        }
        
        if(caseListToUpdate != NULL && caseListToUpdate.size() > 0){
            
            update caseListToUpdate;
        }
    }
    
    public Map<Id,Map<String,List<Task>>> getOpenTasksOnCase(Set<Id> caseIdListToGetOpenTasks){
        Map<Id,Map<String,List<Task>>> caseIdToOpenTaskSubjectToTaskRecordMap = new Map<Id,Map<String,List<Task>>>();
        for(Task tsk : [SELECT Id, WhatId, Task_Type__c, Subject FROM Task 
                        WHERE WhatId IN :caseIdListToGetOpenTasks 
                        AND Status IN ('Open','Reassigned','Need More Info') 
                        AND Task_Type__c= 'Assignment']){
                           
                            
                            String taskRecordName = '';
                            if(tsk.Subject.contains(':')){
                                taskRecordName = tsk.Subject.split(':')[0];
                            }
                            if(!caseIdToOpenTaskSubjectToTaskRecordMap.containsKey(tsk.WhatId)){
                                caseIdToOpenTaskSubjectToTaskRecordMap.put(tsk.WhatId, new Map<String,List<Task>>());
                            }
                            if(!caseIdToOpenTaskSubjectToTaskRecordMap.get(tsk.WhatId).containsKey(taskRecordName)){
                                caseIdToOpenTaskSubjectToTaskRecordMap.get(tsk.WhatId).put(taskRecordName, new List<Task>());
                            }
                            caseIdToOpenTaskSubjectToTaskRecordMap.get(tsk.WhatId).get(taskRecordName).add(tsk);
                            /*  if(!caseIdToOpenTaskList.containsKey(tsk.WhatId)){
caseIdToOpenTaskList.put(tsk.WhatId, new List<Task>());
}

caseIdToOpenTaskList.get(tsk.WhatId).add(tsk); */
                        }
       
        return caseIdToOpenTaskSubjectToTaskRecordMap;
    }
    
    public Map<Id,List<ContentDocumentLink>> getAssociatedDocuments(Set<Id> caseIdForTasksBeingClosed, String documentType){
        Map<Id,List<ContentDocumentLink>> caseIdToAssociatedDocumentListMap = new Map<Id,List<ContentDocumentLink>>();
        
        if(caseIdForTasksBeingClosed != null && caseIdForTasksBeingClosed.size() > 0){
            List<ContentDocumentLink> contentDocumentLinkList = [SELECT Id, ContentDocumentId, LinkedEntityId 
                                                                 FROM ContentDocumentLink 
                                                                 WHERE ContentDocumentId IN (
                                                                     SELECT ContentDocumentId 
                                                                     FROM ContentVersion 
                                                                     WHERE Document_Type__c =:documentType
                                                                 ) 
                                                                 AND LinkedEntityId IN:caseIdForTasksBeingClosed];
            
            for(ContentDocumentLink doc : contentDocumentLinkList){
                if(!caseIdToAssociatedDocumentListMap.containsKey(doc.LinkedEntityId)){
                    caseIdToAssociatedDocumentListMap.put(doc.LinkedEntityId, new List<ContentDocumentLink>());
                }
                caseIdToAssociatedDocumentListMap.get(doc.LinkedEntityId).add(doc);
            }
            
        }
        return caseIdToAssociatedDocumentListMap;
    }
    
    public Map<Id,List<Invoice__c>> getSalesBookingIdToInvoiceListMap (Set<Id> salesBookingIdListTaskClosure) {
        Map<Id,List<Invoice__c>> salesBookingIdToInvoiceMap = new Map<Id,List<Invoice__c>>();
        List<Invoice__c> invoiceList = [SELECT Id, Amount_Paid__c, BalanceToPay__c, Due_Amount__c, Invoice_Description__c, Sales_Booking__c, Cancelled__c
                                        FROM Invoice__c WHERE //Invoice_Description__c= 'DP' AND 
                                        Sales_Booking__c IN :salesBookingIdListTaskClosure];
        for(Invoice__c inv : invoiceList){
            if(!salesBookingIdToInvoiceMap.containsKey(inv.Sales_Booking__c)){
                salesBookingIdToInvoiceMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
            }
            salesBookingIdToInvoiceMap.get(inv.Sales_Booking__c).add(inv);
        }
        
        return salesBookingIdToInvoiceMap;
    }
    
    public void createInvoiceAndInvoiceItemsAfterDownPaymentCollection() {
        Set<Id> salesBookingIds = getSalesBookingIds();
        if(salesBookingIds.isEmpty()) return;
        
        // Get existing invoices to prevent duplicates
        Map<Id,List<Invoice__c>> salesBookingIdToInvoiceMap = getSalesBookingIdToInvoiceListMap(salesBookingIds);
        
        // Filter out sales bookings that already have DP invoices
        Set<Id> filteredSalesBookingIds = new Set<Id>();
        for(Id sbId : salesBookingIds) {
            if(!hasDownPaymentInvoice(salesBookingIdToInvoiceMap.get(sbId))) {
                filteredSalesBookingIds.add(sbId);
            }
        }
        
        // DP invoice creation — only for SBs that don't already have one
        Set<Id> projectIds = new Set<Id>();
        List<String> dpPaymentTermList = new List<String>();
        if(!filteredSalesBookingIds.isEmpty()) {
            // Get all required data in single queries
            Map<Id, Payment_Line_Item__c> dpPaymentTermMap = getDownPaymentTerms(filteredSalesBookingIds);
            
            for (Payment_Line_Item__c itr : dpPaymentTermMap.values()) {
                if(itr.Selected_Payment_Plan__r?.Customer_Unit__r?.Project__c != null){
                    projectIds.add(itr.Selected_Payment_Plan__r.Customer_Unit__r.Project__c);
                }
            }
            //Added by Komal S start
            if(!dpPaymentTermMap.isEmpty() && dpPaymentTermMap.keyset() != null) {
                for(Id dpPaymentTermId:dpPaymentTermMap.keyset()) {
                    dpPaymentTermList.add(String.valueOf(dpPaymentTermId));
                }
            }
            //Added by Komal S end
        }
        
        /*Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap = getTransactionTypes(projectIds);
*/
        // Fallback: when no installment was due today the DP branch above never ran, so projectIds is
        // empty and getOtherCharges() matches nothing — Registration/Administration fee invoices were
        // silently skipped. Take the projects from the booking's own Customer Units instead.
        if(projectIds.isEmpty()) {
            for(Customer_Unit__c cu : [SELECT Project__c FROM Customer_Unit__c
                                       WHERE Sales_Booking__c IN :salesBookingIds
                                       AND Project__c != NULL]) {
                projectIds.add(cu.Project__c);
            }
        }

        // Fix: use salesBookingIds (not filtered) so Admin/Oqood invoices are always created even if DP already exists
        List<Customer_Unit_Other_Charges__c> otherCharges = getOtherCharges(salesBookingIds, projectIds);
        
        // Query existing invoices for other charges to prevent duplicates
        Set<Id> otherChargeIds = new Set<Id>();
        //map<String, Customer_Unit_Other_Charges__c> otherChargesNameMap = new map<String,Customer_Unit_Other_Charges__c>();
        for (Customer_Unit_Other_Charges__c charge : otherCharges) {
            otherChargeIds.add(charge.Id);
        }
        
        // Process Other Charges Invoices - Only for charges that don't already have invoices
        //Added by Komal S start
        List<CreateInvoiceController.OtherChargeWrapper> otherChargeWrapperList = new  List<CreateInvoiceController.OtherChargeWrapper>();
        for(Customer_Unit_Other_Charges__c oc : otherCharges) {
            if(oc.Charges_Name__c != null) {
                CreateInvoiceController.OtherChargeWrapper otherChargeWrapper = new CreateInvoiceController.OtherChargeWrapper();
                otherChargeWrapper.customerUnitId = oc.Customer_Unit__c;
                otherChargeWrapper.chargeType = oc .Charges_Name__c;
                otherChargeWrapper.category = 'Actual';
                otherChargeWrapper.description = oc.Charges_Name__c;
                otherChargeWrapperList.add(otherChargeWrapper);
            }
        }
        // Single dispatch for BOTH payloads: when this runs inside an async job (e.g. the resale
        // BookingCreatorQueueable KYC replay) only ONE child queueable is allowed per transaction —
        // two separate enqueues here threw 'Too many queueable jobs added to the queue: 2'.
        if(!dpPaymentTermList.isEmpty() || !otherChargeWrapperList.isEmpty()) {
            List<String> dpListOrNull = dpPaymentTermList.isEmpty() ? null : dpPaymentTermList;
            List<CreateInvoiceController.OtherChargeWrapper> ocListOrNull = otherChargeWrapperList.isEmpty() ? null : otherChargeWrapperList;
            if(Limits.getQueueableJobs() < Limits.getLimitQueueableJobs()) {
                System.enqueueJob(new CreateInvoiceController(dpListOrNull, ocListOrNull));
            } else {
                // No queueable slot left in this (async) transaction — run in-transaction on the async governor budget
                if(dpListOrNull != null) {
                    CreateInvoiceController.byPassQuery = true;
                    CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(dpListOrNull, true);
                }
                if(ocListOrNull != null) {
                    CreateInvoiceController.invoiceCreationForOtherCharges(ocListOrNull);
                }
            }
        }

        //Added by Komal S end
    }
    
    private Set<Id> getSalesBookingIds() {
        Set<Id> salesBookingIds = new Set<Id>();
        for(Task tsk : recordNewList) {
            if(tsk.Status == 'Completed' && tsk.subject?.containsIgnoreCase('Token Payment Verification by finance team')
               && String.valueof(tsk.WhatId.getsobjecttype()) == 'Sales_Booking__c' && tsk.Task_Type__c == 'Sales Booking') {
                   salesBookingIds.add(tsk.WhatId);
               } else if(tsk.Status == 'Completed' && tsk.Subject?.containsIgnoreCase('Verify the KYC Details') && String.valueof(tsk.WhatId.getsobjecttype()) == 'Sales_Booking__c' && tsk.Task_Type__c == 'Assignment') {
                   salesBookingIds.add(tsk.WhatId);
               }
        }
        return salesBookingIds;
    }
    
    // Added by Akshay — Sets Token_Acknowledgement__c = true on the new Assignment Sales Booking
    // when the 'Verify the KYC Details' task (Task_Type__c = Assignment) is completed.
    // so we set it here in the same Apex context as the DP invoice creation.
    private void setTokenAcknowledgementOnNewBooking() {
        Set<Id> kycSalesBookingIds = new Set<Id>();
        for (Task tsk : recordNewList) {
            Task oldTask = recordOldMap != null ? recordOldMap.get(tsk.Id) : null;
            if (tsk.Status == 'Completed'
                && (oldTask == null || oldTask.Status != 'Completed')
                && tsk.Subject?.containsIgnoreCase('Verify the KYC Details')
                && tsk.WhatId != null
                && String.valueOf(tsk.WhatId.getSObjectType()) == 'Sales_Booking__c'
                && tsk.Task_Type__c == 'Assignment') {
                    kycSalesBookingIds.add(tsk.WhatId);
                }
        }
        if (kycSalesBookingIds.isEmpty()) return;
        List<Sales_Booking__c> sbsToUpdate = new List<Sales_Booking__c>();
        for (Id sbId : kycSalesBookingIds) {
            sbsToUpdate.add(new Sales_Booking__c(Id = sbId, Token_Acknowledgement__c = true));
        }
        update sbsToUpdate;
        
    }
    
    //Commented by Komal S
    /*public Map<Id, Map<String, Transaction_Type__c>> getTransactionTypes(Set<Id> projectIds) {
Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap = new Map<Id, Map<String, Transaction_Type__c>>();
for(Transaction_Type__c tt : [SELECT Id, Project__c,SF_Transaction_Type_Name__c,Oracle_Transaction_Type_Name__c,Transaction_Category__c,Transaction_Type_ID__c
,Transaction_Type_Description__c  FROM Transaction_Type__c
WHERE Transaction_Category__c IN ('Invoice') AND Project__c != NULL
AND Oracle_Transaction_Type_Name__c != NULL AND Project__c IN :projectIds ]) {
if(proj2transactionTypeMap.containsKey(tt.Project__c)){
proj2transactionTypeMap.get(tt.Project__c).put(
tt.Oracle_Transaction_Type_Name__c, tt
);
}else{
proj2transactionTypeMap.put(tt.Project__c, new Map<String, Transaction_Type__c>{tt.Oracle_Transaction_Type_Name__c => tt});
}
}
return proj2transactionTypeMap;
}*/
    
    public Map<Id, Payment_Line_Item__c> getDownPaymentTerms(Set<Id> salesBookingIds) {
        return new Map<Id, Payment_Line_Item__c>([
            SELECT Id, Installment__c, Due_Amount_Number__c, Paid_Amount_Number__c, 
            Payment_Milestone_Name__c, VAT__c, Payment_Date__c,Total_Amount_Incl_VAT__c,
            Selected_Payment_Plan__r.Sales_Booking__c,
            Selected_Payment_Plan__r.Sales_Booking__r.Deal_Submission_Date__c,
            Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, 
            Selected_Payment_Plan__r.Customer_Unit__c,
            Selected_Payment_Plan__r.Customer_Unit__r.Project__c,
            Selected_Payment_Plan__r.Customer_Unit__r.Project__r.Country__c,
            Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Usage_Type__c 
            FROM Payment_Line_Item__c 
            WHERE 
            //Installment__c = 'DP'
            Payment_Date__c <= Today
            AND Selected_Payment_Plan__r.Is_Active__c = true
            AND Selected_Payment_Plan__r.Sales_Booking__c IN :salesBookingIds
        ]);
    }
    
    public List<Customer_Unit_Other_Charges__c> getOtherCharges(Set<Id> salesBookingIds, Set<Id> projectIds) {
        return [SELECT Id, Charges_Name__c, Other_Charge__c, Amount__c, Type__c, 
                Rate__c, VAT_Rate__c, Sales_Booking__c, Customer_Unit__c,
                Customer_Unit__r.Project__c, Customer_Unit__r.Project__r.Country__c,
                Customer_Unit__r.Project__r.Project_Currency__c,Immediate_Registration_fees__c
                FROM Customer_Unit_Other_Charges__c
                WHERE Sales_Booking__c IN :salesBookingIds AND Customer_Unit__r.Project__c IN :projectIds
                AND Charges_Name__c NOT IN: excludedOtherChargesList];
    }
    
    //Commented by Komal S
    /*public Invoice__c createDownPaymentInvoice(Payment_Line_Item__c pli, Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap, Map<Id,String> maptransIdSFName ) {

Map<String, Transaction_Type__c> transactionTypeMap = proj2transactionTypeMap.get(pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__c);

Transaction_Type__c tt;
if(transactionTypeMap!=null &&transactionTypeMap.size()>0){
tt = transactionTypeMap.containsKey(Samana_Constants.getTransactionTypeFromChargeName('DP,Installment'))?
transactionTypeMap.get(Samana_Constants.getTransactionTypeFromChargeName('DP,Installment')) : null;
if(tt != null){
maptransIdSFName.put(tt.Id,tt.Oracle_Transaction_Type_Name__c);
}
}
return new Invoice__c(
Invoice_Type__c = 'Invoice',
Sales_Booking__c = pli.Selected_Payment_Plan__r.Sales_Booking__c,
Currency__c = pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c,
Invoice_Description__c = pli.Installment__c,
Customer_Unit__c = pli.Selected_Payment_Plan__r.Customer_Unit__c,
Payment_Term__c = pli.Id,
DP_Invoice__c = true,
validated__c = true,
Is_Invoice_Related_To_Installment__c = true,
Invoice_Category__c = 'Actual',
Invoice_Due_Date__c = pli.Payment_Date__c ?? pli.Selected_Payment_Plan__r.Sales_Booking__r.Deal_Submission_Date__c,
GL_Date__c = System.today(),// pli.Payment_Date__c ?? pli.Selected_Payment_Plan__r.Sales_Booking__r.Deal_Submission_Date__c, // add today or previous
Billing_Date__c = System.today(),
Transaction_Type_Id__c = tt != null ? tt.Transaction_Type_ID__c:'',
Transaction_Type__c = tt != null ? tt.Id:null
);
}*/
    
    //Commented by Komal S
    /*public Invoice__c createOtherChargeInvoice(Customer_Unit_Other_Charges__c oc, Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap ,  Map<Id,String> maptransIdSFName ) {
Map<String, Transaction_Type__c> transactionTypeMap = proj2transactionTypeMap.get(oc.Customer_Unit__r.Project__c);
Transaction_Type__c tt;

if(transactionTypeMap != null && transactionTypeMap.size() > 0) {
// Add this special case for Registration Fees

if(oc.Charges_Name__c == 'Registration Fees') {
tt = transactionTypeMap.containsKey('Oqood Invoice') ?
transactionTypeMap.get('Oqood Invoice') : null;
} else {
tt = transactionTypeMap.containsKey(Samana_Constants.getTransactionTypeFromChargeName(oc.Charges_Name__c)) ?
transactionTypeMap.get(Samana_Constants.getTransactionTypeFromChargeName(oc.Charges_Name__c)) : null;
}


if(tt == null) {
tt = transactionTypeMap.containsKey('Other Charges Invoice (If any)') ?
transactionTypeMap.get('Other Charges Invoice (If any)') : null;
}
if(tt != null) {
maptransIdSFName.put(tt.Id, tt.Oracle_Transaction_Type_Name__c);
}
}
return new Invoice__c(
Invoice_Type__c = 'Invoice',
Sales_Booking__c = oc.Sales_Booking__c,
Currency__c = oc.Customer_Unit__r.Project__r.Project_Currency__c,
Invoice_Description__c = oc.Charges_Name__c,
Customer_Unit__c = oc.Customer_Unit__c,
Additional_Charges__c = oc.Id,
validated__c = true,
Invoice_Category__c = 'Actual',
Invoice_Due_Date__c = System.today(),
//Is_Invoice_Related_To_Installment__c = true,
GL_Date__c = System.today(),
Billing_Date__c = System.today(),
Transaction_Type_Id__c = tt != null ? tt.Transaction_Type_ID__c:'',
Transaction_Type__c = tt != null ? tt.Id:null
);
}*/
    
    //Commented by Komal S
    /*public void createDownPaymentInvoiceItem(
Invoice__c inv, Payment_Line_Item__c pli,
Map<Id, Map<String, Transaction_Type__c>> proj2transactionTypeMap,
List<Invoice_Item__c> items ,  Map<Id,String> maptransIdSFName
) {
if(pli == null) return;
Map<String, Transaction_Type__c> transactionTypeMap = proj2transactionTypeMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__r.Project__c);
String key = pli.Selected_Payment_Plan__r.Customer_Unit__r.Inventory__r.Usage_Type__c + 'Installment';

items.add(new Invoice_Item__c(
Invoice__c = inv.Id,
// VAT__c = transactionTypeMap.containsKey(key) ? transactionTypeMap.get(key).VAT_Rate__c : 0,
// Due_Amount_Number__c = pli.Due_Amount_Number__c?.setScale(
//     pli.Selected_Payment_Plan__r.Customer_Unit__r.Project__r.Country__c.contains('Oman') ? 3 : 2,
//     RoundingMode.HALF_UP
// ),
Due_Amount_Number__c = pli.Total_Amount_Incl_VAT__c,
Paid_Amount__c = pli.Paid_Amount_Number__c,
Description__c = pli.Payment_Milestone_Name__c,
Item_Type__c =maptransIdSFName.containsKey(inv.Transaction_Type__c )?maptransIdSFName.get(inv.Transaction_Type__c ):'Payment plan Invoices',

Currency__c = inv.Currency__c
));
}*/
    
    //added changes for admin fees requirement- jay (By Amar)
    /*public void createOtherChargeInvoiceItem(Invoice__c inv, List<Customer_Unit_Other_Charges__c> otherCharges,List<Invoice_Item__c> items ,  Map<Id,String> maptransIdSFName) {

for(Customer_Unit_Other_Charges__c oc : otherCharges) {  

items.add(new Invoice_Item__c(
Invoice__c = inv.Id,
VAT__c = oc.VAT_Rate__c,
Due_Amount_Number__c = oc.Amount__c?.setScale(2, RoundingMode.HALF_UP),
Description__c = oc.Charges_Name__c,
Item_Type__c = maptransIdSFName.containsKey(inv.Transaction_Type__c )?maptransIdSFName.get(inv.Transaction_Type__c ):'Other Charges Invoice (If any)',
Currency__c = inv.Currency__c,
Immediate_Registration_fees__c = oc.Immediate_Registration_fees__c //immediate registration fees added
));

}

}*///Commented by Komal S
    
    
    /*
private Set<Id> getSalesBookingIdsFromCase() {
Set<Id> salesBookingIds = new Set<Id>();
Set<Id> caseIds = new Set<Id>();

// Collect Case IDs where subject and status match the condition
for (Task tsk : recordNewList) {
if (tsk.Status == 'Completed'
&& tsk.Subject?.containsIgnoreCase('Check NOC Eligibility & Payment Verifications')
&& String.valueOf(tsk.WhatId.getSObjectType()) == 'Case') {
caseIds.add(tsk.WhatId);
}
}

// Query Existing_Sales_Booking__c from Case based on the collected Case IDs
if (!caseIds.isEmpty()) {
for (Case c : [
SELECT Sales_Booking__c 
FROM Case 
WHERE Id IN :caseIds AND Sales_Booking__c != NULL
]) {
salesBookingIds.add(c.Sales_Booking__c);
}
}

return salesBookingIds;
}
*/
    /*
private List<Customer_Unit_Other_Charges__c> getOtherChargesForAssignment(Set<Id> salesBookingIds) {
return [SELECT Id, Charges_Name__c, Other_Charge__c, Amount__c, Type__c, 
Rate__c, VAT_Rate__c, Sales_Booking__c, Customer_Unit__c,Customer_Unit__r.Project__r.Property_Status__c,
Customer_Unit__r.Project__c, Customer_Unit__r.Project__r.Country__c,
Customer_Unit__r.Project__r.Project_Currency__c,Other_Charge__r.CRM_Process__c,Other_Charge__r.Charges_Name__c
FROM Customer_Unit_Other_Charges__c
WHERE Sales_Booking__c IN :salesBookingIds AND Other_Charge__r.CRM_Process__c='Assignment' AND Other_Charge__r.Charges_Name__c ='NOC for Title Deed'];
}
*/
    /*
private Invoice__c createOtherChargeInvoiceForAssignment(Customer_Unit_Other_Charges__c oc) {
Invoice__c inv = new Invoice__c();
inv.Invoice_Type__c = 'Invoice';
inv.Sales_Booking__c = oc.Sales_Booking__c;
inv.Currency__c = oc.Customer_Unit__r.Project__r.Project_Currency__c;
inv.Invoice_Description__c = oc.Charges_Name__c;
inv.Customer_Unit__c = oc.Customer_Unit__c;
//   inv.Is_Invoice_Related_To_Installment__c = true;
inv.Additional_Charges__c = oc.Id;
inv.Invoice_Category__c = 'Actual';
inv.Invoice_Due_Date__c = System.today();
inv.GL_Date__c = System.today();
inv.Billing_Date__c = System.today();

return inv;
}
*/
    /*
public void createOtherChargeInvoiceItemForAssignment(Invoice__c inv, List<Customer_Unit_Other_Charges__c> otherCharges,
List<Invoice_Item__c> items) {
for(Customer_Unit_Other_Charges__c oc : otherCharges) {
if(oc.Id == inv.Additional_Charges__c) {
items.add(new Invoice_Item__c(
Invoice__c = inv.Id,
VAT__c = oc.VAT_Rate__c,
Due_Amount_Number__c = oc.Amount__c?.setScale(2, RoundingMode.HALF_UP),
Description__c = oc.Charges_Name__c,
Item_Type__c = oc.Charges_Name__c,
Currency__c = inv.Currency__c
));
break;
}
}
}

*/
    public void createInvoiceForNOCAndTitleDeedCharges(){
        Set<Id> caseIdsForNOC = new Set<Id>();
        Set<Id> caseIdsForDocs = new Set<Id>();
        Set<Id> caseIds = new Set<Id>();
        
        for (Task tsk : recordNewList) {
            if (tsk.Status == 'Completed' && tsk.Subject?.containsIgnoreCase('Check NOC Eligibility & Payment Verifications') && String.valueOf(tsk.WhatId.getSObjectType()) == 'Case') {
                caseIdsForNOC.add(tsk.WhatId);
            }
            if (tsk.Status == 'Completed' && tsk.Subject?.containsIgnoreCase('Verify 100% Payment and Issue NOC for Title Deed') && String.valueOf(tsk.WhatId.getSObjectType()) == 'Case') {
                caseIdsForDocs.add(tsk.WhatId);
            }
            caseIds.add(tsk.WhatId);
        }
        Map<String, Other_Charges_for_NOC__mdt> otherChargesNOCFee = getOtherChargesForNOC();
        Set<Id> projectIds = new Set<Id>();
        for (Case cs : [SELECT Sales_Booking__c, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Project__r.Project_Currency__c,Property_Status__c,Existing_Customer_Unit__r.Project__c FROM Case WHERE Id IN :caseIds AND Existing_Customer_Unit__r.Project__c != NULL]) {
           
            projectIds.add(cs.Existing_Customer_Unit__r.Project__c);
        }
        
        Map<String, Transaction_Type__c> transactionTypeMap = getTransactionTypeForNOC(projectIds);
        Map<Id, Case> caseDetailsForNOC = getCases(caseIdsForNOC);
        Map<Id, Case> caseDetailsForDocs = getCases(caseIdsForDocs);
        Map<String, Other_Charges_for_NOC__mdt> otherChargesMap = new Map<String, Other_Charges_for_NOC__mdt>();
        List<Invoice__c> invoiceListToInsert = new List<Invoice__c>();
        
        for (Case cs : caseDetailsForNOC.values()) {
            
            if (caseDetailsForNOC.get(cs.Id).Property_Status__c == 'Offplan') {
                Other_Charges_for_NOC__mdt noccharge = otherChargesNOCFee.get('NOC for BCC Not Received');
                Transaction_Type__c txansType = transactionTypeMap.get('NOC for resale');
              
                invoiceListToInsert.add(mapInvoiceRecords(noccharge,cs,txansType));
                otherChargesMap.put(noccharge.label,noccharge);
            }
            else if (caseDetailsForNOC.get(cs.Id).Property_Status__c == 'Ready') {
                Other_Charges_for_NOC__mdt noccharge = otherChargesNOCFee.get('NOC for BCC Received');
                Transaction_Type__c txansType = transactionTypeMap.get('NOC for resale');
           
                invoiceListToInsert.add(mapInvoiceRecords(noccharge,cs,txansType));
                otherChargesMap.put(noccharge.label,noccharge);
            }
        }
        for (Case cs : caseDetailsForDocs.values()) {
            if (caseDetailsForDocs.get(cs.Id).Property_Status__c == 'Ready') {
                Other_Charges_for_NOC__mdt noccharge = otherChargesNOCFee.get('NOC for Title Deed');
                Transaction_Type__c txansType = transactionTypeMap.get('NOC for Title Deed Invoice');
                invoiceListToInsert.add(mapInvoiceRecords(noccharge,cs,txansType));
                otherChargesMap.put(noccharge.label,noccharge);
            }
        }
        
        if (!invoiceListToInsert.isEmpty()) {
            insert invoiceListToInsert;
        }
        
        List<Invoice_Item__c> invoiceItemListToInsert = new List<Invoice_Item__c>();
        if (!invoiceListToInsert.isEmpty()) {
            for (Invoice__c inv : invoiceListToInsert) {
                Invoice_Item__c invItm = new Invoice_Item__c();
                invItm.Invoice__c = inv.Id;
                invItm.Due_Amount_Number__c = otherChargesMap.get(inv.Invoice_Description__c).NOC_Fee__c?.setScale(2, RoundingMode.HALF_UP);
                invItm.Description__c = otherChargesMap.get(inv.Invoice_Description__c).Label;
                invItm.Item_Type__c = otherChargesMap.get(inv.Invoice_Description__c).Label;
                invItm.Currency__c = inv.Currency__c;
                //invItm.Immediate_Registration_fees__c = otherChargesMap.get(inv.Invoice_Description__c).Immediate_Registration_fees__c; //Added for admin fees requirement
                invoiceItemListToInsert.add(invItm);
            }
        }
        
        if (!invoiceItemListToInsert.isEmpty()) {
            insert invoiceItemListToInsert;
        }
    }
    
    public Invoice__c mapInvoiceRecords(Other_Charges_for_NOC__mdt noccharge,Case cs,Transaction_Type__c txtyp) {
        
        Invoice__c inv = new Invoice__c();
        inv.Invoice_Type__c = 'Invoice';
        inv.Sales_Booking__c = cs.Sales_Booking__c;
        inv.Currency__c = cs.Existing_Customer_Unit__r.Project__r.Project_Currency__c;
        inv.Invoice_Description__c = noccharge.label;
        inv.Customer_Unit__c = cs.Existing_Customer_Unit__c;
        inv.Invoice_Category__c = 'Actual';
        inv.Is_Invoice_Related_To_Installment__c = true;
        inv.Transaction_Type__c  = txtyp.Id;
        inv.Invoice_Due_Date__c = System.today();
        inv.GL_Date__c = System.today();
        inv.Billing_Date__c = System.today();
        return inv; 
    }
    private Map<Id, Case> getCases(Set<Id> caseIds) {
        
        Map<Id, Case> caseDetailsMap = new Map<Id, Case>();
        
        // Query Cases and their related data
        if (!caseIds.isEmpty()) {
            for (Case c : [
                SELECT Sales_Booking__c, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Project__r.Project_Currency__c,Property_Status__c,Existing_Customer_Unit__r.Project__c
                FROM Case 
                WHERE Id IN :caseIds AND Sales_Booking__c != NULL
            ]) {
                caseDetailsMap.put(c.Id, c);
            }
        }
        
        return caseDetailsMap;
    }
    
    private Map<String, Other_Charges_for_NOC__mdt> getOtherChargesForNOC() {
        Map<String, Other_Charges_for_NOC__mdt> chargeMap = new Map<String, Other_Charges_for_NOC__mdt>();
        for (Other_Charges_for_NOC__mdt ocs : [SELECT Id, Label, Sales_Type__c, NOC_Fee__c FROM Other_Charges_for_NOC__mdt]) {
            chargeMap.put(ocs.Label, ocs);
        }
        return chargeMap;
    }
    
    private Map<String, Transaction_Type__c> getTransactionTypeForNOC(Set<Id> projectIds) {
        Map<String, Transaction_Type__c> ttMap = new Map<String, Transaction_Type__c>();
        for(Transaction_Type__c txType:[SELECT Id,SF_Transaction_Type_Name__c,Oracle_Transaction_Type_Name__c,Project__c,Transaction_Category__c FROM Transaction_Type__c WHERE Transaction_Category__c ='Invoice' AND Project__c IN: projectIds]){
            ttMap.put(txType.Oracle_Transaction_Type_Name__c,txType);
        }
        return ttMap;
    }
    
    /**
* Helper method to check if a sales booking already has a down payment invoice
*/
    @TestVisible
    private Boolean hasDownPaymentInvoice(List<Invoice__c> invoices) {
        if(invoices == null || invoices.isEmpty()) {
            return false;
        }
        
        for(Invoice__c inv : invoices) {
            if(inv.Invoice_Description__c == 'DP' && !inv.Cancelled__c) {
                return true;
            }
        }
        return false;
    } 
    
    @TestVisible
    private void CreateCreditMemosFromCases(){
        try{
            Set<Id> caseIdsToProcess = new Set<Id>();
            Set<Id> financeManagerCompletedCaseIds = new Set<Id>();
            Set<Id> rejectCaseIdsToProcess = new Set<Id>();
            for(Task objTask : recordNewList){
                Task oldTask = recordOldMap.get(objTask.Id);
               
                
                if(objTask.Status == 'Completed' && oldTask.Status != 'Completed' && objTask.Subject == 'Internal Audit Review' &&
                   objTask.Task_Type__c == 'Early Settlement Discount' && objTask.WhatId != null && 
                   String.valueOf(objTask.WhatId.getSObjectType()) == 'Case'){ //Create CM after Internal Audit Review completion for Early Settlement Discount.
                       caseIdsToProcess.add(objTask.WhatId);
                   }

                if(objTask.Status == 'Completed' && oldTask.Status != 'Completed' && objTask.Subject == 'Finance Manager Review' &&
                   objTask.Task_Type__c == 'Early Settlement Discount' && objTask.WhatId != null &&
                   String.valueOf(objTask.WhatId.getSObjectType()) == 'Case'){
                       financeManagerCompletedCaseIds.add(objTask.WhatId);
                   }
                 
                if(objTask.Status == 'Rejected' && oldTask.Status != 'Rejected' && objTask.Subject == 'CCO Approval' &&
                   objTask.Task_Type__c == 'Early Settlement Discount' && objTask.WhatId != null && 
                   String.valueOf(objTask.WhatId.getSObjectType()) == 'Case'){ //CCO Approval rejection by komal s
                       rejectCaseIdsToProcess.add(objTask.WhatId);
                   }
            }

            if(!financeManagerCompletedCaseIds.isEmpty()) {
                for(Case caseRecord : [
                    SELECT Id, Total_Eligible_Discount_Amount__c
                    FROM Case
                    WHERE Id IN :financeManagerCompletedCaseIds
                ]) {
                    if(caseRecord.Total_Eligible_Discount_Amount__c != null &&
                       caseRecord.Total_Eligible_Discount_Amount__c < 100000) {
                           caseIdsToProcess.add(caseRecord.Id);
                       }
                }
            }

            if(caseIdsToProcess.isEmpty() && rejectCaseIdsToProcess.isEmpty()) {
                
                return;
            }
            //Reverse credit memos and unapply transactions by komal S
            if(!rejectCaseIdsToProcess.isEmpty()) {
                List<Id> creditMemoIdList = new List<Id>();
                List<Credit_Memo__c> creditMemoToBeReversedList = [SELECT Id  FROM Credit_Memo__c WHERE Case__c IN :rejectCaseIdsToProcess];
                if(!creditMemoToBeReversedList.isEmpty()) {
                    for(Credit_Memo__c objCM: creditMemoToBeReversedList) {
                        creditMemoIdList.add(objCM.Id);
                    }
                    if(!creditMemoIdList.isEmpty()) {
                        ReverseCreditDebitMemoController.reverseMemo(creditMemoIdList); 
                    }
                }
                
                
            }
            if(!caseIdsToProcess.isEmpty()) {
                // Query cases with discount amount and customer unit
                List<Case> casesToProcess = [SELECT Id, Calculated_Eligible_Discount_Amount__c, Eligible_Discount__c,Sales_Booking__c,Existing_Customer_Unit__c FROM Case WHERE Id IN :caseIdsToProcess];
                
                
                //  list to hold new credit memos
                List<Credit_Memo__c> creditMemosToInsert = new List<Credit_Memo__c>();
                String applicableRecordTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Applicable').getRecordTypeId();
                
                for(Case c : casesToProcess){
                    Decimal discountAmount = 0; /*= c.Calculated_Eligible_Discount_Amount__c;*/
                    if(c.Calculated_Eligible_Discount_Amount__c == 0  && c.Eligible_Discount__c > 0){
                        discountAmount = c.Eligible_Discount__c;
                       
                    }else if(c.Calculated_Eligible_Discount_Amount__c > 0){
                        discountAmount = c.Calculated_Eligible_Discount_Amount__c;
                        
                    }
                    if(discountAmount == null || discountAmount <= 0){
                      
                        continue;
                    }
                    
                    Credit_Memo__c creditMemo = new Credit_Memo__c();
                    creditMemo.Case__c = c.Id;
                    creditMemo.Customer_Unit__c = c.Existing_Customer_Unit__c;
                    creditMemo.sales_Booking__c = c.Sales_Booking__c;
                    creditMemo.Credit_Amount_Number__c = discountAmount;
                    //creditMemo.Status__c = 'Open';
                    creditMemo.Credit_Memo_Date__c = System.today();
                    creditMemo.GL_Date__c = System.today();
                    creditMemo.Synch_Credit_Memo_to_Oracle__c = true;
                    creditMemo.Credit_Memo_Type__c = 'Early settlement Discount JV';
                    creditMemo.RecordTypeId = applicableRecordTypeId;
                    creditMemo.Transaction_Type1__c = 'Discount';
                    
                    creditMemosToInsert.add(creditMemo);
                    
                }
                
                if(!creditMemosToInsert.isEmpty()){
                    insert creditMemosToInsert;
                    
                } else {
                    
                }
            }
            
        } catch(Exception e){
            
        }
    }
    
    //validation on task completion if invoices are not generated for early settlement Discount - Amar Mishra
    @TestVisible
    private void checkIfCreateInvoiceFromCaseClicked(){
        Set<Id> caseIdsToCheck = new Set<Id>();
        Map<Id, Task> tasksToValidate = new Map<Id, Task>();
        
        //Collect Tasks that are being changed from not completed to completed with the required subject and type
        for (Task t : recordNewList) {
            Task oldTask = recordOldMap.get(t.Id);
            if (oldTask != null && oldTask.Status != 'Completed' && t.Status == 'Completed' && t.Subject == 'Early Settlement Discount Review'
                && t.Task_Type__c == 'Early Settlement Discount' && t.WhatId != null && String.valueOf(t.WhatId.getSObjectType()) == 'Case') {
                    caseIdsToCheck.add(t.WhatId);
                    tasksToValidate.put(t.Id, t);
                }
        }
        if (caseIdsToCheck.isEmpty()) {
            return; 
        }
        Map<Id, Case> relatedCases = new Map<Id, Case>([SELECT Id,(SELECT Id FROM Payment_Terms__r WHERE Invoice_Generated__c = false AND isProformaInvoiceGenerated__c = false),
                                                        Create_Invoices_for_Early_Settlement__c, Status FROM Case WHERE Id IN :caseIdsToCheck]);
        
        for (Id taskId : tasksToValidate.keySet()) {
            Task t = tasksToValidate.get(taskId);
            Case c = relatedCases.get(t.WhatId);
            if(c != null && c.Create_Invoices_for_Early_Settlement__c == true 
               && c.Status == 'Under Review Finance'
               && c.Payment_Terms__r != null && !c.Payment_Terms__r.isEmpty()){
                   
                   t.addError('Cannot complete this task because the related Case requires invoice creation and is under review by Finance department.');
               }
        }
        
    }
    
    public void validateTaskOwnerRefund(List<Task> newTaskList, Map<Id, Task> oldMap)
    {        
        List<String> recordTypeDevNames = AppSetting__mdt.getInstance('RecordTypeForTaskOwnership').Long_Text_Area_Value__c.split(',');
     
        List<Id> applicableRecordTypeList = new List<Id>();
     
        Map<String, Schema.RecordTypeInfo> rtInfoMap =
            Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName();
     
        for (String devName : recordTypeDevNames) {
            if (rtInfoMap.containsKey(devName)) {
                applicableRecordTypeList.add(
                    rtInfoMap.get(devName).getRecordTypeId()
                );
            }
        }
     
        Set<Id> queueOwnerIds = new Set<Id>();
     
        for (Task loopvar : newTaskList) {
            if (loopvar.OwnerId != null &&
                loopvar.OwnerId.getSObjectType() == Group.sObjectType) {
     
                queueOwnerIds.add(loopvar.OwnerId);
            }
        }
     
        Map<Id, Set<Id>> queueToUserIds = new Map<Id, Set<Id>>();
     
        if (!queueOwnerIds.isEmpty()) {
            for (GroupMember gm : [
                SELECT GroupId, UserOrGroupId
                FROM GroupMember
                WHERE GroupId IN :queueOwnerIds
            ]) {
                if (!queueToUserIds.containsKey(gm.GroupId)) {
                    queueToUserIds.put(gm.GroupId, new Set<Id>());
                }
     
                queueToUserIds.get(gm.GroupId).add(gm.UserOrGroupId);
            }
        }
     
        // Check Custom Permission
        Boolean hasCollectionTaskPermission =
            FeatureManagement.checkPermission('Bypass_Collection_Task_Assignment');
     
        for (Task loopvar : newTaskList) {
     
            Id ownerId = loopvar.OwnerId;
            Boolean isAllowed = false;
     
            if (!applicableRecordTypeList.contains(loopvar.RecordTypeId)) {
     
                isAllowed = true;
     
            } else if (ownerId == UserInfo.getUserId()) {
     
                isAllowed = true;
     
            } else if (
                queueToUserIds.containsKey(ownerId) &&
                queueToUserIds.get(ownerId).contains(UserInfo.getUserId())
            ) {
     
                isAllowed = true;
     
            } else if (
                loopvar.Assigned_Department__c.containsIgnoreCase('Collection') &&
                hasCollectionTaskPermission
            ) {
     
                isAllowed = true;
            }
     
            if (!isAllowed) {
                loopvar.addError(
                    'To update this Task, you should be an owner or part of Queue'
                );
            }
        }
    } 
    
    // Added by Vikas
    public class Request {
        @InvocableVariable(required=true)
        public Id caseId;
    }
    
    public class Response {
        @InvocableVariable
        public Decimal totalUnappliedAmount;
    }
    
    @InvocableMethod(label='Get Total Unapplied Amount for Case')
    public static List<Response> getTotalUnappliedAmount(List<Request> requests) {
        List<Response> results = new List<Response>();
        
        for (Request req : requests) {
            results.add(processCase(req.caseId));
        }
        
        return results;
    }
    
    private static Response processCase(Id caseId) {
        Response resp = new Response();
        resp.totalUnappliedAmount = 0;
        
        if (String.isBlank(caseId)) return resp;
        
        Case caseRecord = [
            SELECT Id, JSON_Data__c
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];
        
        if (String.isBlank(caseRecord.JSON_Data__c)) return resp;
        Set<Id> creditMemoIds = new Set<Id>();
        Set<Id> receiptIds = new Set<Id>();
        
        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseRecord.JSON_Data__c);
        
        for (Object obj : rawList) {
            Map<String, Object> entry = (Map<String, Object>) obj;
            
            if (entry.containsKey('CreditMemoId')) {
                creditMemoIds.add((String) entry.get('CreditMemoId'));
            }
            if (entry.containsKey('Id')) {  
                receiptIds.add((String) entry.get('Id'));
            }
        }
        
        if (!creditMemoIds.isEmpty()) {
            for (Credit_Memo__c cm : [
                SELECT Id, Unapplied_Amount__c
                FROM Credit_Memo__c
                WHERE Id IN :creditMemoIds
            ]) {
                resp.totalUnappliedAmount += (cm.Unapplied_Amount__c != null ? cm.Unapplied_Amount__c : 0);
            }
        }
        
        if (!receiptIds.isEmpty()) {
            for (Receipt__c r : [
                SELECT Id, Unapplied_Amount__c
                FROM Receipt__c
                WHERE Id IN :receiptIds
            ]) {
                resp.totalUnappliedAmount += (r.Unapplied_Amount__c != null ? r.Unapplied_Amount__c : 0);
            }
        }
        
        return resp;
    }
    
    // --- NEW METHOD FOR NOTIFYING USERS/GROUPS ON TASK REJECTION ---
    public void sendTaskRejectedNotification() {
        List<Task> rejectedTasks = new List<Task>();
        
        // Identify tasks changed to Rejected
        for (Task t : recordNewList) {
            Task oldTask = recordOldMap.get(t.Id);
            if (t.Status == 'Rejected' && oldTask.Status != 'Rejected') {
                rejectedTasks.add(t);
            }
        }
        
        if (rejectedTasks.isEmpty()) return;
        
        // Fetch the Custom Notification Type Id
        List<CustomNotificationType> notificationTypes = [
            SELECT Id, DeveloperName
            FROM CustomNotificationType
            WHERE DeveloperName = 'Task_Rejected_Notification' 
            LIMIT 1
        ];
        
        if (notificationTypes.isEmpty()) {
       
            return;
        }
        
        // Fetch the Public Group Id
        List<Group> targetGroups = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'Task_Rejection_Group' AND Type = 'Regular'
            LIMIT 1
        ];
        Id targetGroupId = targetGroups.isEmpty() ? null : targetGroups[0].Id;
        
        CustomNotificationType notificationType = notificationTypes[0];
        
        // Send notifications
        for (Task t : rejectedTasks) {
            Messaging.CustomNotification notification = new Messaging.CustomNotification();
            notification.setTitle('Task Rejected');
            notification.setBody('The task "' + (String.isBlank(t.Subject) ? 'Task' : t.Subject) + '" has been rejected. Click here to review.');
            notification.setNotificationTypeId(notificationType.Id);
            notification.setTargetId(t.Id); // Clicking notification opens the Task
            
            Set<String> recipients = new Set<String>();
            
            // 1. Notify the Public Group (Dynamic User Management)
            if (targetGroupId != null) {
                recipients.add(targetGroupId);
            }
            
            // 2. Notify the person who created the task
            if (String.isNotBlank(t.CreatedById)) {
                recipients.add(t.CreatedById);
            }
            
            // 3.  Notify the current owner
            if (String.isNotBlank(t.OwnerId)) {
                recipients.add(t.OwnerId);
            }
            
            if (!recipients.isEmpty()) {
                try {
                    notification.send(recipients);
                } catch (Exception e) {
                    
                }
            }
        }
    }
    
    // Added By Akshay - Validates that the Fund Transfer task cannot be closed if there is an open FT case
    public void validateFundTransferTaskClosure() {
        Set<Id> salesBookingIds = new Set<Id>();
        List<Task> tasksToCheck = new List<Task>();
        
        for (Task tsk : recordNewList) {
            Task oldTask = recordOldMap.get(tsk.Id);
            if (tsk.Status == 'Completed' && oldTask.Status != 'Completed' && 
                tsk.Subject != null && tsk.Subject.containsIgnoreCase('Fund Transfer') &&
                tsk.WhatId != null && String.valueOf(tsk.WhatId.getSObjectType()) == 'Sales_Booking__c') {
                    
                    salesBookingIds.add(tsk.WhatId);
                    tasksToCheck.add(tsk);
                }
        }
        
        if (salesBookingIds.isEmpty()) {
            return;
        }
        
        // Fetch open FT Cases for these sales bookings
        String statusLabel = System.Label.Closing_Values_For_Case;
        List<String> closedStatuses = new List<String>();
        if (String.isNotBlank(statusLabel)) {
            closedStatuses = statusLabel.split(',');
        } else {
            closedStatuses.add('Closed');
            closedStatuses.add('Rejected');
        }
        
        List<Case> openFTCases = [
            SELECT Id, Sales_Booking__c, New_Sales_Booking__c 
            FROM Case 
            WHERE RecordType.DeveloperName = 'Fund_Transfer' 
            AND Status NOT IN :closedStatuses
            AND (Sales_Booking__c IN :salesBookingIds OR New_Sales_Booking__c IN :salesBookingIds)
        ];
        
        Set<Id> bookingsWithOpenFTCase = new Set<Id>();
        for (Case c : openFTCases) {
            if (c.Sales_Booking__c != null) bookingsWithOpenFTCase.add(c.Sales_Booking__c);
            if (c.New_Sales_Booking__c != null) bookingsWithOpenFTCase.add(c.New_Sales_Booking__c);
        }
        
        for (Task tsk : tasksToCheck) {
            if (bookingsWithOpenFTCase.contains(tsk.WhatId)) {
                tsk.addError('The Fund Transfer task cannot be closed because there is an open Fund Transfer Case related to this booking.');
            }
        }
    }
}