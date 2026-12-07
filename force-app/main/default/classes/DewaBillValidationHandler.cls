/**
 * DewaBillValidationHandler
 * Two responsibilities:
 *   1. @AuraEnabled markDewaBillUploaded — called by dewaBillUpload LWC after file upload.
 *   2. validateOnTaskCompletion — blocks "Confirm DEWA & Collect Docs" Handover task
 *      completion unless Case.DEWA_Bill_Uploaded__c = true.
 *
 * Called from: TaskTriggerHandler.BeforeUpdateEvent() + dewaBillUpload LWC
 * Zero impact on any other task type, trigger context, or Apex class.
 */
public without sharing class DewaBillValidationHandler {

    private static final String TASK_SUBJECT_PREFIX = 'Confirm DEWA & Collect Docs';
    private static final String TASK_TYPE           = 'Handover';
    private static final String ERROR_MSG           =
        'Please upload the DEWA Bill document before completing this task.';

    // ─── LWC entry point ───

    @AuraEnabled
    public static void markDewaBillUploaded(Id caseId, Id contentVersionId) {
        if (caseId == null) throw new AuraHandledException('Case ID is required.');
        try {
            update new Case(Id = caseId, DEWA_Bill_Uploaded__c = true);

            if (contentVersionId != null) {
                // Tag the file description so it is identifiable in the Files list
                update new ContentVersion(Id = contentVersionId, Document_Type__c = 'DEWA Bill');

                // Resolve the ContentDocumentId and linked parent records
                ContentVersion cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersionId LIMIT 1];
                Case c = [SELECT Existing_Customer_Unit__c, Sales_Booking__c FROM Case WHERE Id = :caseId LIMIT 1];

                List<ContentDocumentLink> links = new List<ContentDocumentLink>();
                if (c.Existing_Customer_Unit__c != null) {
                    links.add(new ContentDocumentLink(
                        ContentDocumentId = cv.ContentDocumentId,
                        LinkedEntityId    = c.Existing_Customer_Unit__c,
                        ShareType         = 'V',
                        Visibility        = 'AllUsers'
                    ));
                }
                if (c.Sales_Booking__c != null) {
                    links.add(new ContentDocumentLink(
                        ContentDocumentId = cv.ContentDocumentId,
                        LinkedEntityId    = c.Sales_Booking__c,
                        ShareType         = 'V',
                        Visibility        = 'AllUsers'
                    ));
                }
                if (!links.isEmpty()) insert links;
            }
        } catch (Exception e) {
            throw new AuraHandledException('Failed to mark DEWA Bill as uploaded: ' + e.getMessage());
        }
    }

    // ─── Trigger entry point ───

    public static void validateOnTaskCompletion(List<Task> newTasks, Map<Id, Task> oldMap) {
        Set<Id> caseIds = new Set<Id>();

        for (Task tsk : newTasks) {
            if (isDewaBillTask(tsk) && isBeingCompleted(tsk, oldMap)) {
                caseIds.add(tsk.WhatId);
            }
        }
        if (caseIds.isEmpty()) return;

        Set<Id> caseIdsWithDoc = new Set<Id>();
        for (Case c : [SELECT Id FROM Case WHERE Id IN :caseIds AND DEWA_Bill_Uploaded__c = true]) {
            caseIdsWithDoc.add(c.Id);
        }

        for (Task tsk : newTasks) {
            if (isDewaBillTask(tsk)
                && isBeingCompleted(tsk, oldMap)
                && !caseIdsWithDoc.contains(tsk.WhatId)) {
                tsk.addError(ERROR_MSG);
            }
        }
    }

    // ─── Private helpers ───

    private static Boolean isDewaBillTask(Task tsk) {
        return tsk.WhatId != null
            && String.valueOf(tsk.WhatId.getSObjectType()) == 'Case'
            && tsk.Task_Type__c == TASK_TYPE
            && tsk.Subject != null
            && tsk.Subject.startsWith(TASK_SUBJECT_PREFIX);
    }

    private static Boolean isBeingCompleted(Task tsk, Map<Id, Task> oldMap) {
        return tsk.Status == 'Completed'
            && oldMap.get(tsk.Id).Status != 'Completed';
    }
}