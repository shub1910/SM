@isTest
public class BuildingTriggerHandlerTest {

    @isTest
    static void testOnAfterUpdate() {
        // Create a test Building__c record with necessary fields
        Building__c building = new Building__c(
            Name = 'Test Building',
            BCC_Issue_Date__c = Date.today()
        );
        insert building;

        // Simulate update
        building.Name = 'Updated Building';
        update building;

        // Re-query the record and include all required fields
        Building__c updatedBuilding = [
            SELECT Id, Name, BCC_Issue_Date__c 
            FROM Building__c 
            WHERE Id = :building.Id
        ];

        List<Building__c> newList = new List<Building__c>{ updatedBuilding };

        // Add BCC_Issue_Date__c to oldMap too if accessed in helper
        Building__c oldBuilding = building.clone(false, false, false, false);
        oldBuilding.BCC_Issue_Date__c = building.BCC_Issue_Date__c;
        Map<Id, Building__c> oldMap = new Map<Id, Building__c>{ building.Id => oldBuilding };

        Test.startTest();
        BuildingTriggerHandler handler = new BuildingTriggerHandler();
        handler.onAfterUpdate(newList, oldMap);
        Test.stopTest();
    }
}