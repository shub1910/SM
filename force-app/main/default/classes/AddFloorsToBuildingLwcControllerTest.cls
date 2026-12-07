@isTest
public class AddFloorsToBuildingLwcControllerTest {
	@IsTest
    static void testGetValidRecordTypeOfFloor(){
        Id floorRecTypeId;
        if(Schema.SObjectType.Floor__c.getRecordTypeInfosByName().containsKey('Floor')){
            floorRecTypeId = Schema.SObjectType.Floor__c.getRecordTypeInfosByName().get('Floor').getRecordTypeId();
        }else{
            System.assert(false, 'RecordType "Floor" does not exist for Floor__c. Please create this record type.');
        }
        
        // Create a Building__c record
        Building__c building = new Building__c(Name = 'Test Building');
        insert building;
        
        Test.startTest();
        AddFloorsToBuildingLwcController.ValidRecordType result = AddFloorsToBuildingLwcController.getValidRecordTypeOfFloor(building.Id);
		Test.stopTest();
        
        System.assertEquals(floorRecTypeId, result.recTypeId, 'Record type ID should match the Floor record type ID');
        System.assertEquals('Floor', result.name, 'The name should be Floor');
    }
}