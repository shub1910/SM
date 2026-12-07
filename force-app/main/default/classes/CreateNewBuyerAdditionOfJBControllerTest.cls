@isTest
public class CreateNewBuyerAdditionOfJBControllerTest {
   /*  public class pickListValueSet {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        
        public pickListValueSet(String label, String value) {
            this.label = label;
            this.value = value;
        }*/
   
    @TestSetup
    static void makeData(){
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@test.com',
            Mobile_Number__c = '1234567890'
        );
        insert testAccount;
        
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = testAccount.Id,
            SPA_Status__c = 'SPA Verified',
            SPA_Generated__c = false,
            OQOOD__c =false
        );
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = testAccount.Id,
            Status__c = 'Sold'
            
          
        );
        insert cu;
        
        // Create Primary Buyer
        Buyer__c primaryBuyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Name = 'Primary Buyer',
            Email__c = 'primary@test.com',
            Mobile__c = '9876543210',
            Primary_Party__c = true,
            Status__c = 'Active'
        );
        insert primaryBuyer;
        
        // Create custom metadata records for document types
      
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates'
        );
        insert testProject;
        
        // Create test Sales Booking
       /* Sales_Booking__c testSalesBooking = new Sales_Booking__c(
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Status__c = 'Closed'
        );
        insert testSalesBooking;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = testSalesBooking.Id,
            Project__c = testProject.Id,
            Status__c = 'Terminated'
        );
        insert testUnit;
        
        // Create test Buyers
        Buyer__c primaryBuyer1 = new Buyer__c(
            Sales_Booking__c = sb.Id,
            First_Name__c = 'John1',
            Last_Name__c = 'Doe1',
            Email__c = 'john1@test1.com',
            Status__c = 'Active',
            Ownership_Percentage__c = 60
        );
        insert primaryBuyer1;*/
        
        Buyer__c jointBuyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            First_Name__c = 'Jane',
            Last_Name__c = 'Doe',
            Email__c = 'jane@test.com',
            Status__c = 'Active',
            Ownership_Percentage__c = 40
        );
        insert jointBuyer;
        
        // Create test Case
        Case testCase = new Case(
            Subject = 'Test Case',
            Sales_Booking__c = sb.Id
        );
        insert testCase;
        
        // Create test Joint Buyer records
        Joint_Buyer__c retainedJointBuyer = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = jointBuyer.Id,
            Action_Type__c = 'Retained',
            Ownership_Percentage__c = 40
        );
        insert retainedJointBuyer;
          Joint_Buyer__c retainedJointBuyer1 = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = primaryBuyer.Id,
            Action_Type__c = 'Added',
            Ownership_Percentage__c = 40
        );
        insert retainedJointBuyer1;
    }
    
    @isTest
    static void testIsSalesAdmin() {
        Test.startTest();
        Boolean isAdmin = CreateNewBuyerAdditionOfJBController.isSalesAdmin();
        Test.stopTest();
        
        // Since we're running as system admin in tests
        System.assertEquals(true, isAdmin, 'Should return true for system admin');
    }
    
    @isTest
    static void testGetSalesBookingSPAStatus() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Customer_Unit__c result = CreateNewBuyerAdditionOfJBController.getSalesBookingSPAStatus(sb.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return a Customer Unit record');
        System.assertEquals(cu.Id, result.Id, 'Should return the correct Customer Unit');
    }
    
    @isTest
    static void testGetAccountRecordType() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        String recordType = CreateNewBuyerAdditionOfJBController.getAccountRecordType(sb.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, recordType, 'Should return a record type name');
    }
    
    @isTest
    static void testGetAccountIdAndUnitId() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Customer_Unit__c result = CreateNewBuyerAdditionOfJBController.getAccountIdAndUnitId(sb.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return a Customer Unit record');
    }
    
    @isTest
    static void testGetPicklistValueSet() {
        Test.startTest();
        List<CreateNewBuyerAdditionOfJBController.PicklistFieldDetails> result = 
            CreateNewBuyerAdditionOfJBController.getPicklistValueSet();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return picklist values');
        System.assert(!result.isEmpty(), 'Should return non-empty list');
    }
    
    @isTest
    static void testGetDependantValuesOfChannel() {
        Test.startTest();
        List<String> result = CreateNewBuyerAdditionOfJBController.getDependantValuesOfChannel('Agents');
        Test.stopTest();
        
        // Note: Actual values will depend on your org's picklist configuration
        System.assertNotEquals(null, result, 'Should return dependent values');
    }
    
    @isTest
    static void testGetDependantValuesOfPlatformSource() {
        Test.startTest();
        List<String> result = CreateNewBuyerAdditionOfJBController.getDependantValuesOfPlatformSource('Agents');
        Test.stopTest();
        
        // Note: Actual values will depend on your org's picklist configuration
        System.assertNotEquals(null, result, 'Should return dependent values');
    }
    
    @isTest
    static void testGetDocumentsToUpload() {
        Test.startTest();
        CreateNewBuyerAdditionOfJBController.DocumentsWrapper result = 
            CreateNewBuyerAdditionOfJBController.getDocumentsToUpload();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return documents wrapper');
    }
    
    @isTest
    static void testGetExistingBuyers() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CreateNewBuyerAdditionOfJBController.BuyersDetails result = 
            CreateNewBuyerAdditionOfJBController.getExistingBuyers(cu.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return buyers details');
        System.assertNotEquals(null, result.primaryBuyer, 'Should return primary buyer');
    }
    
    @isTest
    static void testCreateBuyer() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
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
        
        // Create test wrapper objects
        CreateNewBuyerAdditionOfJBController.BuyerWrapper primaryBuyer = new CreateNewBuyerAdditionOfJBController.BuyerWrapper();
        primaryBuyer.buyer = new Buyer__c(
            Name = 'New Joint Buyer',
            Email__c = 'joint@test.com',
            Mobile__c = '5555555555',
            First_Name__c = 'Joint',
            Last_Name__c = 'Buyer',
            Primary_Party__c = false,
             Ownership_Percentage__c = 50
            
        );
         primaryBuyer.docList = new List<CreateNewBuyerAdditionOfJBController.DocList>();
    CreateNewBuyerAdditionOfJBController.DocList docListItem = new CreateNewBuyerAdditionOfJBController.DocList();
    docListItem.docId = contentDocumentId;
    docListItem.documentId = contentDocumentId;  // Any unique identifier
    docListItem.docName = 'Test Document';
    primaryBuyer.docList.add(docListItem);
        List<CreateNewBuyerAdditionOfJBController.BuyerWrapper> lstJointBuyers = new List<CreateNewBuyerAdditionOfJBController.BuyerWrapper>();
      CreateNewBuyerAdditionOfJBController.BuyerWrapper jointBuyerWrapper = new CreateNewBuyerAdditionOfJBController.BuyerWrapper();
    jointBuyerWrapper.buyer = new Buyer__c(
        Name = 'Second Joint Buyer',
        Email__c = 'joint2@test.com',
        Mobile__c = '6666666666',
        First_Name__c = 'Second',
        Last_Name__c = 'Buyer',
        Primary_Party__c = false,
         Ownership_Percentage__c = 50
    );
    jointBuyerWrapper.docList = new List<CreateNewBuyerAdditionOfJBController.DocList>();
        
    CreateNewBuyerAdditionOfJBController.DocList docListItem1 = new CreateNewBuyerAdditionOfJBController.DocList();
    docListItem1.docId = contentDocumentId;
    docListItem1.documentId = contentDocumentId;  // Any unique identifier
    docListItem1.docName = 'Test Document';
    jointBuyerWrapper.docList.add(docListItem1);
    lstJointBuyers.add(jointBuyerWrapper);
    
        CreateNewBuyerAdditionOfJBController.SRInfo srInfo = new CreateNewBuyerAdditionOfJBController.SRInfo();
        srInfo.customerUnitId = cu.Id;
        srInfo.buyerType = 'Individual';
        srInfo.additinalDocs = new List<String>();
        
        List<String> deletedDocs = new List<String>();
        
        List<CreateNewBuyerAdditionOfJBController.JointBuyerWrapper> joinBuyerUpdateList = 
            new List<CreateNewBuyerAdditionOfJBController.JointBuyerWrapper>();
        CreateNewBuyerAdditionOfJBController.JointBuyerWrapper jbw = 
            new CreateNewBuyerAdditionOfJBController.JointBuyerWrapper();
        jbw.actionType = 'Added';
        jbw.EmailId = 'joint2@test.com';
        jbw.OwnershipPercent = 60;
        joinBuyerUpdateList.add(jbw);
        
        Test.startTest();
        CreateNewBuyerAdditionOfJBController.BuyersDetails result = 
            CreateNewBuyerAdditionOfJBController.createBuyer(
                primaryBuyer, 
                lstJointBuyers, 
                srInfo, 
                deletedDocs, 
                joinBuyerUpdateList
            );
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return buyers details');
        System.assertEquals('success', result.success, 'Should return success status');
    }
    
    // Helper inner classes to match the controller's inner classes
   /* public class PicklistFieldDetails {
        @AuraEnabled public String name;
        @AuraEnabled public List<pickListValueSet> picklistValueSet;
        
        public PicklistFieldDetails(String name) {
            this.name = name;
            this.picklistValueSet = new List<pickListValueSet>();
        }
    } */
    
  
   
        @isTest
    static void testGetCustomerUnit() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Customer_Unit__c result = CreateNewBuyerAdditionOfJBController.getCustomerUnit(testUnit.Id);
        Test.stopTest();
        
        Assert.isNotNull(result, 'Customer Unit should be returned');
        Assert.areEqual(testUnit.Id, result.Id, 'Correct Customer Unit should be returned');
    }
    
    @isTest
    static void testGetSalesBooking() {
        Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Sales_Booking__c result = CreateNewBuyerAdditionOfJBController.getSalesBooking(testBooking.Id);
        Test.stopTest();
        
        Assert.isNotNull(result, 'Sales Booking should be returned');
        Assert.areEqual(testBooking.Id, result.Id, 'Correct Sales Booking should be returned');
    }
    
    @isTest
    static void testGetJointBuyerForUnit() {
        Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        List<CreateNewBuyerAdditionOfJBController.JointBuyerWrapper> result = 
            CreateNewBuyerAdditionOfJBController.getJointBuyerForUnit(testBooking.Id);
        Test.stopTest();
        
        Assert.isNotNull(result, 'Joint Buyer list should be returned');
        Assert.isTrue(result.size() > 0, 'At least one Joint Buyer should be returned');
        Assert.areEqual('Retained', result[0].actionType, 'Action type should be Retained');
    }
    
    @isTest
    static void testAddOrDeleteJointBuyers() {
        Case testCase = [SELECT Id,Sales_Booking__c FROM Case LIMIT 1];
        List<Id> caseIds = new List<Id>{testCase.Id};
        
        Test.startTest();
        CreateNewBuyerAdditionOfJBController.addOrdeleteJointBuyers(caseIds);
        Test.stopTest();
        
        List<Buyer__c> updatedBuyers = [SELECT Id, Ownership_Percentage__c 
                                       FROM Buyer__c 
                                       WHERE Sales_Booking__c = :testCase.Sales_Booking__c];
        Assert.isTrue(updatedBuyers.size() > 0, 'Buyers should be updated');
    }
    
    @isTest
    static void testGetOQOODDetails() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        testUnit.OQOOD__c = true;
        update testUnit;
        
        Test.startTest();
        Boolean result = CreateNewBuyerAdditionOfJBController.getOQOODDetails(testUnit.Id);
        Test.stopTest();
        
        Assert.isTrue(result, 'OQOOD details should be returned as true');
    }
    
  /*  @isTest
    static void testNegativeScenarios() {
        // Test with invalid IDs
        Id invalidId = '001dx00000CTMhNAAX';
        
        Test.startTest();
        try {
            Customer_Unit__c result = CreateNewBuyerAdditionOfJBController.getCustomerUnit(null);
            Assert.fail('Should throw an exception for invalid Customer Unit Id');
        } catch (Exception e) {
            Assert.isTrue(e.getMessage().contains('INVALID_ID_FIELD'), 
                         'Should throw invalid ID exception');
        }
        
        try {
            Sales_Booking__c result = CreateNewBuyerAdditionOfJBController.getSalesBooking(null);
            Assert.fail('Should throw an exception for invalid Sales Booking Id');
        } catch (Exception e) {
            Assert.isTrue(e.getMessage().contains('INVALID_ID_FIELD'), 
                         'Should throw invalid ID exception');
        }
        
        try {
            List<CreateNewBuyerAdditionOfJBController.JointBuyerWrapper> result = 
                CreateNewBuyerAdditionOfJBController.getJointBuyerForUnit(null);
            Assert.isTrue(result.isEmpty(), 'Should return empty list for invalid Sales Booking Id');
        } catch (Exception e) {
            // Exception handling is already implemented in the method
        }
        Test.stopTest();
    }*/
    }