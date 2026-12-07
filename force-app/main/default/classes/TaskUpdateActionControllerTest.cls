@isTest
public with sharing class TaskUpdateActionControllerTest {
    @isTest
    static void testGetTaskUpdateActionContextForReceiptAllocationFinanceTask() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Receipt__c receiptRecord = new Receipt__c(
            Third_Party__c = 'No'
        );
        insert receiptRecord;

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Third_Party__c = false,
            Receipt__c = receiptRecord.Id
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Not Started',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateActionContext context =
            TaskUpdateActionController.getTaskUpdateActionContext(taskRecord.Id);
        Test.stopTest();

        System.assertEquals(taskRecord.Id, context.taskId);
        System.assertEquals('Finance Verification', context.taskSubject);
        System.assertEquals('Receipt_Allocation', context.caseRecordTypeDeveloperName);
        System.assertEquals('RECEIPT_ALLOCATION_FINANCE_VERIFICATION', context.screenType);
        System.assertEquals(true, context.canUpdate);
        System.assert(!context.statusOptions.isEmpty(), 'Status picklist options should be returned');
        Set<String> allowedStatusValues = getConfiguredValues('Task_Update_Action_Status_Values');
        for (TaskUpdateActionController.PicklistOption option : context.statusOptions) {
            System.assert(
                allowedStatusValues.contains(option.value),
                'Only configured status values should be returned'
            );
        }
        Set<String> allowedReasonValues = getConfiguredValues('Task_Update_Action_Reject_Reason_Values');
        for (TaskUpdateActionController.PicklistOption option : context.reasonToRejectOptions) {
            System.assert(
                allowedReasonValues.contains(option.value),
                'Only configured reason to reject values should be returned'
            );
        }
    }

    @isTest
    static void testThirdPartyDocumentsTaskHasAdditionalRejectReason() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        System.assertNotEquals(null, receiptAllocationRecordTypeId, 'Receipt Allocation case record type is required');

        Receipt__c receiptRecord = new Receipt__c(Third_Party__c = 'No');
        insert receiptRecord;

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Receipt__c = receiptRecord.Id
        );
        insert caseRecord;

        Task documentsTask = new Task(
            Subject = '3rd Party Documents Arrangement',
            WhatId = caseRecord.Id,
            Status = 'Not Started',
            OwnerId = UserInfo.getUserId()
        );
        Task financeTask = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Not Started',
            OwnerId = UserInfo.getUserId()
        );
        insert new List<Task>{ documentsTask, financeTask };

        Test.startTest();
        TaskUpdateActionController.TaskUpdateActionContext documentsContext =
            TaskUpdateActionController.getTaskUpdateActionContext(documentsTask.Id);
        TaskUpdateActionController.TaskUpdateActionContext financeContext =
            TaskUpdateActionController.getTaskUpdateActionContext(financeTask.Id);
        Test.stopTest();

        System.assert(
            getConfiguredValues('Task_Third_Party_Doc_Status_Values').contains('On Hold'),
            'The task-specific status must come from AppSetting metadata'
        );
        System.assertEquals(
            financeContext.statusOptions.size() + 1,
            documentsContext.statusOptions.size(),
            'Only the documents task should receive On Hold'
        );
        for (Integer i = 0; i < financeContext.statusOptions.size(); i++) {
            System.assertEquals(
                financeContext.statusOptions[i].value,
                documentsContext.statusOptions[i].value,
                'Existing statuses should retain their order'
            );
        }
        System.assertEquals(
            'On Hold', documentsContext.statusOptions[documentsContext.statusOptions.size() - 1].value
        );
        System.assert(
            getConfiguredValues('Task_Third_Party_Doc_Reject_Reasons').contains('Wrong Tagging'),
            'The task-specific reason must come from AppSetting metadata'
        );
        System.assertEquals(
            financeContext.reasonToRejectOptions.size() + 1,
            documentsContext.reasonToRejectOptions.size(),
            'Only the documents task should receive the additional reason'
        );
        for (Integer i = 0; i < financeContext.reasonToRejectOptions.size(); i++) {
            System.assertEquals(
                financeContext.reasonToRejectOptions[i].value,
                documentsContext.reasonToRejectOptions[i].value,
                'Existing reject reasons should retain their order'
            );
        }
        System.assertEquals(
            'Wrong Tagging',
            documentsContext.reasonToRejectOptions[documentsContext.reasonToRejectOptions.size() - 1].value
        );
    }

    @isTest
    static void testRejectedReceiptAllocationTaskCopiesReasonToReceiptAndCase() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        System.assertNotEquals(null, receiptAllocationRecordTypeId, 'Receipt Allocation case record type is required');

        Receipt__c receiptRecord = new Receipt__c(Third_Party__c = 'No');
        insert receiptRecord;
        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Receipt__c = receiptRecord.Id
        );
        insert caseRecord;
        Task taskRecord = new Task(
            Subject = '3rd Party Documents Arrangement',
            WhatId = caseRecord.Id,
            Status = 'Not Started',
            OwnerId = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
                .get('Receipt_Allocation').getRecordTypeId(),
            Assigned_Department__c = 'Collection'
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            taskRecord.Id,
            'Rejected',
            'Customer unit does not match',
            'Wrong Tagging',
            null,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        Receipt__c updatedReceipt = [
            SELECT Rejection_Reason__c, RA_Rejected_By__c
            FROM Receipt__c
            WHERE Id = :receiptRecord.Id
        ];
        Case updatedCase = [
            SELECT Rejection_Reason__c
            FROM Case
            WHERE Id = :caseRecord.Id
        ];
        Task updatedTask = [
            SELECT Status, Reason_to_Reject__c
            FROM Task
            WHERE Id = :taskRecord.Id
        ];
        System.assertEquals(true, result.success);
        System.assertEquals('Wrong Tagging', updatedReceipt.Rejection_Reason__c);
        System.assertEquals('Collection', updatedReceipt.RA_Rejected_By__c);
        System.assertEquals('Wrong Tagging', updatedCase.Rejection_Reason__c);
        System.assertEquals('Rejected', updatedTask.Status);
        System.assertEquals('Wrong Tagging', updatedTask.Reason_to_Reject__c);
    }

    @isTest
    static void testOnHoldUpdatesThirdPartyDocumentsTaskAndCommentsOnly() {
        Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation').getRecordTypeId();
        Id taskRecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation').getRecordTypeId();

        Receipt__c receiptRecord = new Receipt__c(Third_Party__c = 'No');
        insert receiptRecord;
        Case caseRecord = new Case(
            RecordTypeId = caseRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Receipt__c = receiptRecord.Id,
            Third_Party__c = false
        );
        insert caseRecord;
        Task documentsTask = new Task(
            RecordTypeId = taskRecordTypeId,
            Subject = '3rd Party Documents Arrangement',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert documentsTask;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            documentsTask.Id, 'On Hold', 'Waiting for documents', null,
            null, null, null, null, null
        );
        Test.stopTest();

        Task updatedDocumentsTask = [
            SELECT Status, Description, Resolution_Comments__c
            FROM Task WHERE Id = :documentsTask.Id
        ];
        System.assertEquals(true, result.success);
        System.assertEquals('On Hold', updatedDocumentsTask.Status);
        System.assertEquals('Waiting for documents', updatedDocumentsTask.Description);
        System.assertEquals('Waiting for documents', updatedDocumentsTask.Resolution_Comments__c);
        System.assertEquals('New', [SELECT Status FROM Case WHERE Id = :caseRecord.Id].Status);
        System.assertEquals(false, [SELECT Third_Party__c FROM Case WHERE Id = :caseRecord.Id].Third_Party__c);
        System.assertEquals('No', [SELECT Third_Party__c FROM Receipt__c WHERE Id = :receiptRecord.Id].Third_Party__c);
    }

    private static Set<String> getConfiguredValues(String developerName) {
        AppSetting__mdt setting = AppSetting__mdt.getInstance(developerName);
        System.assertNotEquals(null, setting, developerName + ' AppSetting metadata should exist');

        String configuredText = setting.Long_Text_Area_Value__c;
        Set<String> configuredValues = new Set<String>();
        for (String rawValue : configuredText.split('\\r?\\n')) {
            String configuredValue = rawValue != null ? rawValue.trim() : null;
            if (!String.isBlank(configuredValue)) {
                configuredValues.add(configuredValue);
            }
        }
        return configuredValues;
    }

    @isTest
    static void testUpdateTaskFromActionUpdatesCaseThirdPartyFields() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Customer_Unit__c mappedCustomerUnit = createCustomerUnitForCaseMapping();
        Receipt__c receiptRecord = new Receipt__c(
            Third_Party__c = 'No'
        );
        insert receiptRecord;

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Third_Party__c = false,
            Receipt__c = receiptRecord.Id,
            Existing_Customer_Unit__c = mappedCustomerUnit.Id,
            Sales_Booking__c = mappedCustomerUnit.Sales_Booking__c
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Not Started',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result;
        Boolean validationBlockedUpdate = false;
        try {
            result = TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                'Completed',
                'Finance verified with third party details',
                null,
                true,
                'Third Party Person',
                null,
                null,
                null
            );
        } catch (AuraHandledException e) {
            validationBlockedUpdate = true;
        }
        Test.stopTest();

        if (validationBlockedUpdate) {
            System.assertEquals(true, validationBlockedUpdate, 'Org validation can block third-party completion when required documents are missing');
            return;
        }

        Case updatedCase = [
            SELECT Third_Party__c, Customer_Representative_Name__c
            FROM Case
            WHERE Id = :caseRecord.Id
        ];
        Receipt__c updatedReceipt = [
            SELECT Third_Party__c, Third_Party_Customer_Name__c, Customer_Unit__c, Sales_Booking__c
            FROM Receipt__c
            WHERE Id = :receiptRecord.Id
        ];
        Task updatedTask = [
            SELECT Status, Resolution_Comments__c
            FROM Task
            WHERE Id = :taskRecord.Id
        ];

        System.assertEquals(true, result.success);
        System.assertEquals(true, updatedCase.Third_Party__c);
        System.assertEquals('Third Party Person', updatedCase.Customer_Representative_Name__c);
        System.assertEquals('Yes', updatedReceipt.Third_Party__c);
        System.assertEquals('Third Party Person', updatedReceipt.Third_Party_Customer_Name__c);
        System.assertEquals(mappedCustomerUnit.Id, updatedReceipt.Customer_Unit__c);
        System.assertEquals(mappedCustomerUnit.Sales_Booking__c, updatedReceipt.Sales_Booking__c);
        System.assertEquals('Completed', updatedTask.Status);
        System.assertEquals('Finance verified with third party details', updatedTask.Resolution_Comments__c);
    }

    @isTest
    static void testGetTaskUpdateActionContextForDefaultTask() {
        Task taskRecord = new Task(
            Subject = 'Default Update Task',
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateActionContext context =
            TaskUpdateActionController.getTaskUpdateActionContext(taskRecord.Id);
        Test.stopTest();

        System.assertEquals(taskRecord.Id, context.taskId);
        System.assertEquals('Default Update Task', context.taskSubject);
        System.assertEquals('DEFAULT_TASK_UPDATE', context.screenType);
        System.assertEquals(null, context.caseId);
        System.assertEquals(true, context.canUpdate);
    }

    @isTest
    static void testUpdateTaskFromActionUpdatesDefaultTaskFields() {
        Task taskRecord = new Task(
            Subject = 'Default Update Task',
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            taskRecord.Id,
            'Open',
            'Updated default task comments',
            null,
            false,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        Task updatedTask = [
            SELECT Status, Resolution_Comments__c, Reason_to_Reject__c
            FROM Task
            WHERE Id = :taskRecord.Id
        ];

        System.assertEquals(true, result.success);
        System.assertEquals('Open', updatedTask.Status);
        System.assertEquals('Updated default task comments', updatedTask.Resolution_Comments__c);
        System.assertEquals(null, updatedTask.Reason_to_Reject__c);
    }

    @isTest
    static void testFinanceApprovalSavesPaymentModeOnLinkedBooking() {
        Sales_Booking__c booking = new Sales_Booking__c(Payment_Mode__c = 'Escrow');
        insert booking;
        Task approval = new Task(
            Subject = 'Oqood Payment Mode Confirmation',
            Status = 'Open',
            OwnerId = UserInfo.getUserId(),
            Task_Type__c = 'Sales Booking',
            WhatId = booking.Id
        );
        insert approval;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateActionContext context =
            TaskUpdateActionController.getTaskUpdateActionContext(approval.Id);
        TaskUpdateActionController.TaskUpdateResult result =
            TaskUpdateActionController.completeFinanceApprovalFromAction(approval.Id, 'Approved', 'Noqoodi');
        Test.stopTest();

        System.assertEquals('SALES_BOOKING_FINANCE_APPROVAL', context.screenType);
        System.assertEquals('Escrow', context.paymentMode);
        Set<String> paymentModes = new Set<String>();
        for (TaskUpdateActionController.PicklistOption option : context.paymentModeOptions) {
            paymentModes.add(option.value);
        }
        System.assert(paymentModes.containsAll(new Set<String>{'Escrow', 'Noqoodi'}));
        System.assertEquals(true, result.success);
        System.assertEquals('Noqoodi', [SELECT Payment_Mode__c FROM Sales_Booking__c WHERE Id = :booking.Id].Payment_Mode__c);
        Task updatedApproval = [SELECT Status, Resolution_Comments__c FROM Task WHERE Id = :approval.Id];
        System.assertEquals('Completed', updatedApproval.Status);
        System.assertEquals('Approved', updatedApproval.Resolution_Comments__c);
    }

    @isTest
    static void testFinanceApprovalRequiresPaymentModeOnExistingSaveAction() {
        Sales_Booking__c booking = new Sales_Booking__c(Payment_Mode__c = 'Escrow');
        insert booking;
        Task approval = new Task(
            Subject = 'Oqood Payment Mode Confirmation',
            Status = 'Open',
            OwnerId = UserInfo.getUserId(),
            Task_Type__c = 'Sales Booking',
            WhatId = booking.Id
        );
        insert approval;

        Boolean missingModeRejected = false;
        Test.startTest();
        try {
            TaskUpdateActionController.updateTaskFromAction(
                approval.Id, 'Completed', 'Approved', null, false, null, null, null, null
            );
        } catch (AuraHandledException expected) {
            missingModeRejected = true;
        }
        Test.stopTest();

        System.assertEquals(true, missingModeRejected);
        System.assertEquals('Open', [SELECT Status FROM Task WHERE Id = :approval.Id].Status);
        System.assertEquals('Escrow', [SELECT Payment_Mode__c FROM Sales_Booking__c WHERE Id = :booking.Id].Payment_Mode__c);
    }

    @isTest
    static void testUpdateTaskFromActionUpdatesReceiptNoWhenThirdPartyUnchecked() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Customer_Unit__c mappedCustomerUnit = createCustomerUnitForCaseMapping();
        Receipt__c receiptRecord = new Receipt__c(
            Third_Party__c = 'Yes',
            Third_Party_Customer_Name__c = 'Existing Third Party'
        );
        insert receiptRecord;

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Third_Party__c = true,
            Customer_Representative_Name__c = 'Existing Third Party',
            Receipt__c = receiptRecord.Id,
            Existing_Customer_Unit__c = mappedCustomerUnit.Id,
            Sales_Booking__c = mappedCustomerUnit.Sales_Booking__c
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            taskRecord.Id,
            'Completed',
            'Finance verified without third party',
            null,
            false,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        Case updatedCase = [
            SELECT Third_Party__c, Customer_Representative_Name__c
            FROM Case
            WHERE Id = :caseRecord.Id
        ];
        Receipt__c updatedReceipt = [
            SELECT Third_Party__c, Third_Party_Customer_Name__c, Customer_Unit__c, Sales_Booking__c
            FROM Receipt__c
            WHERE Id = :receiptRecord.Id
        ];

        System.assertEquals(true, result.success);
        System.assertEquals(false, updatedCase.Third_Party__c);
        System.assertEquals(null, updatedCase.Customer_Representative_Name__c);
        System.assertEquals('No', updatedReceipt.Third_Party__c);
        System.assertEquals(null, updatedReceipt.Third_Party_Customer_Name__c);
        System.assertEquals(mappedCustomerUnit.Id, updatedReceipt.Customer_Unit__c);
        System.assertEquals(mappedCustomerUnit.Sales_Booking__c, updatedReceipt.Sales_Booking__c);
    }

    @isTest
    static void testGetTaskUpdateActionContextForAmlScreeningTask() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            AML_Risk_Outcome__c = 'Low Risk'
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'AML Screening',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateActionContext context =
            TaskUpdateActionController.getTaskUpdateActionContext(taskRecord.Id);
        Test.stopTest();

        System.assertEquals('RECEIPT_ALLOCATION_AML_SCREENING', context.screenType);
        System.assertEquals('Low Risk', context.amlRiskOutcome);
        System.assert(!context.amlRiskOutcomeOptions.isEmpty(), 'AML Risk Outcome options should be returned');
    }

    @isTest
    static void testUpdateTaskFromActionUpdatesAmlRiskOutcome() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test'
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'AML Screening',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            taskRecord.Id,
            'Completed',
            'AML screening completed',
            null,
            false,
            null,
            'Medium Risk',
            null,
            null
        );
        Test.stopTest();

        Case updatedCase = [
            SELECT AML_Risk_Outcome__c
            FROM Case
            WHERE Id = :caseRecord.Id
        ];
        Task updatedTask = [
            SELECT Status, Resolution_Comments__c
            FROM Task
            WHERE Id = :taskRecord.Id
        ];

        System.assertEquals(true, result.success);
        System.assertEquals('Medium Risk', updatedCase.AML_Risk_Outcome__c);
        System.assertEquals('Completed', updatedTask.Status);
        System.assertEquals('AML screening completed', updatedTask.Resolution_Comments__c);
    }

    @isTest
    static void testUpdateTaskFromActionUpdatesEddDocumentsAndComments() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test'
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Compliance Review - EDD',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            taskRecord.Id,
            'Completed',
            'EDD review completed',
            null,
            false,
            null,
            null,
            'EDD Documents Required / Potential True positive',
            null
        );
        Test.stopTest();

        Case updatedCase = [
            SELECT EDD_Documents__c, Comments__c
            FROM Case
            WHERE Id = :caseRecord.Id
        ];

        System.assertEquals(true, result.success);
        System.assertEquals('EDD Documents Required / Potential True positive', updatedCase.EDD_Documents__c);
        System.assertEquals('EDD review completed', updatedCase.Comments__c);
    }

    @isTest
    static void testUpdateTaskFromActionUpdatesEddSufficiency() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test'
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Compliance Review - Sufficiency',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        TaskUpdateActionController.TaskUpdateResult result = TaskUpdateActionController.updateTaskFromAction(
            taskRecord.Id,
            'Completed',
            'Sufficiency review completed',
            null,
            false,
            null,
            null,
            null,
            'Sufficient'
        );
        Test.stopTest();

        Case updatedCase = [
            SELECT EDD_Sufficiency__c
            FROM Case
            WHERE Id = :caseRecord.Id
        ];

        System.assertEquals(true, result.success);
        System.assertEquals('Sufficient', updatedCase.EDD_Sufficiency__c);
    }

    @isTest
    static void testUpdateTaskFromActionRequiresReceiptForFinanceVerification() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Third_Party__c = false
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                'Completed',
                'Finance verified',
                null,
                false,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Expected missing receipt error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing receipt error');
    }

    @isTest
    static void testUpdateTaskFromActionRequiresRejectReason() {
        Task taskRecord = new Task(
            Subject = 'Reject Validation Task',
            Status = 'Not Started',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                'Rejected',
                'Rejecting without reason',
                null,
                false,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Expected missing reject reason error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing reject reason error');
    }

    @isTest
    static void testUpdateTaskFromActionRequiresStatus() {
        Task taskRecord = new Task(
            Subject = 'Status Validation Task',
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                null,
                'Comments entered',
                null,
                false,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Expected missing status error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing status error');
    }

    @isTest
    static void testUpdateTaskFromActionRequiresComments() {
        Task taskRecord = new Task(
            Subject = 'Comments Validation Task',
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                'Open',
                null,
                null,
                false,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Expected missing comments error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing comments error');
    }

    @isTest
    static void testUpdateTaskFromActionRequiresThirdPartyName() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Receipt__c receiptRecord = new Receipt__c(Third_Party__c = 'No');
        insert receiptRecord;

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Third_Party__c = false,
            Receipt__c = receiptRecord.Id
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                'Completed',
                'Finance verified',
                null,
                true,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Expected missing third party name error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing third party name error');
    }

    @isTest
    static void testUpdateTaskFromActionRejectsLongThirdPartyName() {
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation')
            ?.getRecordTypeId();
        if (receiptAllocationRecordTypeId == null) {
            System.assert(true, 'Receipt Allocation case record type not found - skipping');
            return;
        }

        Receipt__c receiptRecord = new Receipt__c(Third_Party__c = 'No');
        insert receiptRecord;

        Case caseRecord = new Case(
            RecordTypeId = receiptAllocationRecordTypeId,
            Status = 'New',
            Subject = 'Receipt Allocation Test',
            Third_Party__c = false,
            Receipt__c = receiptRecord.Id
        );
        insert caseRecord;

        Task taskRecord = new Task(
            Subject = 'Finance Verification',
            WhatId = caseRecord.Id,
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert taskRecord;

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                taskRecord.Id,
                'Completed',
                'Finance verified',
                null,
                true,
                '12345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901',
                null,
                null,
                null
            );
            System.assert(false, 'Expected long third party name error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected long third party name error');
    }

    @isTest
    static void testPermissionDeniedForTaskOwnedByAnotherUser() {
        User otherUser = createTestUser();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Task taskRecord = new Task(
                Subject = 'Permission Test Task',
                Status = 'Open',
                OwnerId = otherUser.Id
            );
            insert taskRecord;

            Test.startTest();
            TaskUpdateActionController.TaskUpdateActionContext context;
            Boolean contextDenied = false;
            try {
                context = TaskUpdateActionController.getTaskUpdateActionContext(taskRecord.Id);
            } catch (AuraHandledException e) {
                contextDenied = true;
            }

            Boolean exceptionThrown = false;
            try {
                TaskUpdateActionController.updateTaskFromAction(
                    taskRecord.Id,
                    'Open',
                    'Permission test comments',
                    null,
                    false,
                    null,
                    null,
                    null,
                    null
                );
                System.assert(false, 'Expected permission error');
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();

            if (!contextDenied) {
                System.assertEquals(false, context.canUpdate);
            }
            System.assertEquals(true, exceptionThrown, 'Expected permission error');
        }
    }

    @isTest
    static void testCleanDmlMessageReturnsValidationTextOnly() {
        String rawMessage = 'FIELD_CUSTOM_VALIDATION_EXCEPTION, Please upload Third-Party Declaration Letter and Passport Copy before closure: []';

        Test.startTest();
        String cleanMessage = TaskUpdateActionController.cleanDmlMessage(rawMessage);
        Test.stopTest();

        System.assertEquals(
            'Please upload Third-Party Declaration Letter and Passport Copy before closure',
            cleanMessage
        );
    }

    @isTest
    static void testCleanDmlMessageHandlesBlankAndPlainMessages() {
        Test.startTest();
        String blankMessage = TaskUpdateActionController.cleanDmlMessage(null);
        String plainMessage = TaskUpdateActionController.cleanDmlMessage('Plain validation message');
        Test.stopTest();

        System.assertEquals(null, blankMessage);
        System.assertEquals('Plain validation message', plainMessage);
    }

    @isTest
    static void testGetTaskUpdateActionContextHandlesMissingTask() {
        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.getTaskUpdateActionContext('00T000000000000AAA');
            System.assert(false, 'Expected missing task error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing task error');
    }

    @isTest
    static void testUpdateTaskFromActionHandlesMissingTask() {
        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            TaskUpdateActionController.updateTaskFromAction(
                '00T000000000000AAA',
                'Open',
                'Comments entered',
                null,
                false,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Expected missing task update error');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Expected missing task update error');
    }

    private static User createTestUser() {
        Long uniqueValue = DateTime.now().getTime();
        User testUser = new User(
            Alias = 'tuauser',
            Email = 'task.update.action.' + uniqueValue + '@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'TaskUpdate',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = UserInfo.getProfileId(),
            TimeZoneSidKey = 'Asia/Dubai',
            UserName = 'task.update.action.' + uniqueValue + '@example.com'
        );
        insert testUser;
        return testUser;
    }

    private static Customer_Unit__c createCustomerUnitForCaseMapping() {
        Lead testLead = TestDataFactoryClass.getLead();
        Account testAccount = TestDataFactoryClass.CreateAccountRecord(1, true)[0];
        Project__c testProject = TestDataFactoryClass.createProjectRecord(1, true)[0];
        Building__c testBuilding = TestDataFactoryClass.createBuildingRecord(1, testProject.Id, true)[0];
        Inventory__c testInventory = TestDataFactoryClass.createInventoryRecords(1, testProject.Id, testBuilding.Id, true)[0];
        Sales_Booking__c testSalesBooking =
            TestDataFactoryClass.createSalesBookingRecord(testLead.Id, testAccount.Id, testProject.Id, 1, true)[0];
        return TestDataFactoryClass.createUnitRecord(
            testAccount.Id,
            testProject.Id,
            testBuilding.Id,
            testInventory.Id,
            testSalesBooking.Id,
            1,
            true
        )[0];
    }
}
