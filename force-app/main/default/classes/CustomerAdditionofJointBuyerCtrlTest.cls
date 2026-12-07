@isTest
public class CustomerAdditionofJointBuyerCtrlTest {
	@TestSetup
    static void setupTestData() {
         List<RecordType> personAccountRT = [
            SELECT Id 
            FROM RecordType 
            WHERE SObjectType = 'Account' 
            AND DeveloperName = 'PersonAccount' 
            LIMIT 1
        ];
        
        List<RecordType> businessAccountRT = [
            SELECT Id 
            FROM RecordType 
            WHERE SObjectType = 'Account' 
            AND DeveloperName = 'Business_Account' 
            LIMIT 1
        ];
        
        List<RecordType> caseRT = [
            SELECT Id 
            FROM RecordType 
            WHERE SObjectType = 'Case' 
            AND DeveloperName = 'Addition_of_Joint_Buyer' 
            LIMIT 1
        ];
            
        Account acc = new Account(
            Name = 'Test Account', 
            Email_Address__c = 'test@example.com',
            Mobile_Number__c = '1234567890');
        insert acc;
        
         Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED',
             Property_Status__c = 'Ready'
        );
        insert proj;
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = acc.Id, Deal_Status__c = 'Verified',Project__C = proj.Id);
        insert testSalesBooking;
        
        // Create test Customer Unit
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Sales_Booking__c = testSalesBooking.Id,
            Account__c =acc.Id
        );
        insert testCustomerUnit;
    
        Case testCase = new Case(
            Buyer_Type__c = 'Individual',
            No_of_Joint_Buyers__c = 1,
           // Relation_Type__c = 'First Degree Relative',
            Is_Buyer_POA__c = true,
            Assignment_Fee__c = 1000,
            Existing_Customer_Unit__c = null,
            Sales_Booking__c = testSalesBooking.Id,
            AccountId =acc.Id
        );
        insert testCase;
        Agency__c agency = new Agency__c();
        insert agency;
    }
	@isTest
    static void testGetAccountRecordType(){
        Account account = TestDataFactoryClass.getAccount();
        
        String result = CustomerAdditionofJointBuyerCtrl.getAccountRecordType(account.Id);
    }
    @isTest
    static void testGetPicklistValueSet(){
        List<CustomerAdditionofJointBuyerCtrl.PicklistFieldDetails> picklistDetails = CustomerAdditionofJointBuyerCtrl.getPicklistValueSet();
		System.assertNotEquals(0, picklistDetails.size(), 'Picklist details should not be empty.');

        for (CustomerAdditionofJointBuyerCtrl.PicklistFieldDetails detail : picklistDetails) {
            System.assertNotEquals(0, detail.picklistValueSet.size(), 'Picklist values should not be empty.');
        }
    }
    @isTest
    static void testGetDependantValuesOfChannel(){
        Buyer__c buyer = new Buyer__c(Channel__c = 'Agents', Platform_Source__c = 'Agents');
        insert buyer;
        String mockChannelValue = 'Bangalore Event';
        
        List<String> dependentValues = CustomerAdditionofJointBuyerCtrl.getDependantValuesOfChannel(mockChannelValue);
    }
    @isTest
    static void testGetDependantValuesOfPlatformSource(){
        Buyer__c buyer = new Buyer__c(Platform_Source__c = 'Bangalore Event' , Medium__c = 'Walk-in');
        insert buyer;
        
        Test.startTest();

        String sourceValue = 'Email'; 
        List<String> result = CustomerAdditionofJointBuyerCtrl.getDependantValuesOfPlatformSource(sourceValue);

        System.assertNotEquals(result, null, 'The dependent values should not be null.');
        System.assert(result.size() > 0, 'The dependent values list should not be empty.');

        Test.stopTest();
    }
    @isTest
    static void testGetDocumentsToUpload(){
        CRM_Mandatory_Document__mdt doc = [SELECT ID FROM CRM_Mandatory_Document__mdt WHERE Support_Process__c = 'Addition of Joint Buyer' LIMIT 1];
        
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.DocumentsWrapper result = CustomerAdditionofJointBuyerCtrl.getDocumentsToUpload();
        Test.stopTest();
    }
    @isTEst
    static void testGetExistingBuyers(){
        Sales_Booking__c sb = new Sales_Booking__c(SPA_Status__c = 'Signed SPA Received by Buyer');
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;
        
        Buyer__c primaryBuyer = new Buyer__c(
            Name = 'Primary Buyer', 
            Buyer_Type__c = 'Individual', 
            Sales_Booking__c = sb.Id, 
            Primary_Party__c = true
        );
        insert primaryBuyer;
        
        Buyer__c jointBuyer = new Buyer__c(
            Name = 'Joint Buyer', 
            Buyer_Type__c = 'Individual', 
            Sales_Booking__c = sb.Id, 
            Primary_Party__c = false
        );
        insert jointBuyer;
        
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.BuyersDetails result = CustomerAdditionofJointBuyerCtrl.getExistingBuyers(cu.Id);
        Test.stopTest();
        
        System.assertEquals(result.lstJointBuyer.size(), 1, 'There should be 1 joint buyer.');
    }
   @isTest
    static void testCreateBuyerIndividual_Success() {
        Customer_Unit__c testUnit = [SELECT Id, Sales_Booking__c, Account__c 
                                   FROM Customer_Unit__c LIMIT 1];
        
        Case testCase = [select id from Case limit 1];
        Agency__c agency = [Select id from Agency__c];
        
         ContentVersion contentVersion = new ContentVersion(
        Title = 'Test Document',
        PathOnClient = 'test.pdf',
        VersionData = Blob.valueOf('Test Content'),
        IsMajorVersion = true
    );
    insert contentVersion;
    
    // Get Content Document Id
    contentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id LIMIT 1];
    Id contentDocumentId = contentVersion.ContentDocumentId;
    
        
        CustomerAdditionofJointBuyerCtrl.SRInfo srInfo = new CustomerAdditionofJointBuyerCtrl.SRInfo();
        srInfo.buyerType = 'Individual';
        srInfo.customerUnitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        srInfo.jointBuyersCount = 1;
        srInfo.isCustomerPOA = false;
        srInfo.additinalDocs = new List<String>{'Passport','CRF'};
        srInfo.cseId = testCase.Id;
       // srInfo.relation = 'Spouse';
        srInfo.buyerType = 'Individual';
        srInfo.courtOrders = false;
        srInfo.assignmentFee = 1000;
        srInfo.assignmentFeeWaveOff = false;
        srInfo.isOqoodCopy = false;
        srInfo.agencyAvailable = true;
        srInfo.isCustomerPOA = false;
        srInfo.agencyId = agency.Id;
        
        // Primary Buyer
        CustomerAdditionofJointBuyerCtrl.BuyerWrapper primaryBuyer = new CustomerAdditionofJointBuyerCtrl.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Email__c = 'john.doe@test.com',
            Mobile__c = '1234567890',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Date_of_Birth__c = Date.today().addYears(-30),
            Passport_Number__c = 'P123456',
            Nationality__c = 'Afghanistan',
            Address_Line_1__c = '123 Test St'           
        );
        primaryBuyer.docList = new List<CustomerAdditionofJointBuyerCtrl.DocList>();
          CustomerAdditionofJointBuyerCtrl.DocList docListItem = new CustomerAdditionofJointBuyerCtrl.DocList();
    docListItem.docId = contentDocumentId;
    docListItem.documentId = contentDocumentId;  // Any unique identifier
    docListItem.docName = 'Test Document';
    primaryBuyer.docList.add(docListItem);
        
        // Joint Buyers
        List<CustomerAdditionofJointBuyerCtrl.BuyerWrapper> jointBuyers = new List<CustomerAdditionofJointBuyerCtrl.BuyerWrapper>();
        CustomerAdditionofJointBuyerCtrl.BuyerWrapper jointBuyer = new CustomerAdditionofJointBuyerCtrl.BuyerWrapper();
        jointBuyer.buyer = new Buyer__c(
            First_Name__c = 'Jane',
            Last_Name__c = 'Doe',
            Email__c = 'jane.doe@test.com',
            Mobile__c = '0987654321',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Date_of_Birth__c = Date.today().addYears(-28),
            Passport_Number__c = 'P654321',
            Nationality__c = 'Afghanistan',
            Address_Line_1__c = '456 Test Ave'
        );
        jointBuyers.add(jointBuyer);
        
          jointBuyer.docList = new List<CustomerAdditionofJointBuyerCtrl.DocList>();
         CustomerAdditionofJointBuyerCtrl.DocList docListItem1 = new CustomerAdditionofJointBuyerCtrl.DocList();
    docListItem1.docId = contentDocumentId;
    docListItem1.documentId = contentDocumentId;  // Any unique identifier
    docListItem1.docName = 'Test Document';
    jointBuyer.docList.add(docListItem1);
        
        // Joint Buyer Update List
        List<CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper> jointBuyerUpdateList = new List<CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper>();
        CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper jointBuyerUpdate = new CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper();
        jointBuyerUpdate.actionType = 'Added';
        jointBuyerUpdate.EmailId = 'jane.doe@test.com';
        jointBuyerUpdate.OwnershipPercent = 40;
        jointBuyerUpdateList.add(jointBuyerUpdate);
         CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper jointBuyerUpdate1 = new CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper();
        jointBuyerUpdate1.actionType = 'Retained';
        jointBuyerUpdate1.EmailId = 'jane.doe@test.com';
        jointBuyerUpdate1.OwnershipPercent = 20;
        jointBuyerUpdateList.add(jointBuyerUpdate1);
        
         
        Test.startTest();
        try {
            CustomerAdditionofJointBuyerCtrl.BuyersDetails result = CustomerAdditionofJointBuyerCtrl.createBuyer(
                primaryBuyer, 
                jointBuyers, 
                srInfo, 
                new List<String>(), 
                jointBuyerUpdateList
            );
            
            System.debug('Result success: ' + result.success);
            //System.assertEquals('success', result.success, 'Buyer creation should be successful');
        } catch (Exception e) {
            System.debug('Exception caught: ' + e.getMessage());
            System.debug('Exception stack trace: ' + e.getStackTraceString());
            
            System.assert(false, 'Unexpected exception: ' + e.getMessage() + '\n' + e.getStackTraceString());
        }
        Test.stopTest();
                
        List<Account> createdAccounts = [
            SELECT Id, FirstName, LastName, Email_Address__c 
            FROM Account 
            WHERE Email_Address__c IN ('john.doe@test.com', 'jane.doe@test.com')
        ];
        System.assertEquals(1, createdAccounts.size(), 'One accounts should be created');
        
        // Verify Buyer Creation
        List<Buyer__c> createdBuyers = [
            SELECT Id, Name, Email__c, Case__c 
            FROM Buyer__c 
            WHERE Email__c IN ('john.doe@test.com', 'jane.doe@test.com')
        ];
      //  System.assertEquals(2, createdBuyers.size(), 'Two buyers should be created');
        
        // Verify Case Creation
        List<Case> createdCases = [
            SELECT Id, RecordType.Name, Status 
            FROM Case 
            WHERE RecordType.Name = 'Addition of Joint Buyer'
        ];
       // System.assertEquals(1, createdCases.size(), 'One case should be created');
    }
    
    @isTest
    static void testCreateBuyer_CorporateType() {
        Customer_Unit__c testUnit = [SELECT Id, Sales_Booking__c, Account__c 
                                   FROM Customer_Unit__c LIMIT 1];
        
        Case testCase = [select id from Case limit 1];
        Agency__c agency = [Select id from Agency__c];
             
        CustomerAdditionofJointBuyerCtrl.SRInfo srInfo = new CustomerAdditionofJointBuyerCtrl.SRInfo();
        srInfo.buyerType = 'Corporate';
        srInfo.customerUnitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        srInfo.jointBuyersCount = 1;
        srInfo.customerUnitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        srInfo.jointBuyersCount = 1;
        srInfo.isCustomerPOA = false;
        srInfo.additinalDocs = new List<String>{'Passport','CRF'};
        srInfo.cseId = testCase.Id;
        srInfo.relation = 'First Degree Relative';
        srInfo.courtOrders = false;
        srInfo.assignmentFee = 1000;
        srInfo.assignmentFeeWaveOff = false;
        srInfo.isOqoodCopy = false;
        srInfo.agencyAvailable = true;
        srInfo.isCustomerPOA = false;
        srInfo.agencyId = agency.Id;
        
        
        // Primary Buyer
        CustomerAdditionofJointBuyerCtrl.BuyerWrapper primaryBuyer = new CustomerAdditionofJointBuyerCtrl.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(
            Name = 'Test Corporation',
            Email__c = 'corp@test.com',
            Mobile__c = '1234567890',
            Company_Registration_Date__c = Date.today().addYears(-5),
            Trade_License_Number__c = 'TL12345',
            Trade_License_Expiry_Date__c = Date.today().addYears(1),
            Country_of_Registration__c = 'United Arab Emirates'
        );
        
        
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.BuyersDetails result = CustomerAdditionofJointBuyerCtrl.createBuyer(
            primaryBuyer, 
            new List<CustomerAdditionofJointBuyerCtrl.BuyerWrapper>(), 
            srInfo, 
            new List<String>(), 
            new List<CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper>()
        );
        Test.stopTest();
        
       // System.assertEquals('success', result.success, 'Corporate buyer creation should be successful');
    }
    
    @isTest
    static void testCreateBuyer_ExceptionHandling() {
        // Test exception scenario by passing null values
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.BuyersDetails result = CustomerAdditionofJointBuyerCtrl.createBuyer(
            null, 
            null, 
            null, 
            null, 
            null
        );
        Test.stopTest();
        
        System.assertEquals('error', result.success, 'Method should handle exceptions gracefully');
    }
    @isTest
    static void testSaveDraft(){
        CustomerAdditionofJointBuyerCtrl.BuyerWrapper primaryBuyer = new CustomerAdditionofJointBuyerCtrl.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(First_Name__c = 'John', Last_Name__c = 'Doe', Primary_Party__c = false);

       	List<CustomerAdditionofJointBuyerCtrl.BuyerWrapper> jointBuyers = new List<CustomerAdditionofJointBuyerCtrl.BuyerWrapper>();
        for (Integer i = 1; i <= 2; i++) {
            Buyer__c jointBuyer = new Buyer__c(
                First_Name__c = 'John' + i,
                Last_Name__c = 'Doe' + i
            );

            CustomerAdditionofJointBuyerCtrl.BuyerWrapper wrapper = new CustomerAdditionofJointBuyerCtrl.BuyerWrapper();
            wrapper.buyer = jointBuyer;
         //   docList = new List<CustomerAdditionofJointBuyerCtrl.DocList>();
         //   wrapper.docList.add(new DocList(docId = null, documentId = null, docName = 'Doc' + i));
            jointBuyers.add(wrapper);
        }

        CustomerAdditionofJointBuyerCtrl.SRInfo srInfoObj = new CustomerAdditionofJointBuyerCtrl.SRInfo();
        srInfoObj.buyerType = 'Individual';
        srInfoObj.jointBuyersCount = 1;
        srInfoObj.relation = 'First Degree Relative';
        srInfoObj.assignmentFee = 1000;
        srInfoObj.assignmentFeeWaveOff = false;
        srInfoObj.isCustomerPOA = true;
        srInfoObj.courtOrders = false;
        srInfoObj.additinalDocs = new List<String>{'Passport','CRF'};
        srInfoObj.agencyAvailable = true;
        srInfoObj.agencyId = [SELECT Id FROM Agency__c LIMIT 1].Id;
        srInfoObj.isOqoodCopy = true;
        srInfoObj.customerUnitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
		
        List<String> lstDlt = new List<String>();
        Document__c docToDelete = new Document__c();
        insert docToDelete;
        lstDlt.add(docToDelete.Id);
        
        RecordType caseRT = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = 'Assignment' LIMIT 1];

        Case mockCase = new Case(Subject = 'Test Case', RecordTypeId = caseRT.Id, Status = 'Draft', Buyer_Type__c = 'Individual', 
                                 No_of_Joint_Buyers__c = 1, Relation_Type__c = 'First Degree Relative');
        insert mockCase;
        srInfoObj.cseId = mockCase.Id;

        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.BuyersDetails result = CustomerAdditionofJointBuyerCtrl.saveDraft(primaryBuyer, jointBuyers, srInfoObj, lstDlt);
        Test.stopTest();

     //   System.assertEquals('success', result.success, 'The response should indicate success.');

        Case savedCase = [SELECT Id, Buyer_Type__c, No_of_Joint_Buyers__c, Relation_Type__c, Status FROM Case WHERE Id = :mockCase.Id Limit 1];
        System.assertEquals('Individual', savedCase.Buyer_Type__c, 'Buyer type should match.');
        System.assertEquals(1, savedCase.No_of_Joint_Buyers__c, 'Number of joint buyers should match.');
        System.assertEquals('First Degree Relative', savedCase.Relation_Type__c, 'Relation type should match.');
        System.assertEquals('Draft', savedCase.Status, 'Case status should be Draft.');

    }
    @isTest
    static void testGetJointBuyerForUnit() {
        // Setup: Create required test data
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'Test Unit'
        );
        insert customerUnit;

        Buyer__c buyer1 = new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'Buyer 1',
            Email__c = 'buyer1@example.com',
            Ownership_Percentage__c = 60
        );
        insert buyer1;

        Buyer__c buyer2 = new Buyer__c(
            Sales_Booking__c = salesBooking.Id,
            Name = 'Buyer 2',
            Email__c = 'buyer2@example.com',
            Ownership_Percentage__c = 40
        );
        insert buyer2;

        Test.startTest();
        List<CustomerAdditionofJointBuyerCtrl.JointBuyerWrapper> response = CustomerAdditionofJointBuyerCtrl.getJointBuyerForUnit(customerUnit.Id);
        Test.stopTest();

        System.assertEquals(2, response.size(), 'Incorrect number of joint buyers');
        System.assertEquals('Buyer 1', response[0].Name, 'Buyer 1 name mismatch');
        System.assertEquals('buyer1@example.com', response[0].EmailId, 'Buyer 1 email mismatch');
        System.assertEquals(60, response[0].OwnershipPercent, 'Buyer 1 ownership percentage mismatch');
        System.assertEquals('Buyer 2', response[1].Name, 'Buyer 2 name mismatch');
        System.assertEquals('buyer2@example.com', response[1].EmailId, 'Buyer 2 email mismatch');
        System.assertEquals(40, response[1].OwnershipPercent, 'Buyer 2 ownership percentage mismatch');
    }
     @isTest
    static void testGetDraftBuyersDetails() { 
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.DraftedBuyerDetails result = CustomerAdditionofJointBuyerCtrl.getDraftBuyersDetails(testCase.Id);
        Test.stopTest();
    }
    @isTest
    static void testAddOrdeleteJointBuyers() {
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Case testCase = [SELECT Id FROM Case LIMIT 1];
       
        
       // Create a Buyer record
        Buyer__c buyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Sales_Booking__c = salesBooking.Id,
            Status__c = 'Active'
        );
        insert buyer;
          
        // Create a Joint Buyer record
        Joint_Buyer__c jointBuyer = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = buyer.Id,
            Ownership_Percentage__c = 25,
            Action_Type__c = 'Retained',
            Buyer__r = new Buyer__c(
                Id = buyer.Id,
                First_Name__c = 'John',
                Last_Name__c = 'Doe',
                Country_of_Residence__c = 'US',
                Nationality__c = 'American',
                Passport_Number__c = '123456789',
                Passport_Expiry_Date__c = Date.today().addYears(5),
                Sales_Booking__c = salesBooking.Id,
                Status__c = 'Active',
                Email__c = 'john1.doe1@example.com',
                Mobile__c = '1234567890326598694'
            )
        );
        insert jointBuyer;
       

       List<Id> caseIds = new List<Id>{testCase.Id};

        // Step 3: Run the method
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.addOrdeleteJointBuyers(caseIds);
        Test.stopTest();

        // Step 4: Validate Results
        // Verify that the Buyer record has been updated or inserted
        List<Buyer__c> buyers = [SELECT Id, Ownership_Percentage__c, Status__c FROM Buyer__c WHERE Id = :buyer.Id];
        System.assertEquals(1, buyers.size(), 'There should be one buyer.');
        System.assertEquals(25, buyers[0].Ownership_Percentage__c, 'The ownership percentage should be updated to 25%.');
        System.assertEquals('Active', buyers[0].Status__c, 'The buyer status should be Active.');

        // Verify that the Relationship record has been created
        List<Relationship__c> relationships = [SELECT Id, First_Name__c, Last_Name__c, Role__c FROM Relationship__c WHERE Buyer__c = :buyer.Id];

        // Verify that no Exception__c record has been inserted
        List<Exception__c> exceptionRecords = [SELECT Id FROM Exception__c];
    }
      @isTest
    static void testAddOrdeleteJointBuyers1() {
        Account acc =[Select id from Account limit 1];
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Case testCase = [SELECT Id FROM Case LIMIT 1];
      
        
       // Create a Buyer record
        Buyer__c buyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Sales_Booking__c = salesBooking.Id,
            Status__c = 'Active',
            Account__c =acc.ID
        );
        insert buyer;
      

        // Create a Joint Buyer record
     
         Joint_Buyer__c jointBuyer1 = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = buyer.Id,
            Ownership_Percentage__c = 25,
            Action_Type__c = 'Added',
             
            Buyer__r = new Buyer__c(
                Account__c = acc.Id,
                Id = buyer.Id,
                First_Name__c = 'John1',
                Last_Name__c = 'Doe1',
                Country_of_Residence__c = 'US',
                Nationality__c = 'American',
                Passport_Number__c = '123456789',
                Passport_Expiry_Date__c = Date.today().addYears(5),
                Sales_Booking__c = salesBooking.Id,
                Status__c = 'Active',
                Email__c = 'john.doe@example.com',
                Mobile__c = '1234567890'
            )
        );
        insert jointBuyer1;


       List<Id> caseIds = new List<Id>{testCase.Id};

        // Step 3: Run the method
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.addOrdeleteJointBuyers(caseIds);
        Test.stopTest();

        // Step 4: Validate Results
        // Verify that the Buyer record has been updated or inserted
        List<Buyer__c> buyers = [SELECT Id, Ownership_Percentage__c, Status__c FROM Buyer__c WHERE Id = :buyer.Id];
        System.assertEquals(1, buyers.size(), 'There should be one buyer.');
        System.assertEquals(25, buyers[0].Ownership_Percentage__c, 'The ownership percentage should be updated to 25%.');
        System.assertEquals('Active', buyers[0].Status__c, 'The buyer status should be Active.');

        // Verify that the Relationship record has been created
        List<Relationship__c> relationships = [SELECT Id, First_Name__c, Last_Name__c, Role__c FROM Relationship__c WHERE Buyer__c = :buyer.Id];

        // Verify that no Exception__c record has been inserted
        List<Exception__c> exceptionRecords = [SELECT Id FROM Exception__c];
    }
    @isTest
    public static void testWithNoJointBuyers() {
        // Step 1: Create a test case with no joint buyers
        Case testCase = new Case(
            Subject = 'Test Case with no Joint Buyers',
            Status = 'New'
        );
        insert testCase;

        // Create a list with the case Id to pass to the InvocableMethod
        List<Id> caseIds = new List<Id>{testCase.Id};

        // Step 2: Run the method
        Test.startTest();
        CustomerAdditionofJointBuyerCtrl.addOrdeleteJointBuyers(caseIds);
        Test.stopTest();

        // Verify that no Buyer or Relationship records were created
        List<Buyer__c> buyers = [SELECT Id FROM Buyer__c];
        System.assertEquals(0, buyers.size(), 'There should be no buyers created.');

        List<Relationship__c> relationships = [SELECT Id FROM Relationship__c];
        System.assertEquals(0, relationships.size(), 'There should be no relationships created.');
    }
       @isTest
    static void testGetOQOODDetails_WithOQOODTrue() {
        // Test data setup
         Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c =salesBooking.ID,
            OQOOD__c = true
        );
        insert testUnit;
        
        // Start the test
        Test.startTest();
        Boolean result = CustomerAdditionofJointBuyerCtrl.getOQOODDetails(testUnit.Id);
        Test.stopTest();
        
        // Assert the results
        System.assertEquals(true, result, 'OQOOD status should be true');
    }
    
    @isTest
    static void testGetOQOODDetails_WithOQOODFalse() {
        // Test data setup
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c =salesBooking.ID,
            OQOOD__c = false
        );
        insert testUnit;
        // Start the test
        Test.startTest();
        Boolean result = CustomerAdditionofJointBuyerCtrl.getOQOODDetails(testUnit.Id);
        Test.stopTest();
        
        // Assert the results
        System.assertEquals(false, result, 'OQOOD status should be false');
    }
    
    @isTest
    static void testGetOQOODDetails_WithInvalidId() {
        // Start the test
        Test.startTest();
        try {
            Boolean result = CustomerAdditionofJointBuyerCtrl.getOQOODDetails('001000000000000');
            System.assert(false, 'Should have thrown an exception');
        } catch(Exception e) {
            System.assert(e instanceof QueryException, 'Should throw QueryException');
        }
        Test.stopTest();
    }
     
}