@isTest
public class ReceiptValidationHelperTest {
    
    @testsetup
    public static void createData() {
        
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'Oman';
        projList[0].Project_Currency__c = 'OMR';
        projList[0].Project_Code__c = 'OM_AIDAA';
        insert projList;
        
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,InvList[0].Id,sbList[0].Id,1,true);
    }
    
    public static Receipt__c createReceipt(Id unitId, Id salesBookingId, Decimal amount, String thirdPartyStatus, Boolean validationRequested) {
        Receipt__c receipt = new Receipt__c();
        receipt.Customer_Unit__c = unitId;
        receipt.Receipt_Category__c = 'DP';
        receipt.Receipt_Amount_Number__c = amount; 
        receipt.Receipt_Date__c = System.today();
        receipt.Mode_of_Payment__c = 'Bank Transfer';
        receipt.Currency__c = 'AED';
        receipt.Exchange_Rate__c = 1;
        receipt.Sales_Booking__c = salesBookingId;
        receipt.Third_Party__c = thirdPartyStatus;
        receipt.Third_Party_Validation_Requested__c = validationRequested;
        receipt.Unidentified__c = true;
        return receipt;
    }

    private static void processCompletedTasks(List<Task> tasks, Map<Id, Task> oldTasks) {
        TaskTriggerHandler handler = new TaskTriggerHandler(
            tasks, new List<Task>(), new Map<Id, Task>(), oldTasks,
            false, true, false, false
        );
        handler.processReceiptThresholdOnTaskCompletion();
    }

    @isTest
    public static void testEnforceThresholdSoftBlock_UnderLimit() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c rec = thresholdReceipt(unitRec.Id, threshold);
        rec.Unidentified__c = true;
        rec.Is_Converted_To_Identified__c = false;
        ReceiptValidationHelper.enforceThresholdtBlock(new List<Receipt__c>{rec});
        Test.stopTest();
        
        System.assertEquals(false, rec.Unidentified__c, 'Amount equal to the threshold should be allowed');
        System.assertEquals(true, rec.Is_Converted_To_Identified__c, 'Eligible receipt should be converted');
        System.assertEquals(true, rec.Sync_Receipt_to_Oracle__c, 'Eligible receipt should be marked for sync');
    }
    
    @isTest
    public static void testEnforceThresholdSoftBlock_OverLimit() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c rec = thresholdReceipt(unitRec.Id, threshold + 1);
        rec.Unidentified__c = false;
        ReceiptValidationHelper.enforceThresholdtBlock(new List<Receipt__c>{rec});
        Test.stopTest();
        System.assertEquals(true, rec.Unidentified__c, 'Over-limit receipt should be unidentified');
        System.assertEquals(false, rec.Is_Converted_To_Identified__c);
        System.assertEquals(false, rec.Sync_Receipt_to_Oracle__c);
        System.assertEquals(true, rec.Is_Receipt_Not_Realized__c);
    }

    // Formula values can be supplied in memory to test exact AED boundaries.
    private static Receipt__c thresholdReceipt(Id unitId, Decimal amount) {
        return (Receipt__c) JSON.deserialize(JSON.serialize(new Map<String, Object>{
            'Customer_Unit__c' => unitId,
            'Third_Party__c' => 'Yes',
            'Receipt_Amount_Project_Currency__c' => amount
        }), Receipt__c.class);
    }

    @isTest
    static void testCountBoundaryInBulk() {
        Id unitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        Integer countLimit = Integer.valueOf(AppSetting__mdt.getInstance('AML_RECEIPT_COUNT_THRESHOLD').TextValue__c);
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 0; i <= countLimit; i++) {
            receipts.add(thresholdReceipt(unitId, 0));
        }
        Test.startTest();
        ReceiptValidationHelper.enforceThresholdtBlock(receipts);
        Test.stopTest();
        for (Integer i = 0; i < countLimit; i++) {
            System.assertEquals(false, receipts[i].Unidentified__c, 'Receipts through the count limit should pass');
        }
        System.assertEquals(true, receipts[countLimit].Unidentified__c, 'The next receipt should exceed the count limit');
    }

    @isTest
    static void testCompletionProcessesTaggedReceiptOnce() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation').getRecordTypeId();
        Receipt__c receipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1, 'Yes', false);
        receipt.AML_Case_Status__c = 'In-Progress';
        insert receipt;
        List<Case> cases = new List<Case>{
            new Case(Status = 'New', Origin = 'Phone', Receipt__c = receipt.Id,
                RecordTypeId = receiptAllocationRecordTypeId),
            new Case(Status = 'New', Origin = 'Phone', Receipt__c = receipt.Id,
                RecordTypeId = receiptAllocationRecordTypeId)
        };
        insert cases;

        // Use 75% of the threshold so counting this stored receipt twice would block it.
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c stored = [SELECT Exchange_Rate__c FROM Receipt__c WHERE Id = :receipt.Id];
        System.assert(stored.Exchange_Rate__c > 0, 'Fixture needs a positive exchange rate');
        receipt.Receipt_Amount_Number__c = (threshold * 0.75) / stored.Exchange_Rate__c;
        update receipt;

        Id taskId1 = '00T000000000001';
        Id taskId2 = '00T000000000002';
        List<Task> completedTasks = new List<Task>{
            new Task(Id = taskId1, WhatId = cases[0].Id, Subject = '3rd Party Documents Arrangement', Status = 'Completed'),
            new Task(Id = taskId2, WhatId = cases[1].Id, Subject = '3rd Party Documents Arrangement', Status = 'Completed')
        };
        Map<Id, Task> oldTasks = new Map<Id, Task>{
            taskId1 => new Task(Id = taskId1, Status = 'Open'),
            taskId2 => new Task(Id = taskId2, Status = 'Open')
        };
        Test.startTest();
        processCompletedTasks(completedTasks, oldTasks);
        Test.stopTest();
        Receipt__c actual = [SELECT Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c
                               FROM Receipt__c WHERE Id = :receipt.Id];
        System.assertEquals(false, actual.Unidentified__c, 'Stored receipt must not be double counted');
        System.assertEquals(true, actual.Is_Converted_To_Identified__c);
        System.assertEquals(true, actual.Sync_Receipt_to_Oracle__c);
    }

    @isTest
    static void testCompletionSkipsNonEligibleTasksAndReceipts() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Id receiptAllocationRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
            .get('Receipt_Allocation').getRecordTypeId();
        Receipt__c receipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1, 'No', false);
        insert receipt;
        List<Case> cases = new List<Case>{
            new Case(Status = 'New', Origin = 'Phone', Receipt__c = receipt.Id,
                RecordTypeId = receiptAllocationRecordTypeId),
            new Case(Status = 'New', Origin = 'Phone', RecordTypeId = receiptAllocationRecordTypeId)
        };
        insert cases;
        List<Task> tasks = new List<Task>();
        Map<Id, Task> oldTasks = new Map<Id, Task>();
        for (Integer i = 0; i < 4; i++) {
            Id taskId = '00T00000000000' + String.valueOf(i + 1);
            tasks.add(new Task(Id = taskId, WhatId = cases[Math.mod(i, 2)].Id,
                               Subject = '3rd Party Documents Arrangement', Status = 'Completed'));
            oldTasks.put(taskId, new Task(Id = taskId, Status = i == 2 ? 'Completed' : 'Open'));
        }
        tasks[3].Subject = 'Other Task';
        Test.startTest();
        Integer dmlBefore = Limits.getDmlStatements();
        processCompletedTasks(tasks, oldTasks);
        System.assertEquals(dmlBefore, Limits.getDmlStatements(), 'No receipt should be updated');
        Test.stopTest();
        System.assertEquals(true, [SELECT Unidentified__c FROM Receipt__c WHERE Id = :receipt.Id].Unidentified__c);
    }

    @isTest
    static void testOnlyCompletionTransitionStartsProcessing() {
        Id caseId = '500000000000001';
        List<Task> tasks = new List<Task>();
        Map<Id, Task> oldTasks = new Map<Id, Task>();
        for (Integer i = 0; i < 5; i++) {
            Id taskId = '00T00000000000' + String.valueOf(i + 1);
            tasks.add(new Task(Id = taskId, WhatId = caseId,
                               Subject = '3rd Party Documents Arrangement', Status = 'Completed'));
            oldTasks.put(taskId, new Task(Id = taskId, Status = 'Open'));
        }
        oldTasks.get(tasks[0].Id).Status = 'Completed';
        tasks[1].Status = 'Open';
        tasks[2].Subject = 'Other Task';
        tasks[3].WhatId = null;
        tasks[4].WhatId = [SELECT Id FROM Account LIMIT 1].Id;
        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        Integer dmlBefore = Limits.getDmlStatements();
        processCompletedTasks(tasks, oldTasks);
        System.assertEquals(queriesBefore, Limits.getQueries(), 'Ineligible task changes should not query receipts');
        System.assertEquals(dmlBefore, Limits.getDmlStatements());
        Test.stopTest();
    }
    
    
    @isTest
    public static void testAutoQueueOnCaseClosure() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        // Insert a queued receipt
        Receipt__c recQueue = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 10000, 'Yes', true);
        recQueue.Unidentified__c = true;
        recQueue.put('AML_Case_Status__c', 'In-Progress');
        insert recQueue;
        
        Test.startTest();
        // Call the auto queue logic
        ReceiptValidationHelper.processAutoQueueOnCaseClosure(new Set<Id>{unitRec.Id});
        Test.stopTest();
        
        Receipt__c processedRec = [SELECT Id, Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c, Is_Receipt_Not_Realized__c FROM Receipt__c WHERE Id = :recQueue.Id];
        // Because 10k < 55k and count < 3, it should have been auto-identified
        System.assertEquals(false, processedRec.Unidentified__c, 'Auto queue should have identified this receipt');
        System.assertEquals(true, processedRec.Is_Converted_To_Identified__c, 'Auto queue should convert eligible receipt');
        System.assertEquals(true, processedRec.Sync_Receipt_to_Oracle__c, 'Auto queue should sync eligible receipt');
        System.assertEquals(false, processedRec.Is_Receipt_Not_Realized__c, 'Auto queue should clear not realized flag once eligible');
    }
    
    @isTest
    public static void testAutoQueueOnCaseClosure1() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        // Insert a queued receipt
        Receipt__c recQueue = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 10000, 'No', true);
        recQueue.Unidentified__c = true;
        recQueue.put('AML_Case_Status__c', 'In-Progress');
        insert recQueue;
        
        Test.startTest();
        recQueue.Third_Party__c = 'Yes';
        update recQueue;
        Test.stopTest();
        System.assertEquals(true, [SELECT Unidentified__c FROM Receipt__c WHERE Id = :recQueue.Id].Unidentified__c,
                            'Changing Third Party to Yes must not identify the receipt before task completion');
    }

    private static Id createAllocationCase(Id receiptId) {
        Case allocationCase = new Case(
            Status = 'New',
            Origin = 'Phone',
            Receipt__c = receiptId,
            RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                .get('Receipt_Allocation').getRecordTypeId()
        );
        insert allocationCase;
        return allocationCase.Id;
    }

    private static void completeThirdPartyTask(Id caseId) {
        Id taskId = '00T000000000001';
        processCompletedTasks(
            new List<Task>{ new Task(Id = taskId, WhatId = caseId,
                Subject = '3rd Party Documents Arrangement', Status = 'Completed') },
            new Map<Id, Task>{ taskId => new Task(Id = taskId, Status = 'Open') }
        );
    }

    @isTest
    static void testCompletionBlocksOverLimitReceipt() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c receipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, threshold + 1000, 'Yes', false);
        receipt.AML_Case_Status__c = 'In-Progress';
        insert receipt;
        Id caseId = createAllocationCase(receipt.Id);

        Test.startTest();
        completeThirdPartyTask(caseId);
        Test.stopTest();

        Receipt__c actual = [SELECT Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c, Is_Receipt_Not_Realized__c
                             FROM Receipt__c WHERE Id = :receipt.Id];
        System.assertEquals(true, actual.Unidentified__c, 'Over-limit receipt should stay unidentified');
        System.assertEquals(false, actual.Is_Converted_To_Identified__c);
        System.assertEquals(false, actual.Sync_Receipt_to_Oracle__c);
        System.assertEquals(true, actual.Is_Receipt_Not_Realized__c);
    }

    @isTest
    static void testCompletionCountsOtherPendingReceipts() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c pendingReceipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, threshold, 'Yes', false);
        pendingReceipt.AML_Case_Status__c = 'In-Progress';
        Receipt__c currentReceipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1000, 'Yes', false);
        currentReceipt.AML_Case_Status__c = 'In-Progress';
        insert new List<Receipt__c>{ pendingReceipt, currentReceipt };
        Id caseId = createAllocationCase(currentReceipt.Id);

        Test.startTest();
        completeThirdPartyTask(caseId);
        Test.stopTest();

        Receipt__c actual = [SELECT Unidentified__c, Is_Receipt_Not_Realized__c FROM Receipt__c WHERE Id = :currentReceipt.Id];
        System.assertEquals(true, actual.Unidentified__c, 'Other pending receipts should occupy the threshold');
        System.assertEquals(true, actual.Is_Receipt_Not_Realized__c);
    }

    @isTest
    static void testCompletionIgnoresWrongTaggingInBaseline() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c wrongTagged = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, threshold + 1000, 'Yes', false);
        wrongTagged.AML_Case_Status__c = 'Rejected';
        wrongTagged.Rejection_Reason__c = 'Wrong Tagging';
        Receipt__c currentReceipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1000, 'Yes', false);
        currentReceipt.AML_Case_Status__c = 'In-Progress';
        insert new List<Receipt__c>{ wrongTagged, currentReceipt };
        Id caseId = createAllocationCase(currentReceipt.Id);

        Test.startTest();
        completeThirdPartyTask(caseId);
        Test.stopTest();

        Receipt__c actual = [SELECT Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c
                             FROM Receipt__c WHERE Id = :currentReceipt.Id];
        System.assertEquals(false, actual.Unidentified__c, 'Wrong Tagging receipt should not occupy the threshold');
        System.assertEquals(true, actual.Is_Converted_To_Identified__c);
        System.assertEquals(true, actual.Sync_Receipt_to_Oracle__c);
    }

    @isTest
    static void testCompletionSkipsReversedReceipt() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c receipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1000, 'Yes', false);
        receipt.AML_Case_Status__c = 'In-Progress';
        receipt.Is_Receipt_Reversed__c = true;
        insert receipt;
        Id caseId = createAllocationCase(receipt.Id);

        Test.startTest();
        completeThirdPartyTask(caseId);
        Test.stopTest();

        Receipt__c actual = [SELECT Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c
                             FROM Receipt__c WHERE Id = :receipt.Id];
        System.assertEquals(true, actual.Unidentified__c, 'Reversed receipt should not be processed');
        System.assertEquals(false, actual.Is_Converted_To_Identified__c);
        System.assertEquals(false, actual.Sync_Receipt_to_Oracle__c);
    }

    @isTest
    static void testAutoQueueSkipsWrongTagging() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c wrongTagged = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1000, 'Yes', false);
        wrongTagged.AML_Case_Status__c = 'Rejected';
        wrongTagged.Rejection_Reason__c = 'Wrong Tagging';
        insert wrongTagged;

        Test.startTest();
        ReceiptValidationHelper.processAutoQueueOnCaseClosure(new Set<Id>{ unitRec.Id });
        Test.stopTest();

        Receipt__c actual = [SELECT Unidentified__c, Is_Converted_To_Identified__c FROM Receipt__c WHERE Id = :wrongTagged.Id];
        System.assertEquals(true, actual.Unidentified__c, 'Wrong Tagging receipt should not be auto released');
        System.assertEquals(false, actual.Is_Converted_To_Identified__c);
    }

    @isTest
    static void testEnforceIgnoresNonThirdPartyReceipts() {
        Id unitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        Receipt__c rec = thresholdReceipt(unitId, 1000);
        rec.Third_Party__c = 'No';
        rec.Unidentified__c = true;

        Test.startTest();
        ReceiptValidationHelper.enforceThresholdtBlock(new List<Receipt__c>{ rec });
        Test.stopTest();

        System.assertEquals(true, rec.Unidentified__c, 'Non third party receipt should not be processed');
        System.assertNotEquals(true, rec.Is_Converted_To_Identified__c);
        System.assertNotEquals(true, rec.Sync_Receipt_to_Oracle__c);
    }

    @isTest
    static void testCompletionEvaluatesOldestReceiptFirst() {
        Customer_Unit__c unitRec = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Decimal threshold = Decimal.valueOf(AppSetting__mdt.getInstance('AML_THRESHOLD').TextValue__c);
        Receipt__c olderReceipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, threshold - 500, 'Yes', false);
        olderReceipt.AML_Case_Status__c = 'In-Progress';
        Receipt__c newerReceipt = createReceipt(unitRec.Id, unitRec.Sales_Booking__c, 1000, 'Yes', false);
        newerReceipt.AML_Case_Status__c = 'In-Progress';
        insert new List<Receipt__c>{ olderReceipt, newerReceipt };

        // Newer receipt's case comes first, so order must come from the receipt and not the case.
        Id newerCaseId = createAllocationCase(newerReceipt.Id);
        Id olderCaseId = createAllocationCase(olderReceipt.Id);

        Id taskId1 = '00T000000000001';
        Id taskId2 = '00T000000000002';
        List<Task> completedTasks = new List<Task>{
            new Task(Id = taskId1, WhatId = newerCaseId, Subject = '3rd Party Documents Arrangement', Status = 'Completed'),
            new Task(Id = taskId2, WhatId = olderCaseId, Subject = '3rd Party Documents Arrangement', Status = 'Completed')
        };
        Map<Id, Task> oldTasks = new Map<Id, Task>{
            taskId1 => new Task(Id = taskId1, Status = 'Open'),
            taskId2 => new Task(Id = taskId2, Status = 'Open')
        };

        Test.startTest();
        processCompletedTasks(completedTasks, oldTasks);
        Test.stopTest();

        System.assertEquals(false, [SELECT Unidentified__c FROM Receipt__c WHERE Id = :olderReceipt.Id].Unidentified__c,
                            'Older receipt should use the threshold first');
        System.assertEquals(true, [SELECT Unidentified__c FROM Receipt__c WHERE Id = :newerReceipt.Id].Unidentified__c,
                            'Newer receipt should cross the threshold');
    }

    @isTest
    static void testCompletionSkipsReceiptWithoutCustomerUnit() {
        Receipt__c receipt = createReceipt(null, null, 1000, 'Yes', false);
        receipt.AML_Case_Status__c = 'In-Progress';
        insert receipt;
        Id caseId = createAllocationCase(receipt.Id);

        Test.startTest();
        Integer dmlBefore = Limits.getDmlStatements();
        completeThirdPartyTask(caseId);
        System.assertEquals(dmlBefore, Limits.getDmlStatements(), 'No receipt should be updated');
        Test.stopTest();

        Receipt__c actual = [SELECT Unidentified__c, Is_Converted_To_Identified__c, Sync_Receipt_to_Oracle__c
                             FROM Receipt__c WHERE Id = :receipt.Id];
        System.assertEquals(true, actual.Unidentified__c, 'Receipt without a Customer Unit should not be processed');
        System.assertEquals(false, actual.Is_Converted_To_Identified__c);
        System.assertEquals(false, actual.Sync_Receipt_to_Oracle__c);
    }
}
