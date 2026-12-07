/**
* @File Name : CustomerUnitRemedyNoticeEmailBatchTest.cls
* @Description : Test class for CustomerUnitRemedyNoticeEmailBatch
* @Author : Athira
**/

@isTest
public class CustomerUnitRemedyNoticeEmailBatchTest {
    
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
            Remedy_Notice_Sent__c = false,
            Sent__c = false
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
        
        Id categoryCRTId =
            Schema.SObjectType.Termination_Schema__c
                .getRecordTypeInfosByDeveloperName()
                .get('Category_C')
                .getRecordTypeId();
        
        Termination_Schema__c sch = new Termination_Schema__c( 
            RecordTypeId = categoryCRTId,
            Name = 'Category C'
        );
        insert sch;
        
        Termination_Notices__c ter = new Termination_Notices__c(
            Termination_Schema__c = sch.Id,
            Customer_Unit__c = unit.id,
            Sales_Booking__c = booking.Id
        );
        Insert ter;
        
        system.debug('--ter.Record_Type_Name__c : ' +ter.Record_Type_Name__c);
        
        Termination_Milestone__c tm = new Termination_Milestone__c(
            Termination_Notice__c = ter.Id,
            Name = 'tReview'
        );
        insert tm;
        
        // Insert content version with required Document_Type__c
        ContentVersion cv = new ContentVersion(
            Title = 'Remedy Notice',
            PathOnClient = 'Remedy Notice.pdf',
            VersionData = Blob.valueOf('Test File'),
            IsMajorVersion = true,
            Document_Type__c = 'Remedy Notice'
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
        Database.executeBatch(new CustomerUnitRemedyNoticeEmailBatch(), 1);
        Test.stopTest();
    }
    
    @isTest
    static void testQueryConstructorBatch() {
        String q = 'SELECT Id FROM Customer_Unit__c WHERE Remedy_Notice_Sent__c = false';
        Test.startTest();
        Database.executeBatch(new CustomerUnitRemedyNoticeEmailBatch(q), 1);
        Test.stopTest();
    }
    
    @isTest
    static void testPreDefinedIdsConstructorBatch() {
        Set<Id> ids = new Set<Id>();
        ids.add([SELECT Id FROM Customer_Unit__c LIMIT 1].Id);
        Test.startTest();
        Database.executeBatch(new CustomerUnitRemedyNoticeEmailBatch(ids), 1);
        Test.stopTest();
    }
    
    @isTest
    static void testBatchWithNoEmailOnAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        acc.Email_Address__c = null;
        update acc;
        
        Test.startTest();
        Database.executeBatch(new CustomerUnitRemedyNoticeEmailBatch(), 1);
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
        Database.executeBatch(new CustomerUnitRemedyNoticeEmailBatch(), 1);
        Test.stopTest();
    }
    
    @isTest
    static void testFinishMethodCoverage() {
        CustomerUnitRemedyNoticeEmailBatch batch = new CustomerUnitRemedyNoticeEmailBatch();
        batch.finish(null);
    }
    
    
}