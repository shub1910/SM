public class CreateProjectAndBuildingsController {
	@AuraEnabled
    public static void createBuildings(List<Building__c> lstBuilding){
        System.debug(lstBuilding[0].RecordTypeId);
        Database.insert(lstBuilding);
    } 
    
    @AuraEnabled(cacheable=true)
    public static List<RecordType> getBuildingRecordTypes(){
       return [Select Id, Name from RecordType where sObjectType='Building__c'];
    }
}