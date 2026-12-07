public class AddFloorsToBuildingLwcController {

    @AuraEnabled
    public static ValidRecordType getValidRecordTypeOfFloor(Id buildingId){
        Map<String, Id> recTypeMap = new Map<String, Id>();
        for(RecordType rt : [Select Id, Name from RecordType where sObjectType='Floor__c']){
            recTypeMap.put(rt.Name, rt.Id);
        }
        
		Building__c bldng = [Select Id, recordType.Name from Building__c where Id = :buildingId][0];
        ValidRecordType obj = new ValidRecordType();
        obj.recTypeId = recTypeMap.get('Floor');
        obj.name = 'Floor';
        return obj;
    }
    
    public class ValidRecordType{
        @AuraEnabled public Id recTypeId;
        @AuraEnabled public String name;
    }
}