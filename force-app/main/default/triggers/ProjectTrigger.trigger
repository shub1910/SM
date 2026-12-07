/********************************************************************************
 * Class Name   : ProjectTrigger
 * Created date : 15-10-2025
 * Created by   : Adarsh Puthalath
 * Description  : Trigger for Project__c object
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.0      | 15-10-2025    | Adarsh Puthalath | Initial version
 * 1.1      | 23-10-2025    | Adarsh Puthalath | Added before insert and before update methods
 *************************************************************************************/
trigger ProjectTrigger on Project__c (before insert, before update, after insert, after update) {
    if (ProjectTriggerHandler.byPassProjectTrigger) {
        return;
    }

    if (Trigger.isBefore){
        if (Trigger.isInsert){
            ProjectTriggerHandler.beforeInsert(Trigger.new); //v1.1
        }

        if (Trigger.isUpdate) {
            ProjectTriggerHandler.beforeUpdate(Trigger.newMap, Trigger.oldMap); //v1.1
        }
    }

    if (Trigger.isAfter){
        if (Trigger.isInsert){
            ProjectTriggerHandler.afterInsert(Trigger.newMap); //v1.0
        }

        if (Trigger.isUpdate) {
            ProjectTriggerHandler.afterUpdate(Trigger.newMap, Trigger.oldMap); //v1.0
        }
    }
}