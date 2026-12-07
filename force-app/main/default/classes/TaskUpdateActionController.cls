public with sharing class TaskUpdateActionController {
    private static final String SCREEN_DEFAULT_TASK_UPDATE = 'DEFAULT_TASK_UPDATE';
    private static final String SCREEN_RECEIPT_ALLOCATION_FINANCE_VERIFICATION = 'RECEIPT_ALLOCATION_FINANCE_VERIFICATION';
    private static final String SCREEN_RECEIPT_ALLOCATION_AML_SCREENING = 'RECEIPT_ALLOCATION_AML_SCREENING';
    private static final String SCREEN_RECEIPT_ALLOCATION_COMPLIANCE_EDD = 'RECEIPT_ALLOCATION_COMPLIANCE_EDD';
    private static final String SCREEN_RECEIPT_ALLOCATION_COMPLIANCE_SUFFICIENCY = 'RECEIPT_ALLOCATION_COMPLIANCE_SUFFICIENCY';
    private static final String THIRD_PARTY_DOCUMENT_TASK_SUBJECT = '3rd Party Documents Arrangement';
    private static final String TASK_UPDATE_STATUS_VALUES = 'Task_Update_Action_Status_Values';
    private static final String TASK_UPDATE_REJECT_REASON_VALUES = 'Task_Update_Action_Reject_Reason_Values';
    private static final String TASK_UPDATE_THIRD_PARTY_DOCUMENT_STATUS_VALUES =
        'Task_Third_Party_Doc_Status_Values';
    private static final String TASK_UPDATE_THIRD_PARTY_DOCUMENT_REJECT_REASON_VALUES =
        'Task_Third_Party_Doc_Reject_Reasons';

    @AuraEnabled(cacheable=true)
    public static TaskUpdateActionContext getTaskUpdateActionContext(String taskId) {
        try {
            Task taskRecord = [
                SELECT Id, Subject, Status, OwnerId, WhatId, Reason_to_Reject__c, Resolution_Comments__c
                FROM Task
                WHERE Id = :taskId
                LIMIT 1
            ];

            TaskUpdateActionContext context = new TaskUpdateActionContext();
            context.taskId = taskRecord.Id;
            context.taskSubject = taskRecord.Subject;
            context.currentStatus = taskRecord.Status;
            context.comments = (String) taskRecord.get('Resolution_Comments__c');
            context.reasonToReject = (String) taskRecord.get('Reason_to_Reject__c');
            context.canUpdate = hasPermissionToUpdateTask(taskRecord.OwnerId);
            if (taskRecord.WhatId != null && String.valueOf(taskRecord.WhatId).startsWith('500')) {
                Case caseRecord = [
                    SELECT Id, RecordType.DeveloperName, Third_Party__c, Customer_Representative_Name__c,
                        AML_Risk_Outcome__c, EDD_Documents__c, EDD_Sufficiency__c, Comments__c
                    FROM Case
                    WHERE Id = :taskRecord.WhatId
                    LIMIT 1
                ];

                context.caseId = caseRecord.Id;
                context.caseRecordTypeDeveloperName = caseRecord.RecordType.DeveloperName;
                context.thirdParty = caseRecord.Third_Party__c;
                context.thirdPartyName = caseRecord.Customer_Representative_Name__c;
                context.amlRiskOutcome = caseRecord.AML_Risk_Outcome__c;
                context.eddDocuments = caseRecord.EDD_Documents__c;
                context.eddSufficiency = caseRecord.EDD_Sufficiency__c;
                context.caseComments = caseRecord.Comments__c;
                context.screenType = getScreenType(
                    caseRecord.RecordType.DeveloperName,
                    taskRecord.Subject
                );
            } else {
                context.screenType = SCREEN_DEFAULT_TASK_UPDATE;
            }
            Boolean isDocumentsTask = isThirdPartyDocumentsTask(
                context.caseRecordTypeDeveloperName, taskRecord.Subject
            );
            List<String> statusValues = getConfiguredPicklistValues('Status');
            if (isDocumentsTask) {
                for (String extraStatus : getAppSettingValues(TASK_UPDATE_THIRD_PARTY_DOCUMENT_STATUS_VALUES)) {
                    if (!statusValues.contains(extraStatus)) {
                        statusValues.add(extraStatus);
                    }
                }
            }
            context.statusOptions = getPicklistOptions('Status', statusValues);
            List<String> rejectReasonValues = getConfiguredPicklistValues('Reason_to_Reject__c');
            if (isDocumentsTask) {
                for (String extraReason : getAppSettingValues(TASK_UPDATE_THIRD_PARTY_DOCUMENT_REJECT_REASON_VALUES)) {
                    if (!rejectReasonValues.contains(extraReason)) {
                        rejectReasonValues.add(extraReason);
                    }
                }
            }
            context.reasonToRejectOptions = getPicklistOptions('Reason_to_Reject__c', rejectReasonValues);
            context.amlRiskOutcomeOptions = getCasePicklistOptions('AML_Risk_Outcome__c');
            context.eddDocumentsOptions = getCasePicklistOptions('EDD_Documents__c');
            context.eddSufficiencyOptions = getCasePicklistOptions('EDD_Sufficiency__c');

            return context;
        } catch (Exception e) {
            throw new AuraHandledException('Error loading task update details: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static TaskUpdateResult updateTaskFromAction(
        String taskId,
        String status,
        String comments,
        String reasonToReject,
        Boolean thirdParty,
        String thirdPartyName,
        String amlRiskOutcome,
        String eddDocuments,
        String eddSufficiency
    ) {
        try {
            validateTaskUpdateRequest(status, comments, reasonToReject);

            Task taskToUpdate = [
                SELECT Id, Subject, Status, OwnerId, WhatId, Description,Assigned_Department__c
                FROM Task
                WHERE Id = :taskId
                LIMIT 1
            ];

            if (!hasPermissionToUpdateTask(taskToUpdate.OwnerId)) {
                throw new AuraHandledException('You do not have permission to update this task');
            }

            Case relatedCase;
            String screenType = SCREEN_DEFAULT_TASK_UPDATE;
            Boolean shouldUpdateThirdPartyOnCase = false;
            Boolean shouldUpdateCase = false;
            if (taskToUpdate.WhatId != null && String.valueOf(taskToUpdate.WhatId).startsWith('500')) {
                relatedCase = [
                    SELECT Id, RecordType.DeveloperName, Receipt__c, Third_Party__c, Customer_Representative_Name__c,
                        AML_Risk_Outcome__c, EDD_Documents__c, EDD_Sufficiency__c, Comments__c,
                        Existing_Customer_Unit__c, Sales_Booking__c
                    FROM Case
                    WHERE Id = :taskToUpdate.WhatId
                    LIMIT 1
                ];

                screenType = getScreenType(relatedCase.RecordType.DeveloperName, taskToUpdate.Subject);
                shouldUpdateThirdPartyOnCase = status == 'Completed'
                    && screenType == SCREEN_RECEIPT_ALLOCATION_FINANCE_VERIFICATION;
            }

            if (shouldUpdateThirdPartyOnCase) {
                if (thirdParty == true && String.isBlank(thirdPartyName)) {
                    throw new AuraHandledException('Third Party Name is required');
                }
                if (thirdPartyName != null && thirdPartyName.length() > 100) {
                    throw new AuraHandledException('Third Party Name cannot exceed 100 characters');
                }
                if (relatedCase.Receipt__c == null) {
                    throw new AuraHandledException('Receipt is not linked to this case');
                }

                String trimmedThirdPartyName = thirdPartyName != null ? thirdPartyName.trim() : null;
                Receipt__c relatedReceipt = new Receipt__c(
                    Id = relatedCase.Receipt__c,
                    Third_Party__c = thirdParty == true ? 'Yes' : 'No',
                    Third_Party_Customer_Name__c = thirdParty == true ? trimmedThirdPartyName : null
                );
                if (relatedCase.Existing_Customer_Unit__c != null) {
                    relatedReceipt.Customer_Unit__c = relatedCase.Existing_Customer_Unit__c;
                }
                if (relatedCase.Sales_Booking__c != null) {
                    relatedReceipt.Sales_Booking__c = relatedCase.Sales_Booking__c;
                }
                update relatedReceipt;

                relatedCase.Third_Party__c = thirdParty == true;
                relatedCase.Customer_Representative_Name__c = thirdParty == true ? trimmedThirdPartyName : null;
                shouldUpdateCase = true;
            }

            if (status == 'Completed' && relatedCase != null) {
                if (screenType == SCREEN_RECEIPT_ALLOCATION_AML_SCREENING) {
                    if (String.isBlank(amlRiskOutcome)) {
                        throw new AuraHandledException('AML Risk Outcome is required');
                    }
                    relatedCase.AML_Risk_Outcome__c = amlRiskOutcome;
                    shouldUpdateCase = true;

                } else if (screenType == SCREEN_RECEIPT_ALLOCATION_COMPLIANCE_EDD) {
                    if (String.isBlank(eddDocuments)) {
                        throw new AuraHandledException('EDD Documents is required');
                    }
                    relatedCase.EDD_Documents__c = eddDocuments;
                    relatedCase.Comments__c = comments;
                    shouldUpdateCase = true;

                } else if (screenType == SCREEN_RECEIPT_ALLOCATION_COMPLIANCE_SUFFICIENCY) {
                    if (String.isBlank(eddSufficiency)) {
                        throw new AuraHandledException('EDD Sufficiency is required');
                    }
                    relatedCase.EDD_Sufficiency__c = eddSufficiency;
                    shouldUpdateCase = true;
                    
                }
            }
             if (status == 'Rejected'
                && relatedCase != null
                && relatedCase.Receipt__c != null) {
                Receipt__c receiptToUpdate = new Receipt__c(Id = relatedCase.Receipt__c);
                receiptToUpdate.put('RA_Rejected_By__c', taskToUpdate.Assigned_Department__c);
                receiptToUpdate.Rejection_Reason__c = reasonToReject;
                update receiptToUpdate;
            }

            if (status == 'Rejected' && relatedCase != null) {
                relatedCase.Rejection_Reason__c = reasonToReject;
                shouldUpdateCase = true;
            }

            if (shouldUpdateCase) {
                update relatedCase;
            }

            taskToUpdate.Status = status;
            taskToUpdate.Description = comments;
            taskToUpdate.put('Resolution_Comments__c', comments);
            taskToUpdate.put('Reason_to_Reject__c', status == 'Rejected' ? reasonToReject : null);
            update taskToUpdate;

            TaskUpdateResult result = new TaskUpdateResult();
            result.success = true;
            result.message = 'Task updated successfully';
            return result;
        } catch (AuraHandledException e) {
            throw e;
        } catch (DmlException e) {
            throw new AuraHandledException(getCleanDmlMessage(e));
        } catch (Exception e) {
            throw new AuraHandledException('Error updating task: ' + e.getMessage());
        }
    }

    private static Boolean hasPermissionToUpdateTask(Id taskOwnerId) {
        Id currentUserId = UserInfo.getUserId();
        if (taskOwnerId == currentUserId) {
            return true;
        }

        List<Group> queueGroups = [
            SELECT Id
            FROM Group
            WHERE Id = :taskOwnerId
            AND Type IN ('Queue', 'Regular')
            LIMIT 1
        ];

        if (queueGroups.isEmpty()) {
            return false;
        }

        return [
            SELECT COUNT()
            FROM GroupMember
            WHERE GroupId = :taskOwnerId
            AND UserOrGroupId = :currentUserId
        ] > 0;
    }

    private static void validateTaskUpdateRequest(String status, String comments, String reasonToReject) {
        if (String.isBlank(status)) {
            throw new AuraHandledException('Status is required');
        }
        if (String.isBlank(comments)) {
            throw new AuraHandledException('Comments are required');
        }
        if (status == 'Rejected' && String.isBlank(reasonToReject)) {
            throw new AuraHandledException('Reason to Reject is required');
        }
    }

    private static String getScreenType(String caseRecordTypeDeveloperName, String taskSubject) {
        if (caseRecordTypeDeveloperName == 'Receipt_Allocation') {
            if (taskSubject == 'Finance Verification') {
                return SCREEN_RECEIPT_ALLOCATION_FINANCE_VERIFICATION;
            }
            if (taskSubject == 'AML Screening') {
                return SCREEN_RECEIPT_ALLOCATION_AML_SCREENING;
            }
            if (taskSubject == 'Compliance Review - EDD') {
                return SCREEN_RECEIPT_ALLOCATION_COMPLIANCE_EDD;
            }
            if (taskSubject == 'Compliance Review - Sufficiency') {
                return SCREEN_RECEIPT_ALLOCATION_COMPLIANCE_SUFFICIENCY;
            }
        }
        return SCREEN_DEFAULT_TASK_UPDATE;
    }

    private static Boolean isThirdPartyDocumentsTask(String caseRecordTypeDeveloperName, String taskSubject) {
        return caseRecordTypeDeveloperName == 'Receipt_Allocation'
            && taskSubject == THIRD_PARTY_DOCUMENT_TASK_SUBJECT;
    }

    private static List<PicklistOption> getPicklistOptions(String fieldApiName) {
        return getPicklistOptions(fieldApiName, getConfiguredPicklistValues(fieldApiName));
    }

    private static List<PicklistOption> getPicklistOptions(String fieldApiName, List<String> configuredValues) {
        List<PicklistOption> options = new List<PicklistOption>();
        Map<String, Schema.SObjectField> taskFields = Schema.SObjectType.Task.fields.getMap();
        if (!taskFields.containsKey(fieldApiName)) {
            return options;
        }

        if (configuredValues.isEmpty()) {
            return options;
        }

        Map<String, Schema.PicklistEntry> activePicklistEntriesByValue = new Map<String, Schema.PicklistEntry>();
        for (Schema.PicklistEntry entry : taskFields.get(fieldApiName).getDescribe().getPicklistValues()) {
            if (entry.isActive()) {
                activePicklistEntriesByValue.put(entry.getValue(), entry);
            }
        }

        for (String configuredValue : configuredValues) {
            if (activePicklistEntriesByValue.containsKey(configuredValue)) {
                Schema.PicklistEntry entry = activePicklistEntriesByValue.get(configuredValue);
                options.add(createPicklistOption(entry.getLabel(), entry.getValue()));
            }
        }
        return options;
    }

    private static List<String> getConfiguredPicklistValues(String fieldApiName) {
        if (fieldApiName == 'Status') {
            return getAppSettingValues(TASK_UPDATE_STATUS_VALUES);
        }
        if (fieldApiName == 'Reason_to_Reject__c') {
            return getAppSettingValues(TASK_UPDATE_REJECT_REASON_VALUES);
        }
        return new List<String>();
    }

    private static List<String> getAppSettingValues(String developerName) {
        AppSetting__mdt setting = AppSetting__mdt.getInstance(developerName);
        if (setting == null) {
            return new List<String>();
        }
        return parseConfiguredValues(setting.Long_Text_Area_Value__c);
    }

    private static List<String> parseConfiguredValues(String configuredText) {
        List<String> configuredValues = new List<String>();
        if (String.isBlank(configuredText)) {
            return configuredValues;
        }

        Set<String> addedValues = new Set<String>();
        for (String rawValue : configuredText.split('\\r?\\n')) {
            String configuredValue = rawValue != null ? rawValue.trim() : null;
            if (!String.isBlank(configuredValue) && !addedValues.contains(configuredValue)) {
                configuredValues.add(configuredValue);
                addedValues.add(configuredValue);
            }
        }
        return configuredValues;
    }

    private static List<PicklistOption> getCasePicklistOptions(String fieldApiName) {
        List<PicklistOption> options = new List<PicklistOption>();
        Map<String, Schema.SObjectField> caseFields = Schema.SObjectType.Case.fields.getMap();
        if (!caseFields.containsKey(fieldApiName)) {
            return options;
        }

        for (Schema.PicklistEntry entry : caseFields.get(fieldApiName).getDescribe().getPicklistValues()) {
            if (entry.isActive()) {
                options.add(createPicklistOption(entry.getLabel(), entry.getValue()));
            }
        }
        return options;
    }

    private static PicklistOption createPicklistOption(String label, String value) {
        PicklistOption option = new PicklistOption();
        option.label = label;
        option.value = value;
        return option;
    }

    @TestVisible
    private static String cleanDmlMessage(String message) {
        if (String.isBlank(message)) {
            return message;
        }

        Integer validationIndex = message.indexOf('FIELD_CUSTOM_VALIDATION_EXCEPTION,');
        if (validationIndex >= 0) {
            message = message.substring(validationIndex + 'FIELD_CUSTOM_VALIDATION_EXCEPTION,'.length()).trim();
        }

        if (message.endsWith(': []')) {
            message = message.substring(0, message.length() - 4).trim();
        }

        return message;
    }

    private static String getCleanDmlMessage(DmlException e) {
        if (e.getNumDml() == 0) {
            return e.getMessage();
        }

        String message = e.getDmlMessage(0);
        if (String.isBlank(message)) {
            return e.getMessage();
        }

        return cleanDmlMessage(message);
    }

    public class TaskUpdateActionContext {
        @AuraEnabled public String taskId;
        @AuraEnabled public String taskSubject;
        @AuraEnabled public String currentStatus;
        @AuraEnabled public String comments;
        @AuraEnabled public String reasonToReject;
        @AuraEnabled public String caseId;
        @AuraEnabled public String caseRecordTypeDeveloperName;
        @AuraEnabled public String screenType;
        @AuraEnabled public Boolean thirdParty;
        @AuraEnabled public String thirdPartyName;
        @AuraEnabled public String amlRiskOutcome;
        @AuraEnabled public String eddDocuments;
        @AuraEnabled public String eddSufficiency;
        @AuraEnabled public String caseComments;
        @AuraEnabled public Boolean canUpdate;
        @AuraEnabled public List<PicklistOption> statusOptions;
        @AuraEnabled public List<PicklistOption> reasonToRejectOptions;
        @AuraEnabled public List<PicklistOption> amlRiskOutcomeOptions;
        @AuraEnabled public List<PicklistOption> eddDocumentsOptions;
        @AuraEnabled public List<PicklistOption> eddSufficiencyOptions;
    }

    public class TaskUpdateResult {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String message;
    }

    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
    }
}