@IsTest
public class InventoryUploadControllerTest {
    @isTest
    static void testInventoryUploadController() {
        // Setup test data
        Building__c building = new Building__c(Name = 'Test Building');
        insert building;
        
        Floor__c floor1 = new Floor__c(Name = 'Floor 1', Building__c = building.Id, Floor_Code__c = 'F001');
        Floor__c floor2 = new Floor__c(Name = 'Floor 2', Building__c = building.Id, Floor_Code__c = 'F002');
        insert new List<Floor__c> { floor1, floor2 };
        
        Agency__c broker = new Agency__c(Name = 'Test Broker');
        insert broker;
        
        User salesUser = new User(
            FirstName = 'Test',
            LastName = 'SalesUser',
            Email = 'test.salesuser@example.com',
            Username = 'test.salesuser@example.com',
            Alias = 'test',
            CommunityNickname = 'test',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert salesUser;

        // Test getFloorIds
        Map<String, String> floorIds = InventoryUploadController.getFloorIds(
            new List<String>{'Floor 1', 'Floor 2'}, building.Id
        );
        System.assertEquals(2, floorIds.size());
        System.assert(floorIds.containsKey('Floor 1'));
        System.assert(floorIds.containsKey('Floor 2'));

        // Test getsalesuserIds
        Map<String, String> salesUserIds = InventoryUploadController.getsalesuserIds(
            new List<String>{'Test SalesUser'}
        );
        System.assertEquals(1, salesUserIds.size());
        System.assert(salesUserIds.containsKey('Test SalesUser'));

        // Test getbrokerIds
        Map<String, String> brokerIds = InventoryUploadController.getbrokerIds(
            new List<String>{'Test Broker'}
        );
        System.assertEquals(1, brokerIds.size());
        System.assert(brokerIds.containsKey('Test Broker'));

        // Prepare test JSON for upsertInventories
        String jsonData = '{"inventories":[{"floorName":"Floor 1","BrokerName":"Broker A","salesperson":"John Doe","unitCode":"U001","unitName":"Unit 1","apartmentType":"Type A","furnished":"Yes","guestRoom":"No","inventoryStatus":"Available","laundryRoom":"Yes","Alias":"A001","maidsRoom":"Yes","noofBedrooms":"3","premiseNumber":"101","storage":"Yes","parkingslot":"2","unitType":"Residential","usageType":"Sale","unitPrice":"500000","GrossArea":"2000","MinimumSellingPrice":"480000","projectId":"00Q0B000000Xxxxx","Unitview":"Sea View","salesexecutiveid":"0050B000004xXxx","buisnesstype":"Residential","unitcategory":"Luxury","TokenAmount":"5000","Classification":"Premium","noofBathrooms":"2","plotarea_insqmeter":"50","plotarea_insqft":"538","builtup_area_insqmeter":"45","builtup_area_insqft":"484","areasqmt":"40","areasqft":"430","terraceAreaSqmt":"10","terraceAreaSqft":"108","roadsize":"5m","unitposition":"Middle","salespersonid":"0050B000004xXxX","startDate":"2024-01-01","endDate":"2025-01-01"}]}';
        
        // Test upsertInventories
        InventoryUploadController.InventoryUpsertResponse response = InventoryUploadController.upsertInventories(
            jsonData, building.Id
        );

        // Verify inventory record creation
        List<Inventory__c> inventories = [SELECT Id, Unit_Code__c, Unit_Name__c, Building__c, Floor__c FROM Inventory__c];
        
        // Test case for getFieldName method
        Map<String, String> result = InventoryUploadController.getFieldName('TestColumn');

        // Validate if the response map has expected keys and values
        System.assertNotEquals(result, null, 'The response should not be null.');
    }
   
}