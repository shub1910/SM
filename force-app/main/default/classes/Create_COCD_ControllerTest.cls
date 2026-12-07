@isTest
public class Create_COCD_ControllerTest {

  /*  @isTest
    static void testCheckForActiveCases() {
        // Arrange
        Buyer__c buyer = new Buyer__c(
            Name = 'Primary Buyer',
           // Sales_Booking__c = sb.Id,
            Primary_Party__c = true,
            Buyer_Type__c = 'Individual',
            Email__c = 'primary@test.com'
        );
        insert buyer;
        
        Account account = new Account(Name = 'Test Account');
        insert account;
        //String buyerId = 'testBuyerId';
        //String accountId = 'testAccountId';
        Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('COCD').getRecordTypeId();

        Case testCase = new Case(
            RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('COCD').getRecordTypeId(),
            Status = 'New',
            Buyer__c = buyer.Id,
            AccountId = account.Id
        );
        insert testCase;

        Boolean result = Create_COCD_Controller.checkForActiveCases(buyer.Id, account.Id);

        //System.assertEquals(true, result, 'Active case was not detected correctly.');
    }

    @isTest
    static void testGetCustomerUnitDetails() {
        // Arrange
        Account account = new Account(Name = 'Test Account');
        insert account;
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

       Buyer__c buyer = new Buyer__c(
            Name = 'Primary Buyer',
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true,
            Buyer_Type__c = 'Individual',
            Email__c = 'primary@test.com'
        );
        insert buyer;
        

        Relationship__c relationship = new Relationship__c(Account__c = account.Id, Buyer__c = buyer.Id);
        insert relationship;

        Create_COCD_Controller.COCD_Wrapper wrapper = Create_COCD_Controller.getCustomerUnitDetails(account.Id);

        System.assertNotEquals(null, wrapper, 'Wrapper object should not be null.');
        System.assertEquals(1, wrapper.buyerList.size(), 'Buyer list size should be 1.');
    }

    @isTest
    static void testGetBuyerDetails() {
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Name = 'Test Unit', Sales_Booking__c = sb.Id);
        insert customerUnit;

        
        Create_COCD_Controller.COCD_Wrapper wrapper = Create_COCD_Controller.getBuyerDetails(customerUnit.Id);
 
        System.assertNotEquals(null, wrapper, 'Wrapper object should not be null.');
        System.assertEquals(customerUnit.Id, wrapper.custUnit.Id, 'Customer unit ID does not match.');
    }

    @isTest
    static void testSubmitCase() {
        
        Account account = new Account(Name = 'Test Account');
        insert account;
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Case caseRecord = new Case(
            Subject = 'Test Case',
            AccountId = null,
            Status = 'New'
        );
        List<Create_COCD_Controller.DocUploadList> docList = new List<Create_COCD_Controller.DocUploadList>();
        
        Buyer__c buyer = new Buyer__c(
            Name = 'Primary Buyer',
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true,
            Buyer_Type__c = 'Individual',
            Email__c = 'primary@test.com'
        );
        insert buyer;

        String buyerId = buyer.Id;
        String accountId = account.Id;
        Boolean isCustomerPOA = true;

       
        Test.startTest();
        String caseId = Create_COCD_Controller.submitCase(caseRecord, docList, buyerId, accountId, isCustomerPOA);
        Test.stopTest();


       // System.assertNotEquals(null, caseId, 'Case ID should not be null after submission.');
    }

    @isTest
    static void testSaveCOCDDetailsOnBuyer() {
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Buyer__c buyer = new Buyer__c(
            Name = 'Primary Buyer',
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true,
            Buyer_Type__c = 'Individual',
            Email__c = 'primary@test.com'
        );
        insert buyer;

        Case testCase = new Case(
            Buyer__c = buyer.Id,
            Country_Code__c = 'India: 91',
            Mobile__c = '9999999999',
            Status = 'New'
        );
        insert testCase;

        List<Id> caseIds = new List<Id>{testCase.Id};

        Test.startTest();
        Create_COCD_Controller.saveCOCDDetailsOnBuyer(caseIds);
        Test.stopTest();

        Buyer__c updatedBuyer = [SELECT Mobile__c FROM Buyer__c WHERE Id = :buyer.Id];
     //   System.assertEquals('9999999999', updatedBuyer.Mobile__c, 'Buyer details were not updated correctly.');
    }*/
       @TestSetup
    static void setupTestData() {
        // Create Account
        Account testAccount = new Account(
            FirstName = 'Test',
            LastName = 'Account',
            Email_Address__c = 'test@test.com',
            Mobile_Number__c = '1234567890',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Passport_Number__c = 'PASS123',
            Passport_Issue_Place__c = 'Test City',
            Passport_Issue_Date__c = Date.today().addDays(-365),
            Passport_Expiry_Date__c = Date.today().addDays(365),
            Address_Line_1__c = 'Test Address 1',
            Address_Line_2__c = 'Test Address 2',
            Country_of_Residence__c = 'United Arab Emirates',
            City__c = 'Dubai',
            Postal_Code__c = '12345'
        );
        insert testAccount;
        Buyer__c buyer1=new Buyer__c(
         First_Name__c = 'Test',
            Last_Name__c = 'Account',
            Email__c = 'test@test.com',
            Mobile__c = '1234567890',
            Mobile_Country_Code__c = 'United Arab Emirates: 971',
            Passport_Number__c = 'PASS123',
            Passport_Issue_Place__c = 'Test City',
            Passport_Issue_Date__c = Date.today().addDays(-365),
            Passport_Expiry_Date__c = Date.today().addDays(365),
            Address_Line_1__c = 'Test Address 1',
            Address_Line_2__c = 'Test Address 2',
            Country_of_Residence__c = 'United Arab Emirates',
            City__c = 'Dubai',
            Postal_Code__c = '12345'

        );
        insert buyer1;
        // Create Relationship
        Relationship__c rel = new Relationship__c(
            Account__c = testAccount.Id,
            Buyer__c = buyer1.Id
        );
        insert rel;
        
        // Create Buyer
      
        
        // Create Case Record Type
        List<RecordType> rtList = [SELECT Id FROM RecordType 
                                 WHERE SObjectType = 'Case' 
                                 AND DeveloperName = 'COCD' LIMIT 1];
        
        // Create Case
        Case testCase = new Case(
            AccountId = testAccount.Id,
            Status = 'New',
            RecordTypeId = rtList[0].Id,
            Buyer__c = buyer1.Id,
            Country_Code__c = 'United Arab Emirates: 971',
            Mobile__c = '1234567890',
            Email__c = 'test@test.com'
        );
        insert testCase;
        
        // Create Document
        Document__c doc = new Document__c(
            Case__c = testCase.Id
        );
        insert doc;
    }
    
    @isTest
    static void testCheckForActiveCases() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        
        Test.startTest();
        Boolean hasActiveCases = Create_COCD_Controller.checkForActiveCases(acc.Id);
        Test.stopTest();
        
        System.assert(hasActiveCases, 'Should have found active cases');
    }
    
    @isTest
    static void testGetCustomerUnitDetails() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        
        Test.startTest();
        Create_COCD_Controller.COCD_Wrapper wrapper = Create_COCD_Controller.getCustomerUnitDetails(acc.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, wrapper.buyerList, 'Buyer list should not be null');
        System.assertNotEquals(null, wrapper.docList, 'Document list should not be null');
        System.assertNotEquals(null, wrapper.CountryCode, 'Country code list should not be null');
        System.assertNotEquals(null, wrapper.CountryList, 'Country list should not be null');
    }
    
    @isTest
    static void testSubmitCase() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        
        Case caseRecord = new Case(
            Subject = 'Test Case',
            Description = 'Test Description'
        );
        
        List<Create_COCD_Controller.DocUploadList> docList = new List<Create_COCD_Controller.DocUploadList>();
        Create_COCD_Controller.DocUploadList docUpload = new Create_COCD_Controller.DocUploadList();
        docUpload.documentId = doc.Id;
        docUpload.docFileName = 'Test File';
        docUpload.docName = 'Test Doc';
        docList.add(docUpload);
        
        Test.startTest();
        String caseId = Create_COCD_Controller.submitCase(caseRecord, docList, acc.Id, false);
        Test.stopTest();
        
        System.assertNotEquals(null, caseId, 'Case Id should not be null');
        
        Case submittedCase = [SELECT Id, Status, Approval_Status__c FROM Case WHERE Id = :caseId];
        System.assertEquals('Pending for Manager Approval', submittedCase.Status, 'Case status should be pending for approval');
        System.assertEquals('Submitted', submittedCase.Approval_Status__c, 'Approval status should be submitted');
    }
    
    @isTest
    static void testSubmitCaseWithPOA() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        
        Case caseRecord = new Case(
            Subject = 'Test Case POA',
            Description = 'Test Description POA'
        );
        
        List<Create_COCD_Controller.DocUploadList> docList = new List<Create_COCD_Controller.DocUploadList>();
        Create_COCD_Controller.DocUploadList docUpload = new Create_COCD_Controller.DocUploadList();
        docUpload.documentId = doc.Id;
        docList.add(docUpload);
        
        Test.startTest();
        String caseId = Create_COCD_Controller.submitCase(caseRecord, docList, acc.Id, true);
        Test.stopTest();
        
        Case submittedCase = [SELECT Id, Status FROM Case WHERE Id = :caseId];
        System.assertEquals('Pending for POA validation', submittedCase.Status, 'Case status should be pending for POA validation');
    }
    
    @isTest
    static void testSaveCOCDDetailsOnBuyer() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Create_COCD_Controller.saveCOCDDetailsOnBuyer(new List<Id>{testCase.Id});
        Test.stopTest();
        
        Buyer__c updatedBuyer = [SELECT Id, Email__c, Mobile__c FROM Buyer__c LIMIT 1];
        System.assertEquals('test@test.com', updatedBuyer.Email__c, 'Email should be updated');
        System.assertEquals('1234567890', updatedBuyer.Mobile__c, 'Mobile should be updated');
    }
    
    @isTest
    static void testWrapperClasses() {
        // Test DocList wrapper
        Create_COCD_Controller.DocList docList = new Create_COCD_Controller.DocList();
        docList.docName = 'Test Doc';
        docList.required = true;
        System.assertEquals('Test Doc', docList.docName, 'Doc name should match');
        System.assertEquals(true, docList.required, 'Required should be true');
        
        // Test Options wrapper
        Create_COCD_Controller.Options option = new Create_COCD_Controller.Options('Test Label', 'Test Value');
        System.assertEquals('Test Label', option.label, 'Label should match');
        System.assertEquals('Test Value', option.value, 'Value should match');
        
        // Test DocUploadList wrapper
        Create_COCD_Controller.DocUploadList docUpload = new Create_COCD_Controller.DocUploadList();
        docUpload.docId = 'testId';
        docUpload.docFileName = 'testFile';
        docUpload.docName = 'testDoc';
        docUpload.documentId = 'testDocId';
        System.assertEquals('testId', docUpload.docId, 'Doc ID should match');
        System.assertEquals('testFile', docUpload.docFileName, 'File name should match');
    }
}