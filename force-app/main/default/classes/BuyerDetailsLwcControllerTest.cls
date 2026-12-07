@isTest
public class BuyerDetailsLwcControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create test records needed across test methods
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        Operating_Units__c testOU =new Operating_Units__c();
        insert testOU;
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Operating_Unit__c = testOU.Id
        );
        insert testProject;
        
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Status__c = 'Closed',
            Token_Acknowledgement__c = true
            
        );
        insert testBooking;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Sales_Booking__c = testBooking.Id,
            Project__c = testProject.Id,
            status__c = 'Auto Cancelled'
        );
        insert testUnit;
        
        Case testCase = new Case(
            AccountId = testAccount.Id,
            Status = 'Draft',
            RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Assignment(Resale)').getRecordTypeId(),
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert testCase;
        Selected_Payment_Plan__c sp =  new Selected_Payment_Plan__c(Status__c = 'Active', Customer_Unit__c = testUnit.Id, Is_Active__c = true);
        insert sp;
        
        Buyer__c testBuyer = new Buyer__c(
            Name = 'Test Buyer',
            First_Name__c = 'Test',
            Last_Name__c = 'Buyer',
            Primary_Party__c = true,
            Case__c = testCase.Id,
            
            Sales_Booking__c = testBooking.Id
        );
        insert testBuyer;
        
        Selected_Payment_Plan__c testSelectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = testUnit.id,
            Is_Active__c= true
        );
        insert testSelectedPaymentPlan;  
        
        Payment_Line_Item__c testSelectedPaymentLineItem = new Payment_Line_Item__c(
            
            Payment_Date__c = system.today(),
            //Total_Amount_Incl_VAT__c = 1000,
            Selected_Payment_Plan__c = testSelectedPaymentPlan.id,
            Installment__c =  'test',
            Invoice_Generated__c = false,
            Percent__c = 10
        );
        insert testSelectedPaymentLineItem;  
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Open Period June',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-10),
            PeriodEndDate__c = Date.today().addDays(10)
        );
        insert glPeriod;
        
        // Create test Custom Metadata Type records
        /* List<CRM_Mandatory_Document__mdt> testRecords = new List<CRM_Mandatory_Document__mdt>();

// Individual document
CRM_Mandatory_Document__mdt individualDoc = new CRM_Mandatory_Document__mdt(
MasterLabel = 'Test Individual Doc',
Support_Process__c = 'Test Process',
Document_Type__c = 'ID Proof',
Is_Required__c = true,
Buyer_Type__c = 'Individual',
Label = 'Test Individual Label',
Language = 'English'
);
testRecords.add(individualDoc);

// Corporate document
CRM_Mandatory_Document__mdt corporateDoc = new CRM_Mandatory_Document__mdt(
MasterLabel = 'Test Corporate Doc',
Support_Process__c = 'Test Process',
Document_Type__c = 'Registration',
Is_Required__c = true,
Buyer_Type__c = 'Corporate',
Label = 'Test Corporate Label',
Language = 'English'
);
testRecords.add(corporateDoc);

// Additional document
CRM_Mandatory_Document__mdt additionalDoc = new CRM_Mandatory_Document__mdt(
MasterLabel = 'Test Additional Doc',
Support_Process__c = 'Test Process',
Document_Type__c = 'Other',
Is_Required__c = false,
Buyer_Type__c = '',
Label = 'Test Additional Label',
Language = 'English'
);
testRecords.add(additionalDoc);

// Insert test records using Test.createTestData()
Test.createTestData(CRM_Mandatory_Document__mdt.SObjectType, testRecords);*/
    }
    
    @isTest
    static void testGetPicklistValueSet() {
        Test.startTest();
        List<BuyerDetailsLwcController.PicklistFieldDetails> result = BuyerDetailsLwcController.getPicklistValueSet();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Picklist values should not be null');
        System.assert(!result.isEmpty(), 'Picklist values should not be empty');
    }
    
    
    @isTest
    static void testGetUninvoicedPaymentLines(){
        Case case1 = [SELECT ID FROM Case Limit 1];
        Test.startTest();
        BuyerDetailsLwcController.getUninvoicedPaymentLines(case1.id);
        Test.stopTest();
    }
    
    
    @isTest
    static void testGetDependantValuesOfRequestSubType() {
        Test.startTest();
        List<String> result = BuyerDetailsLwcController.getDependantValuesOfRequestSubType('Normal');
        Test.stopTest();
        
        // Since this is dependent picklist, result might be null based on test data
        System.assertNotEquals(null, result, 'For invalid request type, result should be null');
    }
    
    @isTest
    static void testGetDependantValuesOfChannel() {
        Test.startTest();
        List<String> result = BuyerDetailsLwcController.getDependantValuesOfChannel('Walk-In');
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'For invalid channel, result should be null');
    }
    
    @isTest
    static void testGetDependantValuesOfPlatformSource() {
        Test.startTest();
        List<String> result = BuyerDetailsLwcController.getDependantValuesOfPlatformSource('Email');
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'For invalid platform source, result should be null');
    }
    
    @isTest
    static void testGetExistingBuyers() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c  sb =[Select id from Sales_Booking__c];
        
        Test.startTest();
        BuyerDetailsLwcController.BuyersDetails result = BuyerDetailsLwcController.getExistingBuyers(testUnit.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals(null, result.primaryBuyer, 'Primary buyer should not be null');
    }
    
    @isTest
    static void testCreateBuyer() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c  sb =[Select id from Sales_Booking__c];
        Case testCase = [Select id from Case];
        // Create test data
        BuyerDetailsLwcController.BuyerWrapper primaryBuyer = new BuyerDetailsLwcController.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Primary',
            Email__c = 'test@test.com',
            Mobile__c = '987971234567890',
            Country_Code__c = 'United Arab Emirates: 971'
        );
        
        List<BuyerDetailsLwcController.BuyerWrapper> jointBuyers = new List<BuyerDetailsLwcController.BuyerWrapper>();
        BuyerDetailsLwcController.BuyerWrapper jointBuyer = new BuyerDetailsLwcController.BuyerWrapper();
        jointBuyer.buyer = new Buyer__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Joint',
            Email__c = 'joint@test.com',
            Mobile__c = '986870987654321',
            Country_Code__c = 'United Arab Emirates: 971'
        );
        jointBuyers.add(jointBuyer);
        
        BuyerDetailsLwcController.SRInfo srInfo = new BuyerDetailsLwcController.SRInfo();
        srInfo.customerUnitId = testUnit.Id;
        srInfo.buyerType = 'Individual';
        srInfo.requestType = 'Test Type';
        srInfo.jointBuyersCount = 1;
        srInfo.agencyAvailable = True;
        srInfo.buyerTypeCountryOfResidence =True;
        srInfo.cseId = testCase.Id;
        srInfo.untrackedAgency = 'test';
        srInfo.isBuyerPOA =True;
        
        Test.startTest();
        BuyerDetailsLwcController.BuyersDetails result = BuyerDetailsLwcController.createBuyer(primaryBuyer, jointBuyers, srInfo, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        //    System.assertEquals('success', result.success, 'Operation should be successful');
    }
    
    @isTest
    static void testCreateBuyerCorporate() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c  sb =[Select id from Sales_Booking__c];
        Case testCase = [Select id from Case];
        // Create test data
        BuyerDetailsLwcController.BuyerWrapper primaryBuyer = new BuyerDetailsLwcController.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(
            Company__c = 'Test',
            Trade_License_Number__c = '987971234567890',
            Country_of_Registration__c = 'United Arab Emirates'
        );
        
        
        BuyerDetailsLwcController.SRInfo srInfo = new BuyerDetailsLwcController.SRInfo();
        srInfo.customerUnitId = testUnit.Id;
        srInfo.buyerType = 'Corporate';
        srInfo.requestType = 'Test Type';
        srInfo.jointBuyersCount = 0;
        srInfo.agencyAvailable = True;
        srInfo.buyerTypeCountryOfResidence =True;
        srInfo.cseId = testCase.Id;
        srInfo.untrackedAgency = 'test';
        srInfo.isBuyerPOA =True;
        
        Test.startTest();
        BuyerDetailsLwcController.BuyersDetails result = BuyerDetailsLwcController.createBuyer(primaryBuyer, null, srInfo, null);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        //    System.assertEquals('success', result.success, 'Operation should be successful');
    }
    
    @isTest
    static void testSaveDraft() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c  sb =[Select id from Sales_Booking__c];
        Case testCase = [Select id from Case];
        // Create test data
        BuyerDetailsLwcController.BuyerWrapper primaryBuyer = new BuyerDetailsLwcController.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Draft',
            Email__c = 'draft@test.com',
            Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971'
        );
        
        List<BuyerDetailsLwcController.BuyerWrapper> jointBuyers = new List<BuyerDetailsLwcController.BuyerWrapper>();
        
        BuyerDetailsLwcController.SRInfo srInfo = new BuyerDetailsLwcController.SRInfo();
        srInfo.customerUnitId = testUnit.Id;
        srInfo.buyerType = 'Individual';
        srInfo.requestType = 'Test Type';
        srInfo.jointBuyersCount = 0;
        srInfo.agencyAvailable = True;
        srInfo.agencyId = null;
        srInfo.cseId = testCase.Id;
        srInfo.untrackedAgency = 'test';
        srInfo.isBuyerPOA =true;        
        srInfo.isSellerPOA =false;        
        
        Test.startTest();
        BuyerDetailsLwcController.BuyersDetails result = BuyerDetailsLwcController.saveDraft(primaryBuyer, jointBuyers, srInfo, null);
        Test.stopTest();
        
        //System.assertNotEquals(null, result, 'Result should not be null');
        //System.assertEquals('success', result.success, 'Operation should be successful');
    }
    
    @isTest
    static void testGetDraftBuyersDetails() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Sales_Booking__c  sb =[Select id from Sales_Booking__c];
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        BuyerDetailsLwcController.DraftedBuyerDetails result = BuyerDetailsLwcController.getDraftBuyersDetails(testCase.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals(null, result.primaryBuyer, 'Primary buyer should not be null');
    }
    @isTest
    static void testGetDocumentsToUpload() {
        
        List<CRM_Mandatory_Document__mdt> testRecords  = [Select Id from CRM_Mandatory_Document__mdt];
        // Call the method
        Test.startTest();
        BuyerDetailsLwcController.DocumentsWrapper result = BuyerDetailsLwcController.getDocumentsToUpload('Test Process');
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(null, result, 'Result should not be null');
        
        // Verify Individual documents
        System.assertNotEquals(null, result.lstIndividual, 'Individual list should not be null');
        //     System.assertEquals(1, result.lstIndividual.size(), 'Should have 1 Individual document');
        //      CRM_Mandatory_Document__mdt individualDoc = result.lstIndividual[0];
        //      System.assertEquals('Individual', individualDoc.Buyer_Type__c, 'Should be Individual type');
        //     System.assertEquals('Test Process', individualDoc.Support_Process__c, 'Should match test process');
        
        
    }
    
    @isTest
    static void testGetDocumentsToUploadNoResults() {
        List<CRM_Mandatory_Document__mdt> testRecords  = [Select Id from CRM_Mandatory_Document__mdt];
        // Test with a non-existent support process
        Test.startTest();
        BuyerDetailsLwcController.DocumentsWrapper result = BuyerDetailsLwcController.getDocumentsToUpload('Non Existent Process');
        Test.stopTest();
        
        // Verify empty results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.lstIndividual.size(), 'Individual list should be empty');
        System.assertEquals(0, result.lstCorporate.size(), 'Corporate list should be empty');
        System.assertEquals(0, result.lstAdditionalDocs.size(), 'Additional docs list should be empty');
    }
    
    @isTest
    static void testCreateCaseWithNull() {
        Test.startTest();
        try {
            BuyerDetailsLwcController.createCase(null,null,null);
        } catch (Exception e) {
            // expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCreateCaseInsert() {
        Case c = new Case();
        Test.startTest();
        Case result = BuyerDetailsLwcController.createCase(c,null,null);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateCaseUpdate() {
        Case existing = [SELECT Id, Status FROM Case LIMIT 1];
        existing.Status = 'Some Status';
        Test.startTest();
        Case result = BuyerDetailsLwcController.createCase(existing,null,null);
        Test.stopTest();
    }
    
    @isTest
    static void testDeleteCaseIfNew() {
        Case c = new Case(Status = 'Draft', RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Assignment').getRecordTypeId());
        insert c;
        Buyer__c b = new Buyer__c(Name = 'TestBuyer', Primary_Party__c = true, Case__c = c.Id);
        insert b;
        
        Test.startTest();
        BuyerDetailsLwcController.deleteCaseIfNew(c.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateBuyersNullList() {
        Case c = new Case(Status = 'Draft', RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Assignment').getRecordTypeId());
        insert c;
        
        Test.startTest();
        Map<String, Object> result = BuyerDetailsLwcController.createBuyers(null, c);
        Test.stopTest();
    }
    
    @isTest
    static void testUploadFileAndDeleteFileBK() {
        Account acc = new Account(Name='FileTestAccount');
        insert acc;
        
        BuyerDetailsLwcController.FileUploadWrapper fw = new BuyerDetailsLwcController.FileUploadWrapper();
        fw.Title = 'TestFile';
        fw.PathOnClient = 'TestFile.txt';
        fw.docName = 'TestDoc';
        fw.VersionData = EncodingUtil.base64Encode(Blob.valueOf('Test Content'));
        
        Test.startTest();
        List<Map<String, String>> uploadResult = BuyerDetailsLwcController.uploadFile(acc.Id, new List<BuyerDetailsLwcController.FileUploadWrapper>{fw});
        
        String docId = uploadResult.size() > 0 ? uploadResult[0].get('docId') : null;
        
        BuyerDetailsLwcController.deleteFileBK(docId, acc.Id);
        BuyerDetailsLwcController.deleteFileBK(null, acc.Id);
        Test.stopTest();
    }
    @isTest
    static void testfetchMetadataFldMapping() {
        Test.startTest();
        BuyerDetailsLwcController.fetchMetadataFldMapping();
        Test.stopTest();
    }
    
    
    @isTest
    static void testSubmitInvoicesWithEmptyList() {
        Test.startTest();
        BuyerDetailsLwcController.Result res = BuyerDetailsLwcController.submitInvoices(new List<Id>(), null);
        Test.stopTest();
    }
    
    @isTest
    static void testSubmitInvoicesWithData() {
        Customer_Unit__c CU = [SELECT Id FROM Customer_Unit__c WHERE Unit_Active__c = 'Yes' limit 1];
        Date handoverDate = Date.today().addDays(10);
        Project__c project = new Project__c(
            Name = 'Test Project',
            Anticipated_Handover_Date__c = handoverDate
        );
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id, Token_Acknowledgement__c = true);
        insert salesBooking;        
        Selected_Payment_Plan__c sp =  new Selected_Payment_Plan__c(Status__c = 'Active', Customer_Unit__c = CU.Id, Is_Active__c = true, Sales_Booking__c = salesBooking.Id);
        insert sp;
        
        Payment_Line_Item__c testSelectedPaymentLineItem = new Payment_Line_Item__c(
            
            Payment_Date__c = system.today(),
            //Total_Amount_Incl_VAT__c = 1000,
            Selected_Payment_Plan__c = sp.id,
            Installment__c =  'test',
            Invoice_Generated__c = false,
            Percent__c = 10
        );
        insert testSelectedPaymentLineItem;
        
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__r.Is_Active__c = true AND  Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = 'Yes'  AND (Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c=true OR Selected_Payment_Plan__r.Sales_Booking__r.Is_Migrated__c=true) LIMIT 1];
        Case c = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        BuyerDetailsLwcController.Result res = BuyerDetailsLwcController.submitInvoices(new List<Id>{pli.Id}, c.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateInvoicesFromCase() {
        Case c = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        BuyerDetailsLwcController.Result res = BuyerDetailsLwcController.createInvoicesFromCase(c.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateInvoicesFromCase2() {
        Case c = [SELECT Id FROM Case LIMIT 1];
        
        Customer_Unit__c CU = [SELECT Id FROM Customer_Unit__c WHERE Unit_Active__c = 'Yes' limit 1];
        Date handoverDate = Date.today().addDays(10);
        Project__c project = new Project__c(
            Name = 'Test Project',
            Anticipated_Handover_Date__c = handoverDate
        );
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id, Token_Acknowledgement__c = true);
        insert salesBooking;        
        Selected_Payment_Plan__c sp =  new Selected_Payment_Plan__c(Status__c = 'Active', Customer_Unit__c = CU.Id, Is_Active__c = true, Sales_Booking__c = salesBooking.Id);
        insert sp;
        
        Payment_Line_Item__c testSelectedPaymentLineItem = new Payment_Line_Item__c(
            Case__c = c.Id,
            Payment_Date__c = system.today(),
            //Total_Amount_Incl_VAT__c = 1000,
            Selected_Payment_Plan__c = sp.id,
            Installment__c =  'test',
            Invoice_Generated__c = false,
            Percent__c = 10
        );
        insert testSelectedPaymentLineItem;
        
        Test.startTest();
        BuyerDetailsLwcController.Result res = BuyerDetailsLwcController.createInvoicesFromCase(c.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateBuyers() {
        Case c = [SELECT Id,Existing_Customer_Unit__r.Sales_Booking__c FROM Case LIMIT 1];
        List<Buyer__c> buyersList = new List<Buyer__c>();
        Buyer__c primaryBuyer = new Buyer__c(
            Sales_Booking__c = c.Existing_Customer_Unit__r.Sales_Booking__c,
            Name = 'John Doe',
            Primary_Party__c = true,
            Country_of_Residence__c = 'United Arab Emirates'
        );
        buyersList.add(primaryBuyer);
        
        Buyer__c jointBuyer = new Buyer__c(
            Sales_Booking__c = c.Existing_Customer_Unit__r.Sales_Booking__c,
            Name = 'Jane Doe',
            Primary_Party__c = false
        );
        buyersList.add(jointBuyer);
        
        Test.startTest();
        Map<String, Object> result = BuyerDetailsLwcController.createBuyers(buyersList, c);
        Test.stopTest();
    }
    
    @isTest
    static void testDeleteFileBKWithRecordId() {
        
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Handover Notice Test Document',
            PathOnClient = 'HandoverNotice.pdf',
            VersionData = Blob.valueOf('Test file content for handover notice'),
            Document_Type__c = 'Handover Notice'
        );
        insert cv;
        
        ContentVersion insertedCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = insertedCV.ContentDocumentId,
            LinkedEntityId = testAccount.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert cdl;
        
        List<ContentDocumentLink> links = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :testAccount.Id];
        System.assertEquals(1, links.size(), 'Document should be linked to the account.');
        
        ContentDocument doc = [
            SELECT Id 
            FROM ContentDocument 
            WHERE Id = :insertedCV.ContentDocumentId 
            LIMIT 1
        ];
        
        Test.startTest();
        BuyerDetailsLwcController.deleteFileBK(null, testAccount.Id);
        Test.stopTest();
        
        Boolean docExists = [SELECT COUNT() FROM ContentDocument WHERE Id = :doc.Id] > 0;
        System.assertEquals(false, docExists, 'The document should be deleted.');
    }
    
    @isTest
    static void testDeleteFileBKDocId() {
        
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Handover Notice Test Document',
            PathOnClient = 'HandoverNotice.pdf',
            VersionData = Blob.valueOf('Test file content for handover notice'),
            Document_Type__c = 'Handover Notice'
        );
        insert cv;
        
        ContentVersion insertedCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = insertedCV.ContentDocumentId,
            LinkedEntityId = testAccount.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert cdl;
        
        List<ContentDocumentLink> links = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :testAccount.Id];
        System.assertEquals(1, links.size(), 'Document should be linked to the account.');
        
        ContentDocument doc = [
            SELECT Id 
            FROM ContentDocument 
            WHERE Id = :insertedCV.ContentDocumentId 
            LIMIT 1
        ];
        
        Test.startTest();
        BuyerDetailsLwcController.deleteFileBK(doc.Id, testAccount.Id);
        Test.stopTest();
        
        Boolean docExists = [SELECT COUNT() FROM ContentDocument WHERE Id = :doc.Id] > 0;
        System.assertEquals(false, docExists, 'The document should be deleted.');
    }
    
    // @isTest
    // static void testgetUncoveredLines() {
    //     Test.startTest();
    //     BuyerDetailsLwcController.getUncoveredLines();
    //     Test.stopTest();
    // }
}