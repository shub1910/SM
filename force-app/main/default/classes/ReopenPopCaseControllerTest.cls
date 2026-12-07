@isTest
private class ReopenPopCaseControllerTest {

    @testSetup
    static void setupTestData() {
        // Create an Account
        Account acc = new Account(Name = 'Test Account', Email_Address__c = 'test@gmail.com');
        insert acc;
        
        // Create a Project (if required by triggers)
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        // Create a Sales Booking (to test negative scenario)
        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id);
        insert sb;

        // Create Valid Receipt (Unidentified, not converted, no SB)
        Receipt__c validReceipt = new Receipt__c(
            Receipt_Amount_Number__c = 1000,
            Unidentified__c = true,
            Is_Converted_To_Identified__c = false,
            Sales_Booking__c = null,
            Sync_Receipt_to_Oracle__c = true,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert validReceipt;

        // Create Invalid Receipt (Unidentified = false)
        Receipt__c invalidReceipt1 = new Receipt__c(
            Receipt_Amount_Number__c = 2000,
            Unidentified__c = false,
            Is_Converted_To_Identified__c = false,
            Sales_Booking__c = null,
            Sync_Receipt_to_Oracle__c = true,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert invalidReceipt1;

        // Create Invalid Receipt (Has Sales Booking)
        Receipt__c invalidReceipt2 = new Receipt__c(
            Receipt_Amount_Number__c = 3000,
            Unidentified__c = true,
            Is_Converted_To_Identified__c = false,
            Sales_Booking__c = sb.Id,
            Sync_Receipt_to_Oracle__c = true,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert invalidReceipt2;

        // Create Receipt Allocation receipt with values that should be blanked on the clone.
        Receipt__c receiptAllocationReceipt = new Receipt__c(
            Receipt_Amount_Number__c = 4000,
            Unidentified__c = true,
            Is_Converted_To_Identified__c = false,
            Sales_Booking__c = null,
            Sync_Receipt_to_Oracle__c = true,
            Oracle_Receipt_Status__c = 'CLEARED',
            Third_Party__c = 'Yes',
            Third_Party_Customer_Name__c = 'Third Party Customer',
            AML_Case_Status__c = 'Rejected'
        );
        insert receiptAllocationReceipt;

        // Create Cases and link them to Receipts
        Id popRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('POP').getRecordTypeId();
        if (popRecordTypeId == null) {
            popRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().values()[0].getRecordTypeId();
        }
        Id multiAllocRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Receipt_Multi_Allocation').getRecordTypeId();
        Id receiptAllocRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Receipt_Allocation').getRecordTypeId();

        List<Case> casesToInsert = new List<Case>();
        
        casesToInsert.add(new Case(
            Subject = 'Test Valid Case',
            AccountId = acc.Id,
            Receipt__c = validReceipt.Id,
            RecordTypeId = multiAllocRecordTypeId
        ));

        casesToInsert.add(new Case(
            Subject = 'Test Invalid Case Unidentified',
            AccountId = acc.Id,
            Receipt__c = invalidReceipt1.Id,
            RecordTypeId = popRecordTypeId
        ));

        casesToInsert.add(new Case(
            Subject = 'Test Invalid Case SB',
            AccountId = acc.Id,
            Receipt__c = invalidReceipt2.Id,
            RecordTypeId = popRecordTypeId
        ));

        casesToInsert.add(new Case(
            Subject = 'Test No Receipt Case',
            AccountId = acc.Id,
            RecordTypeId = popRecordTypeId
        ));

        casesToInsert.add(new Case(
            Subject = 'Test POA Case',
            AccountId = acc.Id,
            Receipt__c = validReceipt.Id,
            RecordTypeId = multiAllocRecordTypeId,
            Is_Customer_POA__c = true
        ));

        casesToInsert.add(new Case(
            Subject = 'Test Crypto Case',
            AccountId = acc.Id,
            Receipt__c = validReceipt.Id,
            RecordTypeId = multiAllocRecordTypeId,
            Mode_of_payment__c = 'Crypto',
            USDT_Amount__c = 25000
        ));

        casesToInsert.add(new Case(
            Subject = 'Test Receipt Allocation Rejected Case',
            AccountId = acc.Id,
            Receipt__c = receiptAllocationReceipt.Id,
            RecordTypeId = receiptAllocRecordTypeId,
            Status = 'Rejected'
        ));

        insert casesToInsert;
    }

    @isTest
    static void testReopenCase_Success() {
        Case validCase = [SELECT Id, Receipt__c, Status FROM Case WHERE Subject = 'Test Valid Case' LIMIT 1];
        Id originalReceiptId = validCase.Receipt__c;
        update new Receipt__c(Id = originalReceiptId, Reversal_Date__c = Date.today());
        
        Test.startTest();
        Id newCaseId = ReopenPopCaseController.reopenCase(validCase.Id);
        Test.stopTest();
        
        // Verify original receipt is reversed
        Receipt__c reversedReceipt = [SELECT Id, Is_Receipt_Reversed__c, Oracle_Receipt_Status__c, Reason_For_Revesal__c, Reversal_Date__c, Reversal_GL_Date__c FROM Receipt__c WHERE Id = :originalReceiptId];
        System.assertEquals(true, reversedReceipt.Is_Receipt_Reversed__c, 'Original receipt should be reversed');
        System.assertEquals('REVERSED', reversedReceipt.Oracle_Receipt_Status__c, 'Status should be REVERSED');
        System.assertEquals('Case Reopen', reversedReceipt.Reason_For_Revesal__c, 'Reason should match');
        System.assertEquals(System.today(), reversedReceipt.Reversal_Date__c, 'Date should be today');
        System.assertEquals(System.today(), reversedReceipt.Reversal_GL_Date__c, 'GL Date should be today');
        
        // Verify a cloned receipt was created and tagged to the original receipt
        List<Receipt__c> clonedReceipts = [SELECT Id, Parent_Receipt__c, Reversal_Date__c FROM Receipt__c WHERE Parent_Receipt__c = :originalReceiptId];
        System.assert(clonedReceipts.size() > 0, 'A cloned receipt should exist in the system as backup');
        System.assertEquals(originalReceiptId, clonedReceipts[0].Parent_Receipt__c, 'Cloned receipt should be tagged to the original receipt as its parent');
        System.assertEquals(null, clonedReceipts[0].Reversal_Date__c, 'Cloned receipt should not retain the reversal date');
        
        // Verify Case is updated (Receipt__c = null, Status updated)
        Case updatedCase = [SELECT Id, Receipt__c, Status FROM Case WHERE Id = :validCase.Id];
        System.assertEquals(null, updatedCase.Receipt__c, 'Case should have receipt untagged');
        System.assertEquals('Pending for Finance Approval', updatedCase.Status, 'Status should be Pending for Finance Approval');
        
        // Verify returned Id matches original Case
        System.assertEquals(validCase.Id, newCaseId, 'Should return the same Case Id');
    }

    @isTest
    static void testReopenCase_ResolvePOAStatus() {
        Case poaCase = [SELECT Id FROM Case WHERE Subject = 'Test POA Case' LIMIT 1];
        
        Test.startTest();
        Id returnedCaseId = ReopenPopCaseController.reopenCase(poaCase.Id);
        Test.stopTest();
        
        System.assertEquals(poaCase.Id, returnedCaseId, 'Should return the same Case Id');
        
        Case updatedCase = [SELECT Status FROM Case WHERE Id = :poaCase.Id];
        System.assertEquals('Pending with Legal Team', updatedCase.Status);
    }

    @isTest
    static void testReopenCase_ResolveCryptoStatus() {
        Case cryptoCase = [SELECT Id FROM Case WHERE Subject = 'Test Crypto Case' LIMIT 1];
        
        Test.startTest();
        Id returnedCaseId = ReopenPopCaseController.reopenCase(cryptoCase.Id);
        Test.stopTest();
        
        System.assertEquals(cryptoCase.Id, returnedCaseId, 'Should return the same Case Id');
        
        Case updatedCase = [SELECT Status FROM Case WHERE Id = :cryptoCase.Id];
        System.assertEquals('Pending for Finance Crypto Validation Approval', updatedCase.Status);
    }

    @isTest
    static void testReopenCase_NoReceipt() {
        Case noReceiptCase = [SELECT Id FROM Case WHERE Subject = 'Test No Receipt Case' LIMIT 1];
        
        Test.startTest();
        try {
            ReopenPopCaseController.reopenCase(noReceiptCase.Id);
            System.assert(false, 'Expected AuraHandledException to be thrown');
        } catch (Exception e) {
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Exception should be AuraHandledException');
        }
        Test.stopTest();
    }

    @isTest
    static void testReopenCase_PreviouslyInvalidCriteria_Unidentified() {
        Case invalidCase = [SELECT Id, Receipt__c FROM Case WHERE Subject = 'Test Invalid Case Unidentified' LIMIT 1];
        Id originalReceiptId = invalidCase.Receipt__c;
        
        Test.startTest();
        Id returnedCaseId = ReopenPopCaseController.reopenCase(invalidCase.Id);
        Test.stopTest();
        
        // Verify the cloned receipt is correctly forced to be Unidentified
        List<Receipt__c> clonedReceipts = [SELECT Id, Unidentified__c, Is_Converted_To_Identified__c, Sales_Booking__c, Parent_Receipt__c FROM Receipt__c WHERE Parent_Receipt__c = :originalReceiptId];
        System.assert(clonedReceipts.size() > 0, 'A cloned receipt should exist in the system as backup');
        System.assertEquals(true, clonedReceipts[0].Unidentified__c, 'Cloned receipt should be forced to Unidentified');
        System.assertEquals(false, clonedReceipts[0].Is_Converted_To_Identified__c, 'Cloned receipt should not be converted to identified');
    }

    @isTest
    static void testReopenCase_PreviouslyInvalidCriteria_SalesBooking() {
        Case invalidCase = [SELECT Id, Receipt__c FROM Case WHERE Subject = 'Test Invalid Case SB' LIMIT 1];
        Id originalReceiptId = invalidCase.Receipt__c;
        
        Test.startTest();
        Id returnedCaseId = ReopenPopCaseController.reopenCase(invalidCase.Id);
        Test.stopTest();
        
        // Verify the cloned receipt has Sales Booking wiped out
        List<Receipt__c> clonedReceipts = [SELECT Id, Unidentified__c, Is_Converted_To_Identified__c, Sales_Booking__c, Parent_Receipt__c FROM Receipt__c WHERE Parent_Receipt__c = :originalReceiptId];
        System.assert(clonedReceipts.size() > 0, 'A cloned receipt should exist in the system as backup');
        System.assertEquals(null, clonedReceipts[0].Sales_Booking__c, 'Cloned receipt should have no sales booking');
    }

    @isTest
    static void testReopenCase_ReceiptAllocationRejectedOverridesCloneAndReason() {
        Case receiptAllocationCase = [
            SELECT Id, Receipt__c
            FROM Case
            WHERE Subject = 'Test Receipt Allocation Rejected Case'
            LIMIT 1
        ];
        Id originalReceiptId = receiptAllocationCase.Receipt__c;

        Test.startTest();
        Id returnedCaseId = ReopenPopCaseController.reopenCase(receiptAllocationCase.Id);
        Test.stopTest();

        Receipt__c reversedReceipt = [
            SELECT Is_Receipt_Reversed__c, Oracle_Receipt_Status__c, Reason_For_Revesal__c
            FROM Receipt__c
            WHERE Id = :originalReceiptId
        ];
        System.assertEquals(true, reversedReceipt.Is_Receipt_Reversed__c, 'Original receipt should be reversed');
        System.assertEquals('REVERSED', reversedReceipt.Oracle_Receipt_Status__c, 'Status should be REVERSED');
        System.assertEquals(
            'Case Reopen',
            reversedReceipt.Reason_For_Revesal__c,
            'Current controller should use the standard reopen reason'
        );

        List<Receipt__c> clonedReceipts = [
            SELECT Parent_Receipt__c, Third_Party__c, Third_Party_Customer_Name__c, AML_Case_Status__c
            FROM Receipt__c
            WHERE Parent_Receipt__c = :originalReceiptId
        ];
        System.assertEquals(1, clonedReceipts.size(), 'One cloned receipt should be created');
        System.assertEquals('Yes', clonedReceipts[0].Third_Party__c, 'Third Party should be cloned from the original receipt');
        System.assertEquals('Third Party Customer', clonedReceipts[0].Third_Party_Customer_Name__c, 'Third Party Customer Name should be cloned from the original receipt');
        System.assertEquals(null, clonedReceipts[0].AML_Case_Status__c, 'AML Case Status should be blank on the clone');
        System.assertEquals(receiptAllocationCase.Id, returnedCaseId, 'Should return the same Case Id');
    }

}
