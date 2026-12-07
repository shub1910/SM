@IsTest
public class PerformanceActivityControllerTest {
    
    @TestSetup 
    static void setupData() {
        insert new Agency__c(Name = 'Test Agency');
        insert new Agency__c(Name = 'Unregistered Agency');
        insert new Project__c(Name = 'Test Project');
    }
    
    private static User createValidUser() {
        Profile p = [
            SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1
        ];
        
        User u = new User(
            Alias = 'tusr',
            Email = 'testuser@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            UserName = 'testuser' + System.currentTimeMillis() + '@test.com',
            Catogory__c = 'Indirect Sales',
            Department_Division__c = 'Agency Team'
        );
        insert u;
        return u;
    }
    
    @IsTest
    static void testSearchAgencies_Blank() {
        List<Agency__c> result =
            PerformanceActivityController.searchAgencies('');
        System.assertEquals(0, result.size());
    }
    
    @IsTest
    static void testSearchAgencies_Value() {
        List<Agency__c> result =
            PerformanceActivityController.searchAgencies('Test');
        System.assertEquals(1, result.size());
    }
    
    @IsTest
    static void testSearchProjects_Blank() {
        List<Project__c> result =
            PerformanceActivityController.searchProjects(null);
        System.assertEquals(0, result.size());
    }
    
    @IsTest
    static void testSearchProjects_Value() {
        List<Project__c> result =
            PerformanceActivityController.searchProjects('Test');
        System.assertEquals(1, result.size());
    }
    
    @IsTest
    static void testGetAgencyById() {
        Agency__c agency =
            [SELECT Id FROM Agency__c WHERE Name='Test Agency' LIMIT 1];
        
        Agency__c result =
            PerformanceActivityController.getAgencyById(agency.Id);
        
        System.assertNotEquals(null, result);
    }
    
    @IsTest
    static void testCreateRecordSuccess() {
        User u = createValidUser();
        Agency__c agency =
            [SELECT Id FROM Agency__c WHERE Name='Test Agency' LIMIT 1];
        
        System.runAs(u) {
            Id recId = PerformanceActivityController.createRecord(
                agency.Id,
                'Test Subject',
                null,
                null,
                null,
                null,
                'Online Meeting',
                System.now(),
                System.now().addHours(1),
                'Completed',
                'Agency Meeting',
                null,
                null,
                'Remarks',
                null,
                null 
            );
            System.assertNotEquals(null, recId);
        }
    }
    
    @IsTest
    static void testMeetingEndBeforeStart() {
        User u = createValidUser();
        Agency__c agency =
            [SELECT Id FROM Agency__c WHERE Name='Test Agency' LIMIT 1];
        
        System.runAs(u) {
            try {
                PerformanceActivityController.createRecord(
                    agency.Id,
                    'Invalid',
                    null,
                    null,
                    null,
                    null,
                    'Online Meeting',
                    System.now(),
                    System.now().addHours(-1),
                    'Completed',
                    'Agency Meeting',
                    null,
                    null,
                    'Remarks',
                    null,
                    null 
                );
                System.assert(false, 'Exception expected');
            } catch (AuraHandledException e) {
                System.assert(true);
            }
        }
    }
    
    @IsTest
    static void testAccessDenied() {
        Profile p =
            [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        
        User u = new User(
            Alias = 'badusr',
            Email = 'bad@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Denied',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            UserName = 'bad' + System.currentTimeMillis() + '@test.com',
            Catogory__c = 'Indirect Sales',
            Department_Division__c = 'Sales Team'
        );
        insert u;
        
        System.runAs(u) {
            try {
                PerformanceActivityController.createRecord(
                    null,
                    'No Access',
                    'Agency',
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null 
                );
                System.assert(false);
            } catch (AuraHandledException e) {
                System.assert(true);
            }
        }
    }
    
    @IsTest
    static void testUnregisteredAgencyMissing() {
        delete [SELECT Id FROM Agency__c WHERE Name = 'Unregistered Agency'];
        
        User u = createValidUser();
        
        System.runAs(u) {
            Boolean exceptionThrown = false;
            try {
                PerformanceActivityController.createRecord(
                    null,
                    'Test',
                    'Some External Agency',
                    null,
                    null,
                    null,
                    'Online Meeting',
                    System.now(),
                    System.now().addHours(1),
                    'Completed',
                    'OTHER',
                    null,
                    null,
                    'Remarks',
                    null,
                    null 
                );
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            
            System.assertEquals(true, exceptionThrown);
        }
    }
    
    @IsTest
    static void testUpdateComments_NullId() {
        PerformanceActivityController.updateComments(null, 'Test');
        System.assert(true);
    }
    
    @IsTest
    static void testUpdateComments_Valid() {
        User u = createValidUser();
        Agency__c agency =
            [SELECT Id FROM Agency__c WHERE Name='Test Agency' LIMIT 1];
        
        System.runAs(u) {
            Id recId = PerformanceActivityController.createRecord(
                agency.Id,
                'Comment Test',
                null,
                null,
                null,
                null,
                'Online Meeting',
                System.now(),
                System.now().addHours(1),
                'Completed',
                'Agency Meeting',
                null,
                null,
                'Remarks',
                null,
                null 
            );
            
            PerformanceActivityController.updateComments(recId, 'Updated');
            
            Work_Log_Activity__c rec =
                [SELECT Comments__c FROM Work_Log_Activity__c WHERE Id=:recId];
            
            System.assertEquals('Updated', rec.Comments__c);
        }
    }
    
    @IsTest
    static void testValidateAndDeleteFile() {
        ContentVersion cv1 = new ContentVersion(
            Title = 'File1',
            PathOnClient = 'File1.txt',
            VersionData = Blob.valueOf('Hello World')
        );
        insert cv1;
        
        Id docId1 =
            [SELECT ContentDocumentId FROM ContentVersion WHERE Id=:cv1.Id]
            .ContentDocumentId;
        
        Boolean result1 =
            PerformanceActivityController.validateAndDeleteFile(docId1, 1);
        System.assertEquals(false, result1);
        
        ContentVersion cv2 = new ContentVersion(
            Title = 'File2',
            PathOnClient = 'File2.txt',
            VersionData = Blob.valueOf('Hello World')
        );
        insert cv2;
        
        Id docId2 =
            [SELECT ContentDocumentId FROM ContentVersion WHERE Id=:cv2.Id]
            .ContentDocumentId;
        
        Boolean result2 =
            PerformanceActivityController.validateAndDeleteFile(docId2, 1000000);
        System.assertEquals(true, result2);
    }
    
    @IsTest
    static void testDeleteContentDocument() {
        ContentVersion cv = new ContentVersion(
            Title = 'Delete',
            PathOnClient = 'Delete.txt',
            VersionData = Blob.valueOf('Hello')
        );
        insert cv;
        
        Id docId =
            [SELECT ContentDocumentId FROM ContentVersion WHERE Id=:cv.Id]
            .ContentDocumentId;
        
        PerformanceActivityController.deleteContentDocument(docId);
        
        Integer cnt =
            [SELECT COUNT() FROM ContentDocument WHERE Id=:docId];
        System.assertEquals(0, cnt);
    }
    
    
    
    @IsTest
    static void testGetMeetingPastDaysLimit() {
        Test.startTest();
        Integer days = PerformanceActivityController.getMeetingPastDaysLimit();
        Test.stopTest();
        
        System.assertNotEquals(null, days);
        System.assert(days > 0);
    }
    
    @IsTest
    static void testLinkFilesToRecord() {
        
        Work_Log_Activity__c w = new Work_Log_Activity__c(
            Subject__c = 'File Link Test'
        );
        insert w;
        
        ContentVersion cv = new ContentVersion(
            Title = 'LinkTest',
            PathOnClient = 'LinkTest.txt',
            VersionData = Blob.valueOf('Test File')
        );
        insert cv;
        
        Id docId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :cv.Id
        ].ContentDocumentId;
        
        Test.startTest();
        PerformanceActivityController.linkFilesToRecord(
            w.Id,
            new List<Id>{ docId }
        );
        Test.stopTest();
        
        
        List<ContentDocumentLink> links = [
            SELECT Id 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :w.Id
        ];
        
        System.assertEquals(1, links.size());
    }
    @IsTest
    static void testGetRestrictedActivityConfig() {
        Test.startTest();
        Map<String, Object> cfg =
            PerformanceActivityController.getRestrictedActivityConfig();
        Test.stopTest();
        
        System.assert(cfg.containsKey('profiles'));
        System.assert(cfg.containsKey('categories'));
        System.assert(cfg.containsKey('departments'));
        System.assert(cfg.containsKey('activityTypes'));
    }
    
}