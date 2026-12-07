/********************************************************************************
 * Class Name   : ProjectTriggerHandler.cls
 * Created date : 15-10-2025
 * Created by   : Adarsh Puthalath
 * Description  : Trigger handler for Project__c object
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.0      | 15-10-2025    | Adarsh Puthalath | Initial version - Added for Field History Tracking
 * 1.1      | 23-10-2025    | Adarsh Puthalath | Added RERA Registration Flag Validation
 *************************************************************************************/
public class ProjectTriggerHandler {
    public static boolean byPassProjectTrigger = false;

    public static void beforeInsert(List<Project__c> newList) {
        
    }

    public static void beforeUpdate(Map<Id, Project__c> newMap, Map<Id, Project__c> oldMap) {
        ProjectTriggerHelper.reraRegistrationFlagUpdateValidation(newMap, oldMap); //v1.1
    }

    public static void afterInsert(Map<Id, Project__c> newMap) {
        //FieldTrackingHandler.logChanges(newMap.values(), null); //v1.0
    }

    public static void afterUpdate(Map<Id, Project__c> newMap, Map<Id, Project__c> oldMap) {
        //FieldTrackingHandler.logChanges(newMap.values(), oldMap); //v1.0
        ProjectTriggerHelper.constructionUpdateEmailTriggerToCust(newMap.values(), oldMap);
    }
}