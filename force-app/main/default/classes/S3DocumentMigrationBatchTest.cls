@isTest
public class S3DocumentMigrationBatchTest {

    @isTest
    static void testBatchExecution() {

        // Create parent record
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Create file (ContentVersion)
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.txt',
            VersionData = Blob.valueOf('Test Data'),
            IsMajorVersion = true
        );
        insert cv;

        // Get ContentDocumentId
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        // Link file to parent
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cv.ContentDocumentId,
            LinkedEntityId = acc.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert cdl;

        Test.startTest();

        // Execute batch
        String query = 'SELECT Id FROM Account WHERE Id = \'' + acc.Id + '\'';
        Database.executeBatch(new S3DocumentMigrationBatch(query, new Set<String>{'TEST'}), 1);

        Test.stopTest();
    }
}