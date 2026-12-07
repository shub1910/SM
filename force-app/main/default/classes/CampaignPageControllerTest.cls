@IsTest
public class CampaignPageControllerTest {

    @TestSetup
    static void setupTestData() {
        // Create a test user with a Profile
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert testUser;

        // Create a Campaign record type for Roadshow
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType='Campaign__c' AND DeveloperName='Roadshow_Campaign' LIMIT 1];

        // Create a sample Campaign
        Campaign__c camp = new Campaign__c(
            RecordTypeId = rt.Id,
            Type__c = 'Roadshow',
            Active__c = true,
            Status__c = 'Approved',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(5)
        );
        insert camp;
    }

    @IsTest
    static void testCreateRoadShowCampaign() {
        // Create a dummy ContentVersion
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.txt',
            VersionData = Blob.valueOf('Test content')
        );
        insert cv;

        Id docId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

        // Prepare payload
        CampaignPageController.FileDetail fileDetail = new CampaignPageController.FileDetail();
        fileDetail.contentDocumentId = docId;

        CampaignPageController.FileWrapper fileWrap = new CampaignPageController.FileWrapper();
        fileWrap.label = 'Test File';
        fileWrap.files = new List<CampaignPageController.FileDetail>{ fileDetail };

        CampaignPageController.MarketingMaterialWrapper mmWrap = new CampaignPageController.MarketingMaterialWrapper();
        mmWrap.record = new Marketing_Material__c(); // only required fields
        mmWrap.files = new List<CampaignPageController.FileWrapper>{ fileWrap };

        CampaignPageController.AgencyCampaignWrapper acWrap = new CampaignPageController.AgencyCampaignWrapper();
        acWrap.record = new Agency_Campaign__c(); // only required fields
        acWrap.files = new List<CampaignPageController.FileWrapper>{ fileWrap };

        CampaignPageController.CampaignRequestWrapper reqWrap = new CampaignPageController.CampaignRequestWrapper();
        reqWrap.campaign = new Campaign__c();
        reqWrap.campaignFiles = new List<CampaignPageController.FileWrapper>{ fileWrap };
        reqWrap.marketingMaterials = new List<CampaignPageController.MarketingMaterialWrapper>{ mmWrap };
        reqWrap.agencyCampaigns = new List<CampaignPageController.AgencyCampaignWrapper>{ acWrap };

        String jsonPayload = JSON.serialize(reqWrap);

        Test.startTest();
        Id campId = CampaignPageController.createRoadShowCampaign(jsonPayload);
        Test.stopTest();
    }

    @IsTest
    static void testGetCampaignFormJson() {
        Test.startTest();
        String json = CampaignPageController.getCampaignFormJson();
        Test.stopTest();
    }

    @IsTest
    static void testGetAvailableCampaigns() {
        User u = [SELECT Id FROM User LIMIT 1];
        Test.startTest();
        List<Campaign__c> camps1 = CampaignPageController.getAvailableCampaigns(u.Id, 'All');
        List<Campaign__c> camps2 = CampaignPageController.getAvailableCampaigns(u.Id, 'Roadshow');
        List<Campaign__c> camps3 = CampaignPageController.getAvailableCampaigns(u.Id, 'Other');
        Test.stopTest();
    }

    @IsTest
    static void testGetCampaignById() {
        Campaign__c c = [SELECT Id FROM Campaign__c LIMIT 1];

        Test.startTest();
        Campaign__c res1 = CampaignPageController.getCampaignById(c.Id);

        // Lead with valid MobilePhone for custom validation
        Lead l = new Lead(
            FirstName='Test',
            LastName='Lead',
            Company='TestCo',
            Email = 'testuser@example.com',
            Campaign__c = c.Id,
            MobilePhone = '5123456789' // satisfy org validation
        );
        insert l;
        CampaignPageController.getCampaignById(l.Id);

        // EOI__c with only writable fields
        EOI__c eoi = new EOI__c(Campaign__c=c.Id);
        insert eoi;
        CampaignPageController.getCampaignById(eoi.Id);

        // Deal_Exception_Request__c with only writable fields
        Deal_Exception_Request__c der = new Deal_Exception_Request__c(Campaign__c=c.Id);
        insert der;
        CampaignPageController.getCampaignById(der.Id);
        Test.stopTest();
    }

    @IsTest
    static void testParseListString() {
        Test.startTest();
        String jsonList = '["A","B"]';
        List<String> result = (List<String>) JSON.deserialize(jsonList, List<String>.class);
        Test.stopTest();
    }
}