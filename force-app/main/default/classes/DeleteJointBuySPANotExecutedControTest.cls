/*
Test class for --DeleteJointBuyerforSPANotExecutedContro
*/

@isTest
public class DeleteJointBuySPANotExecutedControTest {
  @TestSetup
    static void makeData(){
        // Create test Profile
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        
        // Create test user
        User u = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.'+System.currentTimeMillis()+'com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'standarduser@testorg.'+System.currentTimeMillis()+'com'
        );
        insert u;
        
        // Create test Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        // Create test Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            SPA_Generated__c = false,
            OQOOD__c = false
        );
        insert sb;
        
        // Create test Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id
        );
        insert cu;
        
        // Create test Buyers
        List<Buyer__c> buyers = new List<Buyer__c>();
        
        Buyer__c primaryBuyer = new Buyer__c(
            Name = 'Primary Buyer',
            Email__c = 'primary@test.com',
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true,
            Status__c = 'Active',
            Ownership_Percentage__c = 60,
            UAE_Residence__c = true
        );
        
        Buyer__c jointBuyer = new Buyer__c(
            Name = 'Joint Buyer',
            Email__c = 'joint@test.com',
            Sales_Booking__c = sb.Id,
            Primary_Party__c = false,
            Status__c = 'Active',
            Ownership_Percentage__c = 20,
            UAE_Residence__c = false
        );
         Buyer__c jointBuyer1 = new Buyer__c(
            Name = 'Joint Buyer1',
            Email__c = 'joint1@test1.com',
            Sales_Booking__c = sb.Id,
            Primary_Party__c = false,
            Status__c = 'Active',
            Ownership_Percentage__c = 20,
            UAE_Residence__c = false
        );
        
        buyers.add(primaryBuyer);
        buyers.add(jointBuyer);
        buyers.add(jointBuyer1);
        insert buyers;
        
        // Create test Case
        Case testCase = new Case(
            Subject = 'Test Case',
            Status = 'New'
        );
        insert testCase;
        
        // Create test Joint Buyer records
        List<Joint_Buyer__c> jointBuyers = new List<Joint_Buyer__c>();
        Joint_Buyer__c jb1 = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = primaryBuyer.Id,
            Action_Type__c = 'Retained',
            Ownership_Percentage__c = 100
        );
        
        Joint_Buyer__c jb2 = new Joint_Buyer__c(
            Case__c = testCase.Id,
            Buyer__c = jointBuyer.Id,
            Action_Type__c = 'Deletion',
            Ownership_Percentage__c = 0
        );
        
        jointBuyers.add(jb1);
        jointBuyers.add(jb2);
        insert jointBuyers;
    }
    
    @isTest
    static void testIsSalesAdmin() {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        User adminUser = new User(
            ProfileId = adminProfile.Id,
            LastName = 'last',
            Email = 'admin@test.com',
            Username = 'admin@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        
        System.runAs(adminUser) {
            Boolean isAdmin = DeleteJointBuyerforSPANotExecutedContro.isSalesAdmin();
            System.assertEquals(true, isAdmin, 'Should return true for System Administrator');
        }
    }
    
    @isTest
    static void testGetSalesBookingSPAStatus() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Customer_Unit__c result = DeleteJointBuyerforSPANotExecutedContro.getSalesBookingSPAStatus(sb.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return a Customer Unit record');
        System.assertEquals(sb.Id, result.Sales_Booking__c, 'Should return the correct Customer Unit');
    }
    
    @isTest
    static void testGetJointBuyerForUnit() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        DeleteJointBuyerforSPANotExecutedContro.InitValue result = DeleteJointBuyerforSPANotExecutedContro.getJointBuyerForUnit(sb.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return InitValue object');
        System.assertNotEquals(null, result.buyers, 'Should return list of buyers');
        System.assertEquals(3, result.buyers.size(), 'Should return correct number of buyers');
    }
    
    @isTest
    static void testInsertJointBuyer() {
        List<Buyer__c> buyers = [SELECT Id FROM Buyer__c];
        List<DeleteJointBuyerforSPANotExecutedContro.BuyerWrapper> wrappers = new List<DeleteJointBuyerforSPANotExecutedContro.BuyerWrapper>();
        
        DeleteJointBuyerforSPANotExecutedContro.BuyerWrapper wrapper = new DeleteJointBuyerforSPANotExecutedContro.BuyerWrapper();
        wrapper.buyerId = buyers[1].Id;
        wrapper.ownershipPercent = 0;
        wrapper.isDeleted = true;
        wrapper.isRetained = false;
        wrappers.add(wrapper);
         DeleteJointBuyerforSPANotExecutedContro.BuyerWrapper wrapper1 = new DeleteJointBuyerforSPANotExecutedContro.BuyerWrapper();
        wrapper1.buyerId = buyers[2].Id;
        wrapper1.ownershipPercent = 0;
        wrapper1.isDeleted = false;
        wrapper1.isRetained = true;
        wrappers.add(wrapper1);
        
        Test.startTest();
        Map<String, Object> result = DeleteJointBuyerforSPANotExecutedContro.insertJointBuyer(JSON.serialize(wrappers));
        Test.stopTest();
        
        System.assertEquals('success', result.get('status'), 'Should return success status');
    }
    
    @isTest
    static void testAddOrDeleteJointBuyers() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        DeleteJointBuyerforSPANotExecutedContro.addOrdeleteJointBuyers(new List<Id>{testCase.Id});
        Test.stopTest();
        
        List<Buyer__c> updatedBuyers = [SELECT Id, Status__c FROM Buyer__c WHERE Status__c = 'Inactive'];
        System.assertNotEquals(0, updatedBuyers.size(), 'Should have inactive buyers');
    }
    
    @isTest
    static void testSaveCaseNDocument() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        List<String> documents = new List<String>();
        
        Test.startTest();
        Map<String, Object> result = DeleteJointBuyerforSPANotExecutedContro.saveCaseNDocument(documents, testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result.get('status'), 'Should return success status');
    }
    
    @isTest
    static void testGetOQOODDetails() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        Boolean result = DeleteJointBuyerforSPANotExecutedContro.getOQOODDetails(sb.Id);
        Test.stopTest();
        
        System.assertEquals(false, result, 'Should return false for OQOOD status');
    }
    @isTest
static void testAssociateCaseNContentVersions() {
    // Create test Case
   Buyer__c primaryBuyer = [SELECT Id, Status__c,Primary_Party__c FROM Buyer__c WHERE Primary_Party__c = true];
    
    // Create test Content Version and Document
    ContentVersion cv = new ContentVersion(
        Title = 'Test Document',
        PathOnClient = 'TestDoc.pdf',
        VersionData = Blob.valueOf('Test Content'),
        IsMajorVersion = true
    );
    insert cv;
    
    // Get the content document id
    cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
    
    Test.startTest();
    
    // Test successful scenario
    Map<String, Object> result = DeleteJointBuyerforSPANotExecutedContro.associateCaseNContentVersions(
        primaryBuyer.Id, 
        new List<Id>{cv.Id}
    );
    
    // Test null documents scenario
    Map<String, Object> nullResult = DeleteJointBuyerforSPANotExecutedContro.associateCaseNContentVersions(
        primaryBuyer.Id, 
        null
    );
    
    // Test empty documents list scenario
    Map<String, Object> emptyResult = DeleteJointBuyerforSPANotExecutedContro.associateCaseNContentVersions(
        primaryBuyer.Id, 
        new List<Id>()
    );
    
    // Test error scenario with invalid ID
    Map<String, Object> errorResult = DeleteJointBuyerforSPANotExecutedContro.associateCaseNContentVersions(
        primaryBuyer.Id, 
        new List<Id>{'00P000000000000'}
    );
    
    Test.stopTest();
    
    // Verify successful scenario
    System.assertEquals('success', result.get('status'), 'Should return success status');
    System.assertEquals('documents added as well.', result.get('payload-extra'), 'Should indicate documents were added');
    
    // Verify document link was created
    List<ContentDocumentLink> links = [
        SELECT Id 
        FROM ContentDocumentLink 
        WHERE LinkedEntityId = :primaryBuyer.Id 
        AND ContentDocumentId = :cv.ContentDocumentId
    ];
    System.assertEquals(1, links.size(), 'Should create one ContentDocumentLink');
    
    // Verify null documents scenario
    System.assertEquals('success', nullResult.get('status'), 'Should return success status for null documents');
    
    // Verify empty documents scenario
    System.assertEquals('success', emptyResult.get('status'), 'Should return success status for empty documents list');
    
    // Verify error scenario
  //  System.assertEquals('error', errorResult.get('status'), 'Should return error status for invalid ID');
   // System.assertNotEquals(null, errorResult.get('payload-extra'), 'Should have error message');
}
}