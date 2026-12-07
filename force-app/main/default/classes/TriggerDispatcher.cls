public class TriggerDispatcher {

    // ---------------- Global bypass flags ----------------
    public static Boolean BYPASS_TRIGGER = false;
    public static Boolean BYPASS_INSERT  = false;
    public static Boolean BYPASS_UPDATE  = false;
    public static Boolean BYPASS_DELETE  = false;

    // ---------------- Per-object/action bypass ----------------
    private static Map<String, Set<String>> BYPASS_OBJECT_ACTIONS = new Map<String, Set<String>>();

    // ---------------- Methods to set/reset bypass ----------------
    // TriggerDispatcher.SET_BYPASS_TRIGGER();;
    public static void SET_BYPASS_TRIGGER() { BYPASS_TRIGGER = true; }

    // TriggerDispatcher.RESET_BYPASS_TRIGGER();;
    public static void RESET_BYPASS_TRIGGER() {
        BYPASS_TRIGGER = false;
        BYPASS_INSERT  = false;
        BYPASS_UPDATE  = false;
        BYPASS_DELETE  = false;
        BYPASS_OBJECT_ACTIONS.clear();
    }


    // TriggerDispatcher.BYPASS_OBJECT('Account');
    public static void BYPASS_OBJECT(String objectApiName) {
        BYPASS_OBJECT(objectApiName, new List<String>{'INSERT','UPDATE','DELETE'});
    }

    // TriggerDispatcher.REMOVE_BYPASS_OBJECT('Account');
    public static void REMOVE_BYPASS_OBJECT(String objectApiName) {
        if (BYPASS_OBJECT_ACTIONS.containsKey(objectApiName)) {
            BYPASS_OBJECT_ACTIONS.get(objectApiName).clear();
        }
    }

    //  TriggerDispatcher.BYPASS_OBJECT('Account', new List<String>{'INSERT', 'UPDATE'});
    public static void BYPASS_OBJECT(String objectApiName, List<String> actions) {
        if (!BYPASS_OBJECT_ACTIONS.containsKey(objectApiName)) {
            BYPASS_OBJECT_ACTIONS.put(objectApiName, new Set<String>());
        }
        BYPASS_OBJECT_ACTIONS.get(objectApiName).addAll(actions);
    }

    //  TriggerDispatcher.REMOVE_BYPASS_OBJECT('Account', new List<String>{'UPDATE'});
    public static void REMOVE_BYPASS_OBJECT(String objectApiName, List<String> actions) {
        if (BYPASS_OBJECT_ACTIONS.containsKey(objectApiName)) {
            BYPASS_OBJECT_ACTIONS.get(objectApiName).removeAll(actions);
        }
    }


    public static void run(TriggerDispatcherInterface.DispatcherHandler handler,String objectApiName) {
        runHandler(handler,objectApiName);
    }

    public static void run(TriggerDispatcherInterface.DispatcherEvents handler,String objectApiName) {
        runHandler(handler,objectApiName);
    }

    private static void runHandler(Object handler,String objectApiName) {
        if (handler == null) return;

        if (objectApiName == null) return;

        Trigger_Execution_Settings__c tes = Trigger_Execution_Settings__c.getValues(objectApiName);

        // Check bypass
        if (!shouldBypass(objectApiName, tes)) {

            if (handler instanceof TriggerDispatcherInterface.DispatcherHandler) {
                executeHandler((TriggerDispatcherInterface.DispatcherHandler) handler);
            }
            else if (handler instanceof TriggerDispatcherInterface.DispatcherEvents) {
                executeHandler((TriggerDispatcherInterface.DispatcherEvents) handler);
            }
            
        } else {
            System.debug('Trigger skipped for ' + objectApiName);
        }

        // Run field tracking if enabled
        runFieldTracking(objectApiName, tes);
    }



    // ---------------- Check if trigger should be bypassed ----------------
    private static Boolean shouldBypass(String objectApiName, Trigger_Execution_Settings__c tes) {

        // Check global flags
        if (BYPASS_TRIGGER) { return true; }

        Boolean bypassTrigger = FeatureManagement.checkPermission('BypassTrigger');

        if(bypassTrigger) {  return true; }

        Trigger_Execution_Settings__c tesForAll = Trigger_Execution_Settings__c.getValues('All');
        if(tesForAll != null && tesForAll.BypassTrigger__c) { return true; }

        if ((Trigger.isInsert && BYPASS_INSERT) || (Trigger.isUpdate && BYPASS_UPDATE) || (Trigger.isDelete && BYPASS_DELETE)) { 
            return true; 
        }

        // Check per-object/action bypass
        if (BYPASS_OBJECT_ACTIONS.containsKey(objectApiName)) {
            Set<String> actions = BYPASS_OBJECT_ACTIONS.get(objectApiName);
            if ((Trigger.isInsert && actions.contains('INSERT')) ||
                (Trigger.isUpdate && actions.contains('UPDATE')) ||
                (Trigger.isDelete && actions.contains('DELETE'))) {
                return true;
            }
        }

        // Check custom setting
        if (tes != null && tes.BypassTrigger__c) { return true; }

        return false;
    }

    // ---------------- Execute Old Trigger Framwork ----------------
    @TestVisible
    private static void executeHandler(TriggerDispatcherInterface.DispatcherEvents handler) {
        if (Trigger.isBefore) {
            if (Trigger.isInsert) {
                handler.BeforeInsertEvent();
            } else if (Trigger.isUpdate) {
                handler.BeforeUpdateEvent();
            } else if (Trigger.isDelete) {
                handler.BeforeDeleteEvent();
            }
        } else {
            if (Trigger.isInsert) {
                handler.AfterInsertEvent();
            } else if (Trigger.isUpdate) {
                handler.AfterUpdateEvent();
            } else if (Trigger.isDelete) {
                handler.AfterDeleteEvent();
            } else if (Trigger.isUndelete) {
                handler.AfterUndeleteEvent();
            }
        }
    }
    
    // ---------------- Execute correct method on handler ----------------
    @TestVisible
    private static void executeHandler(TriggerDispatcherInterface.DispatcherHandler handler) {

        if (Trigger.isBefore) {

            if (Trigger.isInsert) {
                handler.executeBeforeInsertTrigger(Trigger.new);
            } 
            else if (Trigger.isUpdate) {
                handler.executeBeforeUpdateTrigger(Trigger.new, Trigger.newMap, Trigger.oldMap);
            } 
            else if (Trigger.isDelete) {
                handler.executeBeforeDeleteTrigger(Trigger.oldMap);
            }

        } else {

            if (Trigger.isInsert) {
                handler.executeAfterInsertTrigger(Trigger.new, Trigger.newMap);
            } 
            else if (Trigger.isUpdate) {
                handler.executeAfterUpdateTrigger(Trigger.new, Trigger.newMap, Trigger.oldMap);
            } 
            else if (Trigger.isDelete) {
                handler.executeAfterDeleteTrigger(Trigger.oldMap);
            }
        }
    }



    // ---------------- Run field tracking conditionally ----------------
    private static void runFieldTracking(String objectApiName, Trigger_Execution_Settings__c tes) {

        if (tes == null) { return; }

        Boolean runAfterInsert = tes.Add_FieldTracking_After_Insert__c;
        Boolean runAfterUpdate = tes.Add_FieldTracking_After_Update__c;

        if (Trigger.isAfter && ( (Trigger.isInsert && runAfterInsert ) || (Trigger.isUpdate && runAfterUpdate) )) {

            Map<Id, SObject> oldMap = null;
            if (Trigger.isUpdate) { oldMap = Trigger.oldMap; }

            List<SObject> newList = null;
            if (Trigger.isInsert || Trigger.isUpdate) { newList = Trigger.new; }

            if (newList != null && !newList.isEmpty()) {
                FieldTrackingHandler.logChanges(newList, oldMap);
            }
        }
    }
 
}