@isTest
public class CreateProjectAndBuildingsController_Test {
    
    @isTest
    public static void createBuildingsTest(){
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, false);
        CreateProjectAndBuildingsController.createBuildings(builList);
        CreateProjectAndBuildingsController.getBuildingRecordTypes();
    }
}