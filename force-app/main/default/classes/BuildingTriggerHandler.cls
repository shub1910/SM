public with sharing class BuildingTriggerHandler {
    public BuildingTriggerHandler() {}

    public void onBeforeUpdate(List<Building__c> newList, Map<Id, Building__c> oldMap) {
        
    }

    public void onAfterUpdate(List<Building__c> newList, Map<Id, Building__c> oldMap) {
        BuildingTriggerHelper.createTasks(newList, oldMap);
       // BuildingTriggerHelper.createFile(newList, oldMap);
       BuildingTriggerHelper.createHandoverCase(newList, oldMap);
    }
}