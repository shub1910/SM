@isTest
public class FetchInventoryDetailsTest {
    
    @isTest
    static void testGetInventoryDetails_Success() {
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = project.Id
        );
        insert building;
        
        // Create test Floor
        Floor__c floor = new Floor__c(
            Name = 'Test Floor',
            Building__c = building.Id,
            Floor_Code__c = 'F001'
        );
        insert floor;
        
        List<Inventory__c> inventories = new List<Inventory__c>();
        for (Integer i = 0; i < 5; i++) {
            inventories.add(new Inventory__c(
                Project__c = project.Id,
                Inventory_Status__c = 'Available',
                Unit_Type__c = '2 Bed Room',
                Usage_Type__c = 'Residential',
                Floor__c = floor.Id,
                Unit_View__c = 'Pool View',
                Pool__c = true,
                Parking_slot__c = 1,
                No_of_Bedrooms__c = '3',
                No_of_Bathrooms__c = 2,
                Rera_Location_Area__c = 11,
                Gross_Area__c = 100.5,
                Unit_Price_Number__c = 500000 + i * 10000,
                Topology__c = '2 Bedroom',
                Allocate_start_date_time__c = System.now(),
                Allocate_end_date_time__c = System.now().addDays(7),
                Auto_Released_Date_Time__c = System.now().addDays(1)
            ));
        }
        insert inventories;
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        system.debug('Line 55' + project.Id);
        String projectIds = project.Id;
        req.requestUri = '/services/apexrest/api/inventory/v1?projectId='+projectIds;
        req.httpMethod = 'GET';
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        FetchInventoryDetails.getInventoryDetails();
        
        Test.stopTest();
    }
    
    @isTest
    static void testGetInventoryDetails_MissingProjectId() {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/api/inventory/v1/';
        req.httpMethod = 'GET';
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        FetchInventoryDetails.getInventoryDetails();
    }
    
    @isTest
    static void testGetInventoryDetails_NoAvailableInventories() {
        // Setup test data with no available inventories
        Project__c project = new Project__c(Name = 'Test Project No Inventory');
        insert project;
        
        // Test the REST API with a project that has no available inventories
        Test.startTest();
        RestRequest req = new RestRequest();
        String projectIds = project.Id;
        req.requestUri = '/services/apexrest/api/inventory/v1/?projectId=' + projectIds;
        req.httpMethod = 'GET';
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        FetchInventoryDetails.getInventoryDetails();
        Test.stopTest();
        
    }
}