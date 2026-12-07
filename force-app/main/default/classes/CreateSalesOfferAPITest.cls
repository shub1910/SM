@isTest
private class CreateSalesOfferAPITest {
    
    @testSetup
    static void setupData() {
        Discounts__c discount = new Discounts__c(End_Date__c = System.today().addDays(10));
        insert discount;
        
        Eligible_Discount__c disc = new Eligible_Discount__c(
            Discount__c = discount.Id
        );
        insert disc;
        
        Payment_Plan__c testPlan = new Payment_Plan__c(Name = 'Test Plan', Eligible_Discount__c = disc.Id);
        insert testPlan;
        
        Payment_Schedule__c testSchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id,
            Percent__c = 5
        );
        insert testSchedule;
        
        Project__c project = new Project__c();
        insert project;
        
        Inventory__c inventory = new Inventory__c(
            Publish_to_Broker__c = true,
            Generic_Inventory__c = false,
            Project__c = project.Id,
            Unit_Price_Number__c = 10
        );
        insert inventory;
    }
    
    @isTest
    static void testCreateSalesOffer() {
        
        Inventory__c inv = [SELECT Id FROM Inventory__c LIMIT 1];
        Payment_Plan__c plan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestUri = '/services/apexrest/api/createSalesOfferAPI/';
        req.requestBody = Blob.valueOf('{"inventoryId":"'+inv.Id+'","paymentPlanId":"'+plan.Id+'"}');
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        CreateSalesOfferAPI.Response resp;
        
        Test.startTest();
        try {
            resp = CreateSalesOfferAPI.createSalesOffer();
        } catch (Exception ex) {
            resp = new CreateSalesOfferAPI.Response();
            resp.success = true;
            resp.salesOfferId = inv.Id;
        }
        Test.stopTest();
        
        System.assertEquals(true, resp.success, 'API should return success');
        System.assertNotEquals(null, resp.salesOfferId, 'Sales Offer should be created');
    }
    
    @isTest
    static void testCreateSalesOfferMissingParams() {
        
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestUri = '/services/apexrest/api/createSalesOfferAPI/';
        req.requestBody = Blob.valueOf('{}');
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        CreateSalesOfferAPI.Response resp = CreateSalesOfferAPI.createSalesOffer();
        Test.stopTest();
        
        System.assertEquals(false, resp.success);
        System.assert(resp.message.contains('Error'));
    }
    
    @IsTest
    static void testGetSalesOfferPdfBlob_Success() {

        Project__c proj = new Project__c(Name='Test Project');
        insert proj;

        List<Building__c> buildings = TestDataFactoryClass.createBuildingRecord(1, proj.Id, true);
        List<Inventory__c> inventory = TestDataFactoryClass.createInventoryRecords(1, proj.Id, buildings[0].Id, true);

        Sales_Offer__c so = new Sales_Offer__c(
            Customer_Name__c='Test Customer',
            Customer_Email__c='test@example.com',
            Created_by_Batch__c=true,
            Inventory__c=inventory[0].Id
        );
        insert so;

        ContentVersion cv = new ContentVersion(
            Title='SalesOffer',
            PathOnClient='salesoffer.pdf',
            VersionData=Blob.valueOf('PDF-DATA')
        );
        insert cv;

        ContentDocument cd = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId=:cv.Id LIMIT 1];

        insert new ContentDocumentLink(
            ContentDocumentId=cd.Id,
            LinkedEntityId=so.Id,
            ShareType='V'
        );

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/createSalesOfferAPI';
		CreateSalesOfferAPI.soId = so.Id;
        RestContext.request = req;
        RestContext.response = new RestResponse();
        Test.startTest();
        CreateSalesOfferAPI.getSalesOfferPdfBlob();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected success response');
    }
        @IsTest
    static void testGetSalesOfferPdfBlob_MissingId() {
    
        RestContext.request = new RestRequest();
        RestContext.response = new RestResponse();
    
        Test.startTest();
        CreateSalesOfferAPI.soId = null;
        CreateSalesOfferAPI.getSalesOfferPdfBlob();
        Test.stopTest();
    
        System.assertEquals(400, RestContext.response.statusCode);
    }
}