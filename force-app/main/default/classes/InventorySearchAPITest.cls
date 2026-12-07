@isTest
private class InventorySearchAPITest {

    @isTest
    static void testSearchInventories_withKeywordMatch() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = proj.Id
        );
        insert building;
        
        Inventory__c inv = new Inventory__c(
            Unit_Name__c = 'Test Room',
            Topology__c = '1 Bedroom',
            Unit_Price_Number__c = 123456,
            Gross_Area__c = 987.65,
            Inventory_Status__c = 'available',
            Project__c = proj.Id,
            Building__c = building.Id,
            Unit_Type__c = 'Residential'
        );
        insert inv;

        Test.startTest();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/inventorySearch/v1/';
        req.httpMethod = 'GET';
        req.params.put('keyword', 'Room'); // Should match Inventory Code
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;
        InventorySearchAPI.InventoryWrapper invWrapper = new InventorySearchAPI.InventoryWrapper(inv);
        InventorySearchAPI.searchInventories();

        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        System.assert(RestContext.response.responseBody != null, 'Expected a response body');
    }

    @isTest
    static void testSearchInventories_emptyKeyword() {
        Test.startTest();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/inventorySearch/v1/';
        req.httpMethod = 'GET';
        req.params.put('keyword', '');
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        InventorySearchAPI.searchInventories();

        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
        System.assert(RestContext.response.responseBody.toString().contains('Missing search keyword'));
    }

    @isTest
    static void testSearchInventories_noMatchKeyword() {
        Project__c proj = new Project__c(Name = 'Dummy Project');
        insert proj;
        
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = proj.Id
        );
        insert building;
        
        Inventory__c inv = new Inventory__c(  
            Unit_Name__c = 'Not Matching',
            Topology__c = 'Studio',
            Unit_Price_Number__c = 654321,
            Gross_Area__c = 432.1,
            Project__c = proj.Id,
            Building__c = building.Id,
            Unit_Type__c = 'Commercial'
        );
        insert inv;

        Test.startTest();

        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/inventorySearch/v1/';
        req.httpMethod = 'GET';
        req.params.put('keyword', 'ZZZZZZ');
        RestContext.request = req;

        RestResponse res = new RestResponse();
        RestContext.response = res;

        InventorySearchAPI.searchInventories();

        Test.stopTest();

        String responseBody = RestContext.response.responseBody.toString();
        System.assertEquals(200, RestContext.response.statusCode);
        System.assert(responseBody.contains('"unit_name_matches":[]'));
        System.assert(responseBody.contains('"inventory_code_matches":[]'));
        System.assert(responseBody.contains('"typology_matches":[]'));
    }
}