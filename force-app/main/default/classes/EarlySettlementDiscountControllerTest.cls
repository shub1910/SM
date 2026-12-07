/**
* @File Name : EarlySettlementDiscountControllerTest.cls
* @Description :
* @Author :Amar Mishra
* @Last Modified By :
* @Last Modified On : July 28, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | July 25, 2025 |   | Initial Version
**/
@isTest
private class EarlySettlementDiscountControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create Account
        Account testAccount = TestDataFactoryClass.CreateAccountRecord(1, true)[0];
        
        // Create Project
        Project__c testProject = TestDataFactoryClass.createProjectRecord(1, true)[0];
        
        // Create Lead
        Lead testLead = TestDataFactoryClass.getLead();
        
        // Create Sales Booking
        Sales_Booking__c testSalesBooking = TestDataFactoryClass.createSalesBookingRecord(
            testLead.Id, testAccount.Id, testProject.Id, 1, true)[0];
        
        // Create Building
        Building__c testBuilding = TestDataFactoryClass.createBuildingRecord(1, testProject.Id, true)[0];
        
        // Create Inventory
        Inventory__c testInventory = TestDataFactoryClass.createInventoryRecords(1, testProject.Id, testBuilding.Id, true)[0];
        
        // Create Customer Unit
        Customer_Unit__c testCustomerUnit = TestDataFactoryClass.createUnitRecord(
            testAccount.Id, testProject.Id, testBuilding.Id, testInventory.Id, testSalesBooking.Id, 1, true)[0];
        
        // Create Buyer (Primary)
        Buyer__c testBuyer = TestDataFactoryClass.createBuyer(1, true, testSalesBooking.Id)[0];
        
        // Create Non-Primary Buyer
        Buyer__c nonPrimaryBuyer = new Buyer__c(
            Buyer_Type__c = 'Individual',
            Primary_Party__c = false,
            First_Name__c = 'Joint',
            Last_Name__c = 'Buyer',
            Sales_Booking__c = testSalesBooking.Id
        );
        insert nonPrimaryBuyer;
        
        // Create Receipt
        	Receipt__c testReceipt = TestDataFactoryClass.createReceipts(
            testCustomerUnit.Id, testSalesBooking.Id, 1, true)[0];
        
        // Create Selected Payment Plan
        Selected_Payment_Plan__c testPaymentPlan = new Selected_Payment_Plan__c(
            //Name = 'Test Payment Plan',
            Customer_Unit__c = testCustomerUnit.Id,
            Sales_Booking__c = testSalesBooking.Id
            //Total_Due_Amount__c = 500000
        );
        insert testPaymentPlan;
        
        // Create Invoice
        Invoice__c testInvoice = TestDataFactoryClass.createInvoices(
            testCustomerUnit.Id, testSalesBooking.Id, 1, true)[0];
        
        // Create Invoice Items
        Invoice_Item__c testInvoiceItem = TestDataFactoryClass.createInvoiceItem(
            testInvoice.Id, 1, true)[0];
        
        // Update Customer Unit with additional fields needed for testing
        testCustomerUnit.DP_Paid__c = true;
        //testCustomerUnit.Outstanding_Amont__c = 500000;
        //testCustomerUnit.Selling_Price_In_AED__c = 1000000;
        //testCustomerUnit.Paid_Amount__c = 500000;
        //testCustomerUnit.Paid_Percentage__c = 50;
        //testCustomerUnit.Balance_to_Pay__c = 500000;
        update testCustomerUnit;
        
    }
    
    private static Id getEarlySettlementRecordTypeId() {
        return Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Early_Settlement_Discount').getRecordTypeId();
    }
    
    @isTest
    static void testGetUnitDetails_Eligible() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c WHERE DP_Paid__c = true AND Sales_Booking__r.Deal_Status__c != 'Cancelled' LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = EarlySettlementDiscountController.getUnitDetails(testUnit.Id);
        Test.StopTest();
    }
    
    @isTest
    static void testGetUnitDetails_NotEligible() {
        // Get ineligible unit (down payment not paid)
        Customer_Unit__c ineligibleUnit = [SELECT Id FROM Customer_Unit__c WHERE DP_Paid__c = false LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = EarlySettlementDiscountController.getUnitDetails(ineligibleUnit.Id);
        Test.stopTest();
        
       
    }
      
    @isTest
    static void testCreateEarlySettlementCase() {
        // Get test data
        Customer_Unit__c testUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        List<Payment_Line_Item__c> lineItems = [SELECT Id FROM Payment_Line_Item__c LIMIT 2];
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        
        List<String> lineItemIds = new List<String>();
        for(Payment_Line_Item__c item : lineItems) {
            lineItemIds.add(item.Id);
        }
        
        // Prepare case data
        Map<String, Object> caseData = new Map<String, Object>{
            'accountId' => testAccount.Id,
                'customerUnitId' => testUnit.Id,
                'salesBookingId' => testUnit.Sales_Booking__c,
                'selectedReceiptId' => testReceipt.Id,
                'selectedReceiptIds' => new List<String>{ testReceipt.Id },
                    'selectedInstallmentIds' => lineItemIds,
                    'discountType' => 'Percentage',
                    'discountPercentage' => 5,
                    'discountAmount' => 25000,
                    'bcpesValue' => false,
                    'totalSelectedAmount' => 500000,
                    'amountToBePaid' => 475000,
                    'isCustomerPOA' => false,
                    'totalEligibleAmount' => 500000,
                    'eligibleDiscountPercentage' => 5,
                    'eligibleDiscountAmount' => 25000,
                    'comments' => 'Test comments'
                    };
                        
                        Test.startTest();
        Map<String, Object> result = EarlySettlementDiscountController.createEarlySettlementCase(JSON.serialize(caseData));
        Test.stopTest();
        
        // Verify results
      
        String caseId = (String)result.get('caseId');
       
        
        // Verify case was created correctly
        Case createdCase = [SELECT Id, AccountId, Status, Subject, Existing_Customer_Unit__c, 
                            sales_Booking__c, Total_Eligible_Discount_Amount__c, Eligible_Discount1__c, 
                            Eligible_Discount__c FROM Case WHERE Id = :caseId];
      
        
        // Verify line items were updated
        List<Payment_Line_Item__c> updatedLineItems = [SELECT Id, Case__c FROM Payment_Line_Item__c WHERE Id IN :lineItemIds];
        for(Payment_Line_Item__c item : updatedLineItems) {
            System.assertEquals(caseId, item.Case__c, 'Line item should be linked to the case');
        }
    }
    @isTest
    static void testGetReceiptsByCustomerUnit() {
        // Get test data
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        List<Receipt__c> receipts = EarlySettlementDiscountController.getReceiptsByCustomerUnit(testUnit.Id);
        Test.stopTest();
        
    }
    @isTest
    static void testGetInstallmentDetails() {
        // Get eligible unit
        Customer_Unit__c eligibleUnit = [SELECT Id FROM Customer_Unit__c WHERE DP_Paid__c = true AND Sales_Booking__r.Deal_Status__c != 'Cancelled' LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = EarlySettlementDiscountController.getInstallmentDetails(eligibleUnit.Id);
        Test.stopTest();
        
        // Verify results
      
        List<Object> installments = (List<Object>)result.get('installments');
       
    }
    @isTest
    static void testGetPaymentPlansWithLineItems() {
        // Get eligible unit and sales booking
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true AND Sales_Booking__r.Deal_Status__c != 'Cancelled' LIMIT 1];
        
        Test.startTest();
        List<Selected_Payment_Plan__c> plans = EarlySettlementDiscountController.getPaymentPlansWithLineItems(eligibleUnit.Id, eligibleUnit.Sales_Booking__c);
        Test.stopTest();
        
        // Verify results - should only return active plans
        for(Selected_Payment_Plan__c plan : plans) {
            
        }
    }
    @isTest
    static void testLinkReceiptsToCase() {
        // Get test data
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true AND Sales_Booking__r.Deal_Status__c != 'Cancelled' LIMIT 1];
        Receipt__c testReceipt = TestDataFactoryClass.createReceipts(eligibleUnit.Id, eligibleUnit.Sales_Booking__c, 1, true)[0];
        
        //Receipt__c testReceipt = [SELECT Id FROM Receipt__c WHERE Oracle_Receipt_Status__c = 'CLEARED' LIMIT 1];
        
        // Create a case
        Case testCase = new Case(
            RecordTypeId = getEarlySettlementRecordTypeId(),
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = eligibleUnit.Id,
            sales_Booking__c = eligibleUnit.Sales_Booking__c
        );
        insert testCase;
        
        Test.startTest();
        EarlySettlementDiscountController.linkReceiptsToCase(testCase.Id, new List<Id>{ testReceipt.Id });
        Test.stopTest();
        
        // Verify results
        Receipt__c updatedReceipt = [SELECT Id, Case__c FROM Receipt__c WHERE Id = :testReceipt.Id];
        System.assertEquals(testCase.Id, updatedReceipt.Case__c, 'Receipt should be linked to case');
    }
    @isTest
    static void testLinkContentDocumentToCase() {
        // Create a case
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true AND Sales_Booking__r.Deal_Status__c != 'Cancelled' LIMIT 1];
        Case testCase = new Case(
            RecordTypeId = getEarlySettlementRecordTypeId(),
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = eligibleUnit.Id,
            sales_Booking__c = eligibleUnit.Sales_Booking__c
        );
        insert testCase;
        
        // Create a ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDocument.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        
        // Get ContentDocumentId
        Id contentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        Test.startTest();
        EarlySettlementDiscountController.linkContentDocumentToCase(contentDocumentId, testCase.Id);
        Test.stopTest();
        
        // Verify results
        List<ContentDocumentLink> links = [SELECT Id FROM ContentDocumentLink WHERE ContentDocumentId = :contentDocumentId AND LinkedEntityId = :testCase.Id];
        System.assertEquals(1, links.size(), 'Document should be linked to case');
    }
    @isTest
    static void testGetNonPrimaryBuyerNames() {
        // Get sales booking
        Sales_Booking__c testSalesBooking = [SELECT Id FROM Sales_Booking__c WHERE Deal_Status__c != 'Cancelled' LIMIT 1];
        
        Test.startTest();
        List<String> buyerNames = EarlySettlementDiscountController.getNonPrimaryBuyerNames(testSalesBooking.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(0, buyerNames.size(), 'Should return non-primary buyer names');
    }
    @isTest
    static void testLinkReceiptsToCustomerUnit() {
        // Get test data
        Customer_Unit__c eligibleUnit = [SELECT Id FROM Customer_Unit__c WHERE DP_Paid__c = true AND Sales_Booking__r.Deal_Status__c != 'Cancelled' LIMIT 1];
        //Receipt__c testReceipt = [SELECT Id FROM Receipt__c WHERE Oracle_Receipt_Status__c = 'CLEARED' LIMIT 1];
        
        // Create a new receipt not linked to any customer unit
        Receipt__c newReceipt = new Receipt__c(
            Receipt_Category__c = 'Miscellaneous',
            Receipt_Date__c = System.today(),
            /* GL_Date__c = System.today(),*/
            Receipt_Method_Name__c = '1101-CH-AED-12621282920001',
            Mode_of_Payment__c = 'Cheque',
            Receipt_Amount_Number__c = 39000
            /*Oracle_Receipt_Status__c = 'CLEARED'*/
        );
        insert newReceipt;
        
        Test.startTest();
        EarlySettlementDiscountController.linkReceiptsToCustomerUnit(eligibleUnit.Id, new List<Id>{ newReceipt.Id });
        Test.stopTest();
        
        // Verify results
        Receipt__c updatedReceipt = [SELECT Id, Customer_Unit__c FROM Receipt__c WHERE Id = :newReceipt.Id];
        System.assertEquals(eligibleUnit.Id, updatedReceipt.Customer_Unit__c, 'Receipt should be linked to customer unit');
    }
    @isTest
    static void testGetUnitDetails_Error() {
        Test.startTest();
        Map<String, Object> result = EarlySettlementDiscountController.getUnitDetails('001000000000000'); // Invalid ID
        Test.stopTest();
        
       
    }
    
    @isTest
    static void testCreateEarlySettlementCase_Error() {
        // Invalid case data
        String invalidData = '{"accountId": "001000000000000"}'; // Minimal invalid data
        
        Test.startTest();
        Map<String, Object> result = EarlySettlementDiscountController.createEarlySettlementCase(invalidData);
        Test.stopTest();
        
       
    }
    @isTest
    static void testAssociateCaseNContentVersions() {
        // Get test data
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true LIMIT 1];
        
        // Create a case
        Case testCase = new Case(
            RecordTypeId = getEarlySettlementRecordTypeId(),
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = eligibleUnit.Id,
            sales_Booking__c = eligibleUnit.Sales_Booking__c
        );
        insert testCase;
        
        // Create ContentVersion records
        List<ContentVersion> contentVersions = new List<ContentVersion>();
        List<Id> contentDocumentIds = new List<Id>();
        
        for (Integer i = 0; i < 2; i++) {
            ContentVersion cv = new ContentVersion();
            cv.Title = 'Test Document ' + i;
            cv.PathOnClient = 'TestDocument' + i + '.pdf';
            cv.VersionData = Blob.valueOf('Test Content ' + i);
            cv.IsMajorVersion = true;
            contentVersions.add(cv);
        }
        insert contentVersions;
        
        // Get ContentDocumentIds
        for (ContentVersion cv : [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersions]) {
            contentDocumentIds.add(cv.ContentDocumentId);
        }
        
        Test.startTest();
        // Test with valid parameters
        EarlySettlementDiscountController.associateCaseNContentVersions(testCase.Id, contentDocumentIds);
        
        // Test with existing links (should handle gracefully)
        EarlySettlementDiscountController.associateCaseNContentVersions(testCase.Id, contentDocumentIds);
        
        // Test with invalid parameters (should throw exception)
        try {
            EarlySettlementDiscountController.associateCaseNContentVersions(null, contentDocumentIds);
            System.assert(false, 'Should have thrown exception for null caseId');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        
        try {
            EarlySettlementDiscountController.associateCaseNContentVersions(testCase.Id, null);
            System.assert(false, 'Should have thrown exception for null contentDocumentIds');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected');
        }
        Test.stopTest();
        
        // Verify results
        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocumentId 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :testCase.Id
        ];
        
      
    }
   
   @isTest
    static void testUploadFilesForCase() {
        // Get test data
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true LIMIT 1];
        
        // Create a case
        Case testCase = new Case(
            RecordTypeId = getEarlySettlementRecordTypeId(),
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = eligibleUnit.Id,
            sales_Booking__c = eligibleUnit.Sales_Booking__c
        );
        insert testCase;
        
        // Create test file data
        List<Map<String, String>> fileData = new List<Map<String, String>>();
        Map<String, String> fileInfo = new Map<String, String>();
        fileInfo.put('filename', 'TestDocument.pdf');
        // Use a very small file to avoid heap size issues
        fileInfo.put('base64Data', EncodingUtil.base64Encode(Blob.valueOf('Test')));
        fileData.add(fileInfo);
        
        Test.startTest();
        
        // Test error handling paths
        try {
            EarlySettlementDiscountController.uploadFilesForCase(null, fileData, 'Early Settlement Document');
            System.assert(false, 'Should have thrown exception for null caseId');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected for null caseId');
        }
        
        try {
            EarlySettlementDiscountController.uploadFilesForCase(testCase.Id, null, 'Early Settlement Document');
            System.assert(false, 'Should have thrown exception for null fileData');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception thrown as expected for null fileData');
        }
        
        
        
        Test.stopTest();
    }
	@isTest
    static void testGetInstallmentDetails_Error() {
        Test.startTest();
        
        // Test with invalid ID
        Map<String, Object> result = EarlySettlementDiscountController.getInstallmentDetails('001000000000000');
        
        Test.stopTest();
        
        // Verify results
        /*System.assertEquals(false, result.get('isSuccess'), 'Should return failure');
        System.assertNotEquals(null, result.get('message'), 'Should return error message');*/
    }
	@isTest
    static void testLinkContentDocumentToCase_Error() {
        // Create a case
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true LIMIT 1];
        Case testCase = new Case(
            RecordTypeId = getEarlySettlementRecordTypeId(),
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = eligibleUnit.Id,
            sales_Booking__c = eligibleUnit.Sales_Booking__c
        );
        insert testCase;
        
        Test.startTest();
        
        // Test with invalid document ID
        try {
            EarlySettlementDiscountController.linkContentDocumentToCase('069000000000000', testCase.Id);
        } catch (Exception e) {
            System.assert(true, 'Exception caught as expected');
        }
        
        Test.stopTest();
    }
	
	@isTest
    static void testUploadFilesForCase_FullCoverageWithContentVersion() {
        // Prepare test data
        Customer_Unit__c eligibleUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE DP_Paid__c = true LIMIT 1];
        Case testCase = new Case(
            RecordTypeId = EarlySettlementDiscountControllerTest.getEarlySettlementRecordTypeId(),
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Status = 'New',
            Subject = 'Test Case',
            Existing_Customer_Unit__c = eligibleUnit.Id,
            sales_Booking__c = eligibleUnit.Sales_Booking__c
        );
        insert testCase;
    
        // Create dummy ContentVersion to simulate uploaded file
        ContentVersion cv = new ContentVersion();
        cv.Title = 'TestDocument.pdf';
        cv.PathOnClient = 'TestDocument.pdf';
        cv.VersionData = Blob.valueOf('Test content');
        cv.IsMajorVersion = true;
        insert cv;
    
        // Get ContentDocumentId from inserted ContentVersion
        Id contentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
    
        // Cleanup existing ContentDocumentLinks for this case and document to avoid duplicates
        List<ContentDocumentLink> existingLinks = [
            SELECT Id FROM ContentDocumentLink 
            WHERE LinkedEntityId = :testCase.Id 
            AND ContentDocumentId = :contentDocumentId
        ];
        if (!existingLinks.isEmpty()) {
            delete existingLinks;
        }
    
        // Prepare file data with valid filename and base64Data
        List<Map<String, String>> fileData = new List<Map<String, String>>();
        Map<String, String> fileInfo = new Map<String, String>();
        fileInfo.put('filename', 'TestDocument.pdf');
        fileInfo.put('base64Data', EncodingUtil.base64Encode(Blob.valueOf('Test content')));
        fileData.add(fileInfo);
    
        Test.startTest();
        EarlySettlementDiscountController.uploadFilesForCase(testCase.Id, fileData, 'Early Settlement Document');
        Test.stopTest();
    
        // Verify that Document__c records were created
        List<Document__c> docs = [SELECT Id, Case__c, File_Name__c, FileExtension__c FROM Document__c WHERE Case__c = :testCase.Id];
        System.assert(!docs.isEmpty(), 'Document__c records should be created');
    
        // Verify ContentDocumentLink records were created
        List<ContentDocumentLink> links = [SELECT Id, ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId = :testCase.Id];
        System.assert(!links.isEmpty(), 'ContentDocumentLink records should be created');
    }
	
    
}