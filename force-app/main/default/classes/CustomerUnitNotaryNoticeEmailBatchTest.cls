@isTest
public class CustomerUnitNotaryNoticeEmailBatchTest {

    
    @TestSetup
    static void setupTestData() {
        Account acc = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert acc;

        Project__c project = new Project__c(
            Name = 'Test Project',
            Completion__c = 50
        );
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Submission_Date__c = Date.today().addDays(-10)
        );
        insert booking;

        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'Unit-A',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = booking.Id,
            Sent__c = false, 
            Remedy_Notice_Sent_Date__c = System.today() - 30
        );
        insert unit;

       // Insert Buyer (so email logic is triggered)
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = booking.Id,
            Email__c = 'buyer@example.com',
            Status__c = 'Active',
            Account__c = acc.Id
        );
        insert buyer;

        // Insert content version with required Document_Type__c
        ContentVersion cv = new ContentVersion(
            Title = 'Notary Notice',
            PathOnClient = 'Notary Notice.pdf',
            VersionData = Blob.valueOf('Test File'),
            IsMajorVersion = true,
            Document_Type__c = 'Notary Termination Notice'
        );
        insert cv;

        Id contentDocId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :cv.Id
        ].ContentDocumentId;

        insert new ContentDocumentLink(
            ContentDocumentId = contentDocId,
            LinkedEntityId = unit.Id,
            ShareType = 'V'
        );
    }
    
    @isTest
    static void testDefaultConstructorBatch() {
        Test.startTest();
        Database.executeBatch(new CustomerUnitNotaryNoticeEmailBatch(), 1);
        Test.stopTest();
    }

    @isTest
    static void testQueryConstructorBatch() {
        String q = 'SELECT Id FROM Customer_Unit__c WHERE Notary_Notice_Sent__c = false';
        Test.startTest();
        Database.executeBatch(new CustomerUnitNotaryNoticeEmailBatch(q), 1);
        Test.stopTest();
    }

    @isTest
    static void testPreDefinedIdsConstructorBatch() {
        Set<Id> ids = new Set<Id>();
        ids.add([SELECT Id FROM Customer_Unit__c LIMIT 1].Id);
        Test.startTest();
        Database.executeBatch(new CustomerUnitNotaryNoticeEmailBatch(ids), 1);
        Test.stopTest();
    }

    @isTest
    static void testBatchWithNoEmailOnAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        acc.Email_Address__c = null;
        update acc;

        Test.startTest();
        Database.executeBatch(new CustomerUnitNotaryNoticeEmailBatch(), 1);
        Test.stopTest();
    }

    @isTest
    static void testBatchWithNoAttachments() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        List<ContentDocumentLink> links = [
            SELECT Id 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :unit.Id
        ];
        if (!links.isEmpty()) {
            delete links;
        }

        Test.startTest();
        Database.executeBatch(new CustomerUnitNotaryNoticeEmailBatch(), 1);
        Test.stopTest();
    }

    @isTest
    static void testFinishMethodCoverage() {
        CustomerUnitNotaryNoticeEmailBatch batch = new CustomerUnitNotaryNoticeEmailBatch();
        batch.finish(null);
    }
 

}