@isTest
public class LWCUtilControllerTest {
	 private static void createTestData() {
        Case caseRecord = new Case(Subject = 'Test Case', Status = 'New');
        insert caseRecord;

        Document__c doc1 = new Document__c();
        Document__c doc2 = new Document__c();
        insert new List<Document__c>{doc1, doc2};

        ContentVersion cv1 = new ContentVersion(
            Title = 'Test Document 1', 
            PathOnClient = 'test1.pdf', 
            VersionData = Blob.valueOf('test data')
        );
        insert cv1;

        ContentVersion cv2 = new ContentVersion(
            Title = 'Test Document 2', 
            PathOnClient = 'test2.pdf', 
            VersionData = Blob.valueOf('test data')
        );
        insert cv2;
    }
    @isTest
    static void testAssociateCaseNContentVersions() {
        createTestData();
        
        Case caseRecord = [SELECT Id FROM Case LIMIT 1];
        ContentVersion cv = [SELECT Id, ContentDocumentId FROM ContentVersion LIMIT 1];

        Test.startTest();
        Map<String, Object> result = LWCUtilController.associateCaseNContentVersions(caseRecord.Id, new List<Id>{cv.Id});
        Test.stopTest();

        System.assertEquals('success', result.get('status'), 'Status should be success');
        System.assertNotEquals(null, result.get('payload-extra'), 'Payload should not be empty');
        
        List<ContentDocumentLink> links = [SELECT Id, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId = :caseRecord.Id];
        System.assertEquals(1, links.size(), 'One ContentDocumentLink should be created');
    }
    @isTest
    static void testSaveCaseNDocument() {
        createTestData();
        
        Case caseRecord = [SELECT Id FROM Case LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];

        Test.startTest();
        Map<String, Object> result = LWCUtilController.saveCaseNDocument(new List<String>{doc.Id}, caseRecord.Id);
        Test.stopTest();

        System.assertEquals('success', result.get('status'), 'Status should be success');
        System.assertNotEquals(null, result.get('payload-extra'), 'Payload should not be empty');
        
        Document__c updatedDoc = [SELECT Case__c FROM Document__c WHERE Id = :doc.Id LIMIT 1];
        System.assertEquals(caseRecord.Id, updatedDoc.Case__c, 'The Case__c field should be updated');
    }
    @isTest
    static void testGetInitialValues() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Name = 'Test Unit', Account__c = acc.Id, Sales_Booking__c = sb.Id);
        insert unit;

        Test.startTest();
        Map<String, Object> result = LWCUtilController.getInitialValues(acc.Id);
        Test.stopTest();

        List<Customer_Unit__c> customerUnits = (List<Customer_Unit__c>) result.get('units');
        System.assertEquals(1, customerUnits.size(), 'There should be one Customer_Unit__c record');
        System.assertEquals('Test Unit', customerUnits[0].Name, 'The unit name should be "Test Unit"');
    }
    @isTest
    static void testGetCustomerUnitInfo() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c unit = new Customer_Unit__c(Name = 'Test Unit', Account__c = acc.Id, Sales_Booking__c = sb.Id);
        insert unit;

        Test.startTest();
        Customer_Unit__c result = LWCUtilController.getCustomerUnitInfo(unit.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Customer unit should not be null');
    }
}