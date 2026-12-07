@isTest
public class ContentDocumentTriggerHandlerTest {

    // Utility method to create a ContentDocument
    private static ContentDocument createContentDocument() {
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'test.txt',
            VersionData = Blob.valueOf('Test content')
        );
        insert cv;
        ContentVersion insertedCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        // Get ContentDocument Id
       ContentDocument doc = 
            [SELECT Id
            FROM ContentDocument
            WHERE Id = :insertedCV.ContentDocumentId
            LIMIT 1];
        return doc;
    }

    @isTest
    static void testDeleteByNonAdmin() {
        // Run as a normal user (not System Administrator)
               Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User u = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'standarduser@'+System.currentTimeMillis()+'testorg.com'
        );
        insert u;

        // Run test as normal user
        System.runAs(u) {
             ContentDocument doc = createContentDocument();

            // Delete should throw an exception because user is not admin
            try {
                delete doc;
                System.assert(false, 'Expected exception for non-admin user');
            } catch (DmlException e) {
                System.assert(e.getMessage().contains('not allowed to delete'), 'Expected error message');
            }
        }
    }

    @isTest
    static void testDeleteByAdmin() {
        // Get System Admin profile
           Profile p = [SELECT Id FROM Profile WHERE Name='System Administrator'];
        User admin = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'standarduser@'+System.currentTimeMillis()+'testorg.com'
        );
        insert admin;
        // Run as admin
        System.runAs(admin) {
            ContentDocument doc = createContentDocument();
            Test.startTest();
            delete doc;  // Should NOT throw error
            Test.stopTest();
        }
    }
}