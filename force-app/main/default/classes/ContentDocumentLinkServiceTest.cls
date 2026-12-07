@isTest
public class ContentDocumentLinkServiceTest {
	@isTest
    static void testCloneDocumentLinks() {
        // Create a mock Agency Onboarding record
        Account agencyOnboarding = new Account(Name = 'Test Agency Onboarding');
        insert agencyOnboarding;

        // Create a mock Agency record
        Account agency = new Account(Name = 'Test Agency');
        insert agency;

        // Create a mock Agency Employee (e.g., Contact) record
        Contact agencyEmployee = new Contact(FirstName = 'Test', LastName = 'Employee', AccountId = agency.Id);
        insert agencyEmployee;
		
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Doc',
            PathOnClient = 'testdoc.pdf',
            VersionData = Blob.valueOf('Test data'),
            IsMajorVersion = true
        );
        insert contentVersion;
        
        ContentDocument contentDoc = [
            SELECT Id
            FROM ContentDocument
            WHERE Id IN (
                SELECT ContentDocumentId
                FROM ContentVersion
                WHERE Id = :contentVersion.Id
            )
            LIMIT 1
        ];

        // Create a mock ContentDocumentLink for the Agency Onboarding
        ContentDocumentLink contentDocLink = new ContentDocumentLink(
            ContentDocumentId = contentDoc.Id,
            LinkedEntityId = agencyOnboarding.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocLink;

        // Prepare the request for cloning the document links
        ContentDocumentLinkService.CloneContentDocumentLinkRequest request = 
            new ContentDocumentLinkService.CloneContentDocumentLinkRequest();
        request.agencyOnboardingId = agencyOnboarding.Id;
        request.agencyId = agency.Id;
        request.agencyEmployeeId = agencyEmployee.Id;

        // Add the request to a list as the method expects a list
        List<ContentDocumentLinkService.CloneContentDocumentLinkRequest> requests = new List<ContentDocumentLinkService.CloneContentDocumentLinkRequest>{ request };

        // Execute the method
        Test.startTest();
        ContentDocumentLinkService.cloneDocumentLinks(requests);
        Test.stopTest();
		
        List<Id> entityIds = new List<Id>{ agency.Id, agencyEmployee.Id };
        // Verify that new ContentDocumentLinks were created
         List<ContentDocumentLink> clonedLinks = [
            SELECT ContentDocumentId, LinkedEntityId, ShareType, Visibility
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :entityIds
        ];

        // Assert that two new links were created
        System.assertEquals(2, clonedLinks.size(), 'Two ContentDocumentLinks should be created.');

        // Assert properties of cloned links
        for (ContentDocumentLink link : clonedLinks) {
            System.assertEquals(contentDoc.Id, link.ContentDocumentId, 'ContentDocumentId should match the original document.');
            System.assertEquals('V', link.ShareType, 'ShareType should be "V".');
            System.assertEquals('AllUsers', link.Visibility, 'Visibility should be "AllUsers".');
        }
    }
}