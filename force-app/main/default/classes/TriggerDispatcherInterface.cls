public class TriggerDispatcherInterface {

    public interface DispatcherHandler {
       void executeBeforeInsertTrigger(List<SObject> newList);
       void executeAfterInsertTrigger(List<SObject> newList, Map<Id,SObject> newMap);
       void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap);
       void executeAfterUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap);
       void executeBeforeDeleteTrigger(Map<Id,SObject> oldMap);
       void executeAfterDeleteTrigger(Map<Id,SObject> oldMap);
   }

   public interface DispatcherEvents {
       void BeforeInsertEvent();
       void BeforeUpdateEvent();
       void BeforeDeleteEvent();
       void AfterInsertEvent();
       void AfterUpdateEvent();
       void AfterDeleteEvent();
       void AfterUndeleteEvent();
   }

}