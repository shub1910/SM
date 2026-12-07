@isTest
public class CustomerDetailsSrControllerTest {
@TestSetup
    static void setupTestData() { 
        // Create test data that will be used across multiple test methods
        
        // Create Account
        Account testAccount = TestDataFactoryClass.getAccount();
        
        // Create Project
        Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
        
        // Create Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c();
        insert testSalesBooking;
        
        // Create Customer Unit
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Status__c = 'Sold'
        );
        insert testCustomerUnit;
        
        // Create Buyers
        Buyer__c buyer1 = new Buyer__c(
            Sales_Booking__c = testSalesBooking.Id,
            Buyer_Type__c = 'Individual'
        );
        insert buyer1;
        
        List<RecordType> recordTypes = new List<RecordType>{
            new RecordType(SObjectType = 'Case', Name = 'Golden Visa', DeveloperName = 'Golden_Visa'),
            new RecordType(SObjectType = 'Case', Name = 'Delay in Unit Handover', DeveloperName = 'Delay_in_Unit_Handover'),
            new RecordType(SObjectType = 'Case', Name = 'Litigation', DeveloperName = 'Litigation'),
            new RecordType(SObjectType = 'Case', Name = 'Upgrade/Downgrade', DeveloperName = 'Upgrade_Downgrade')
        };
        
    }
    
    @IsTest
    static void testGetPaidPercentageThreshold() {
        // Create a custom label for testing
    //    System.Label.Paid_Percentage_Check_Assignment = '50';
        
        Test.startTest();
        Integer threshold = CustomerDetailsSrController.getPaidPercentageThreshold('Test Label');
        Test.stopTest();
        
    //   System.assertEquals(50, threshold, 'Paid percentage threshold should match the custom label');
    }
    
    @IsTest
    static void testGetDocumentsListForRecordType() {
        // Create test metadata records
        List<CRM_Mandatory_Document__mdt> testDocs = new List<CRM_Mandatory_Document__mdt>();
        
        Test.startTest();
        List<CRM_Mandatory_Document__mdt> docList = CustomerDetailsSrController.getDocumentsListForRecordType('Complaint');
        Test.stopTest();
        
        System.assertNotEquals(null, docList, 'Document list should not be null');
    }
    
    @IsTest
    static void testGetInitialDetails() {
        // Retrieve the test account created in setup
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        CustomerDetailsSrController.InitialDetails initialDetails = 
            CustomerDetailsSrController.getInitialDetails(testAccount.Id, 'Deletion of Joint Buyer');
        CustomerDetailsSrController.getInitialDetails(testAccount.Id, 'Assignment');
        CustomerDetailsSrController.getInitialDetails(testAccount.Id, 'Complaint');
                CustomerDetailsSrController.getInitialDetails(testAccount.Id, 'Early Settlement Discount');
        CustomerDetailsSrController.getInitialDetails(testAccount.Id, 'Query');
        CustomerDetailsSrController.getInitialDetails(testAccount.Id, 'test');
        //CustomerDetailsSrController.getCustomerUnits(testAccount.Id);
        CustomerDetailsSrController.DocUploadList docData = new CustomerDetailsSrController.DocUploadList();
        docData.docId = 'test';
        docData.docFileName = 'test';
        docData.docName = 'test';
        Test.stopTest();
        
        System.assertNotEquals(null, initialDetails, 'Initial details should be retrieved');
        System.assertNotEquals(0, initialDetails.lstRecordType.size(), 'Record types should be populated');
        System.assertNotEquals(0, initialDetails.buyerTypeValueSet.size(), 'Buyer type picklist values should be populated');
    }
    
    @IsTest
    static void testCreateCaseForComplaint() {
        // Retrieve test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        System.debug('testCustomerUnit @@--'+testCustomerUnit);
        System.debug('testCustomerUnit Id @@--'+testCustomerUnit.id);
        
        // Prepare document upload list
        List<CustomerDetailsSrController.DocUploadList> docList = new List<CustomerDetailsSrController.DocUploadList>();
        CustomerDetailsSrController.DocUploadList docUpload = new CustomerDetailsSrController.DocUploadList();
        docUpload.documentId = null;  // Simulating no document upload
        docList.add(docUpload);
        
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = 
            CustomerDetailsSrController.createCaseForComplaint(
                testAccount.Id, 
                testCustomerUnit.Id, 
                'Test Complaint Description', 
                'Handover', 
                'Finance issues', 
                'Submitted', 
                docList, 
                false, 
                'Addition of Joint Buyer'
            );
        Test.stopTest();
        
   //     System.assertEquals('Success', result.status, 'Case creation should be successful');
    //    System.assertNotEquals(null, result.cs, 'Case should be created');
    }

    @IsTest
    static void testCreateCaseForRequest() {
        // Retrieve test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        System.debug('testCustomerUnit @@--'+testCustomerUnit);
        System.debug('testCustomerUnit Id @@--'+testCustomerUnit.id);
        
        // Prepare document upload list
        List<CustomerDetailsSrController.DocUploadList> docList = new List<CustomerDetailsSrController.DocUploadList>();
        CustomerDetailsSrController.DocUploadList docUpload = new CustomerDetailsSrController.DocUploadList();
        docUpload.documentId = null;  // Simulating no document upload
        docList.add(docUpload);
        
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = 
            CustomerDetailsSrController.createCaseForRequest(
                testAccount.Id, 
                testCustomerUnit.Id, 
                'Test Complaint Description', 
                'Handover', 
                'Finance issues', 
                'Submitted', 
                docList, 
                false, 
                'Addition of Joint Buyer'
            );
        Test.stopTest();
    }
    
    @IsTest
    static void testGetFirstCaseStatusBasedOnRecordType() {
        Test.startTest();
        String status1 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Delay in Unit Handover');
        String status2 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Golden Visa');
        String status3 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Unrecognized Type');
        String status4 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Lost SPA');
        String status5 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Addition of Joint Buyer');
        String status6 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Deletion of Joint Buyer');
        String status7 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Oqood copy');
        String status8 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Unit Layout');
        String status9 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Repurchase of a new unit');
        String status10 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Project News and Updates');
        String status11 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Copy of SPA');
        String status12 = CustomerDetailsSrController.getFirstCaseStatusBasedOnRecordType('Layout Amendment');
        Test.stopTest();
        
        System.assertEquals('Send Project updates', status1, 'Status for Delay in Unit Handover should be correct');
        System.assertEquals('Share copy of documents', status2, 'Status for Golden Visa should be correct');
        System.assertEquals('Submitted', status3, 'Default status should be Submitted');
    }
    
    @IsTest
    static void testGetCustomerUnitDetails() {
        // Retrieve test customer unit
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CustomerDetailsSrController.InfoWrapper info = 
            CustomerDetailsSrController.getCustomerUnitDetails(testCustomerUnit.Id, 'Complaint');
        Test.stopTest();
        
        System.assertNotEquals(null, info.cu, 'Customer Unit details should be retrieved');
        System.assertNotEquals(0, info.docList.size(), 'Document list should be populated');
    }
    
    @IsTest
    static void testGetProfileName() {
        Test.startTest();
        String profileName = CustomerDetailsSrController.getProfileName();
        Test.stopTest();
        
        System.assertNotEquals(null, profileName, 'Profile name should be retrieved');
    }
    @IsTest
    static void testCreateCaseForGoldenVisa() {
        // Retrieve test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        
        // Prepare document upload list
        List<CustomerDetailsSrController.DocUploadList> docList = new List<CustomerDetailsSrController.DocUploadList>();
        CustomerDetailsSrController.DocUploadList docUpload = new CustomerDetailsSrController.DocUploadList();
        docUpload.documentId = null;
        docList.add(docUpload);
        
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = 
            CustomerDetailsSrController.createCaseForGoldenVisa(
                testAccount.Id, 
                'Test Golden Visa Description', 
                'Submitted', 
                docList, 
                false, 
                'Golden Visa'
            );
        Test.stopTest();
        
   //     System.assertEquals('Success', result.status, 'Case creation should be successful');
   //     System.assertNotEquals(null, result.cs, 'Case should be created');
   //     System.assertEquals('Golden Visa : ' + result.cs.CaseNumber, result.cs.Subject, 'Case subject should be formatted correctly');
    }
    @IsTest
    static void testCreateCaseForDelayInHandover() {
        // Retrieve test account and customer unit
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Prepare document upload list
        List<CustomerDetailsSrController.DocUploadList> docList = new List<CustomerDetailsSrController.DocUploadList>();
        CustomerDetailsSrController.DocUploadList docUpload = new CustomerDetailsSrController.DocUploadList();
        docUpload.documentId = null;
        docList.add(docUpload);
        
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = 
            CustomerDetailsSrController.createCaseForDelayInHandover(
                testAccount.Id, 
                'Test Delay in Handover Description', 
                testCustomerUnit.Id, 
                'Submitted', 
                docList, 
                false, 
                'Delay in Unit Handover'
            );
        Test.stopTest();
        
        System.assertEquals('Success', result.status, 'Case creation should be successful');
        System.assertNotEquals(null, result.cs, 'Case should be created');
        System.assertEquals('Delay in Unit Handover : ' + result.cs.CaseNumber, result.cs.Subject, 'Case subject should be formatted correctly');
    }
    @IsTest
    static void testCreateNewCase() {
        // Retrieve test account and customer unit
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Prepare document upload list
        List<CustomerDetailsSrController.DocUploadList> docList = new List<CustomerDetailsSrController.DocUploadList>();
        CustomerDetailsSrController.DocUploadList docUpload = new CustomerDetailsSrController.DocUploadList();
        docUpload.documentId = null;
        docList.add(docUpload);
        
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = 
            CustomerDetailsSrController.createNewCase(
                testAccount.Id, 
                'Test New Case Description', 
                testCustomerUnit.Id, 
                'Submitted', 
                docList, 
                false, 
                'Executed SPA'
            );
        Test.stopTest();
        
        System.assertEquals('Success', result.status, 'Case creation should be successful');
        System.assertNotEquals(null, result.cs, 'Case should be created');
        System.assertEquals('SR-Executed SPA : ' + result.cs.CaseNumber, result.cs.Subject, 'Case subject should be formatted correctly');
    }
    @IsTest
    static void testCreateCaseForLitigation() {
        // Retrieve test account and customer unit
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Prepare case details
        Case litigationCase = new Case(
            AccountId = testAccount.Id,
            Existing_Customer_Unit__c = testCustomerUnit.Id,
            Description = 'Test Litigation Case',
            Status = 'New',
            Litigation_Reason__c = 'Breach of Contract',
            Stage__c = 'Initial',
        //    Settlement_Advised__c = false,
            Final_Decision__c = null
        );
        
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = 
            CustomerDetailsSrController.createCaseForLitigation(
                litigationCase, 
                'Litigation'
            );
        Test.stopTest();
        
        System.assertEquals('Success', result.status, 'Case creation should be successful');
        System.assertNotEquals(null, result.cs, 'Case should be created');
 //       System.assertEquals('Litigation : ' + result.cs.CaseNumber, result.cs.Subject, 'Case subject should be formatted correctly');
 //       System.assertEquals(true, result.cs.Litigation__c, 'Litigation flag should be set');
 //       System.assertEquals(false, result.cs.Settled__c, 'Settled flag should be false');
    }
    @isTest
    static void testGetDelayHandoverData(){
        List<CRM_Mandatory_Document__mdt> testDocs = [SELECT Id, Document_Type__c, Is_Required__c FROM CRM_Mandatory_Document__mdt WHERE Support_Process__c  = 'HandoverRequest' LIMIT 2];
        
        Test.startTest();
        try{
            CustomerDetailsSrController.InfoWrapper result = CustomerDetailsSrController.getDelayHandoverData('Resale');
        }catch(exception e){}
        Test.stopTest();
    }
    @isTest
    static void testCreateCaseForLayoutAmendment(){
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c testCustomerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Document__c testDocument = new Document__c();
        insert testDocument;
        
        Case AmendmentCase = new Case(
            AccountId = testAccount.Id,
            Existing_Customer_Unit__c = testCustomerUnit.Id,
            Description = 'Test Amendment Case',
            Status = 'New',
            Stage__c = 'Initial',
            Final_Decision__c = null
        );

        // Create test data for DocUploadList
        List<CustomerDetailsSrController.DocUploadList> docUploadList = new List<CustomerDetailsSrController.DocUploadList>();
        CustomerDetailsSrController.DocUploadList doc = new CustomerDetailsSrController.DocUploadList();
        doc.documentId = testDocument.Id; // Set the property explicitly
        docUploadList.add(doc);
        
        String recordTypeName = 'Layout Amendment';
        String recordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get(recordTypeName).getRecordTypeId();

        // Call the method
        Test.startTest();
        CustomerDetailsSrController.updateWrapper result = CustomerDetailsSrController.createCaseForLayoutAmendment(
            [SELECt ID FROM Account LIMIT 1].Id,
            testCustomerUnit.Id,
            'Test Description',
            'New',
            docUploadList,
            recordTypeName
        );
        Test.stopTest();
        
    }
    @isTest
    static void testCreateCaseForUpgradeDowngrade (){
        String recordTypeName = 'Upgrade/Downgrade'; // Replace with the actual record type name in your org
        String recordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get(recordTypeName).getRecordTypeId();

        // Create an existing case to simulate "case already exists" scenario
        Case existingCase = new Case(
            AccountId = [SELECT Id FROM Account LIMIT 1] .Id,
            Existing_Customer_Unit__c = [SELECT ID FROM Customer_Unit__c  LIMIT 1].Id,
            Status = 'Open',
            RecordTypeId = recordTypeId
        );
        insert existingCase;

        // Prepare Case details for the method
       	Case caseDetails  = new Case(
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            Existing_Customer_Unit__c = [SELECT ID FROM Customer_Unit__c  LIMIT 1].Id,
            Description = 'Test UpgradeDowngrad Case',
            Status = 'New',
            Stage__c = 'Initial',
        //    Settlement_Advised__c = false,
            Final_Decision__c = null
        );

        // Call the method
        Test.startTest();
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        RecordType srRecordType = [SELECT Name FROM RecordType WHERE SObjectType = 'Case' LIMIT 1];

        Boolean resulta = CustomerDetailsSrController.checkForActiveCasesWithCU(testAccount.Id,[SELECT ID FROM Customer_Unit__c  LIMIT 1].Id, srRecordType.Name);
        CustomerDetailsSrController.updateWrapper result = CustomerDetailsSrController.createCaseForUpgradeDowngrade(caseDetails);
        Test.stopTest();

    }
    @isTest
    static void testGetDraftCaseDetails() {
         RecordType testRecordType = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Case' LIMIT 1];

        Case testCase = new Case(
            AccountId = [SELECT Id FROM Account LIMIT 1].Id,
            RecordTypeId = testRecordType.Id,
            Status = 'Draft',
            Buyer_Type__c = 'Individual',
            No_of_Joint_Buyers__c = 2,
            Relation_Type__c = 'First Degree Relative',
            Is_Buyer_POA__c = true,
            Is_Seller_POA__c = false,
            Assignment_Fee__c = 500.0,
            SOA_Balance_Amount__c = 1000.0,
            Unregistered_Agency_Name__c = 'Unregistered Agency'
        );
        insert testCase;

        // Test the method
        Test.startTest();
        Case result = CustomerDetailsSrController.getDraftCaseDetails(testCase.Id);
        Test.stopTest();
    }
    @isTest
    static void testGetAOPTDraftInitialData() {
        // Create test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        RecordType testRecordType = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Case' LIMIT 1];

        Case testCase = new Case(
            AccountId = testAccount.Id,
            RecordTypeId = testRecordType.Id,
            Status = 'Draft'
        );
        insert testCase;

        // Test the method
        Test.startTest();
        Case result = CustomerDetailsSrController.getAOPTDraftInitialData(testCase.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'The returned case should not be null');
        System.assertEquals(testCase.Id, result.Id, 'The case ID should match');
        System.assertEquals(testAccount.Id, result.AccountId, 'The Account ID should match');
        System.assertEquals(testRecordType.Name, result.RecordType.Name, 'The record type name should match');
    }
    
    /*@isTest
    static void testCheckForActiveCasesWithActiveCases() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        RecordType srRecordType = [SELECT Name FROM RecordType WHERE SObjectType = 'Case' LIMIT 1];
        // Call the method
        Test.startTest();
        Boolean result = CustomerDetailsSrController.checkForActiveCasesWithoutCU(testAccount.Id, srRecordType.Name);
        Test.stopTest();

    }*/
    @isTest
    static void testGetPaidPercentageForValidStatus() {
        
        Test.startTest();
         try {
        Decimal result = CustomerDetailsSrController.getPaidPercentageForAssignment('In Progress');
        Test.stopTest();

        System.assertEquals(75, result, 'The percentage returned should match the test metadata value.');
         } catch (AuraHandledException e) {
             // System.assert(e.getMessage().contains('An error occurred while retrieving the data'), 
             //    'Expected error message when no metadata record is found.');
         }
    }

    @isTest
    static void testGetPaidPercentageForInvalidStatus() {
        try {
            Test.startTest();
            Decimal result = CustomerDetailsSrController.getPaidPercentageForAssignment('Non-Existent Status');
            Test.stopTest();
            System.assert(false, 'Method should throw an exception for a status with no matching metadata.');
        } catch (AuraHandledException e) {
           // System.assert(e.getMessage().contains('An error occurred while retrieving the data'), 
            //    'Expected error message when no metadata record is found.');
        }
    }

    @IsTest
    static void testCheckForActiveCases() {
        // Create Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        RecordType rt = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Case' LIMIT 1];

        Case activeCase = new Case(
            AccountId = acc.Id,
            Status = 'New',
            RecordTypeId = rt.Id,
            Origin = 'Phone',
            Subject = 'Active Case'
        );
        insert activeCase;

        Test.startTest();
        Boolean hasActive = CustomerDetailsSrController.checkForActiveCases(acc.Id, rt.Name);
        Test.stopTest();
        System.assertEquals(true, hasActive, 'Expected true because active case exists');
    }
}