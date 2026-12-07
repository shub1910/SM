@isTest 
public class CaseTriggerHelperToUpdateSPATest {
	@testSetup
    static void setupTestData() {
        // Create test RecordTypes
        RecordType additionOfJointBuyer = [SELECT Id, DeveloperName, Name FROM RecordType WHERE DeveloperName = 'Addition_of_Joint_Buyer' LIMIT 1];
        
        RecordType deletionOfJointBuyer = [SELECT Id, DeveloperName, Name FROM RecordType WHERE DeveloperName = 'Deletion_of_Joint_Buyer' LIMIT 1];
      
		Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        // Create a test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(Name = 'Test Unit', Sales_Booking__c = sb.id);
        insert testUnit;

        // Create test Cases
        List<Case> cases = new List<Case>{
            new Case(
                RecordTypeId = additionOfJointBuyer.Id,
                Is_SPA_Generated__c = true,
                Existing_Customer_Unit__c = testUnit.Id
            ),
            new Case(
                RecordTypeId = deletionOfJointBuyer.Id,
                Is_SPA_Generated__c = false, 
                Existing_Customer_Unit__c = testUnit.Id
            )
        };
        insert cases;

        // Create a test ContentVersion (this auto-creates ContentDocument)
        ContentVersion testVersion = new ContentVersion(
            Title = 'SPA Document',
            PathOnClient = 'SPA.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true
        );
        insert testVersion;

        // Retrieve the ContentDocument ID
        Id contentDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :testVersion.Id].ContentDocumentId;

        // Create test ContentDocumentLink
        List<ContentDocumentLink> docLinks = new List<ContentDocumentLink>();
        for (Case cs : cases) {
            docLinks.add(new ContentDocumentLink(
                ContentDocumentId = contentDocId,
                LinkedEntityId = cs.Id,
                ShareType = 'V',
                Visibility = 'AllUsers'
            ));
        }
        insert docLinks;
    }

    @isTest
    static void testUpdateSPASignedOnCase() {
        // Fetch test data
        List<Case> caseList = [SELECT Id, RecordTypeId, Is_SPA_Generated__c, Existing_Customer_Unit__c FROM Case];
        Map<Id, Case> oldMap = new Map<Id, Case>();
        for (Case cs : caseList) {
            // Simulate old values before update
            oldMap.put(cs.Id, new Case(Id = cs.Id, Is_SPA_Generated__c = false));
        }

        // Call method
        Test.startTest();
        CaseTriggerHelperToUpdateSPA.updateSPASignedOnCase(caseList, oldMap);
        Test.stopTest();

        // Verify that ContentDocumentLink has been created for Customer_Unit__c
        List<ContentDocumentLink> newLinks = [SELECT Id, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN (SELECT Id FROM Customer_Unit__c)];
        System.assert(newLinks.size() > 0, 'ContentDocumentLink should be created for Customer_Unit__c');
    }
}