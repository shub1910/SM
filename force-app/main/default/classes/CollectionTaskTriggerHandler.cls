public class CollectionTaskTriggerHandler {
    
    private static final Map<String, String> NEXT_TASK_MAP = new Map<String, String>{
        'Generate Default Notice' => 'Send Defaulter Notice',
        'Send Defaulter Notice' => 'Send notice via Courier',
        'Send notice via Courier' => 'Mark unit for termination'
    };
    
    private static final Map<String, Integer> TASK_DUE_DAYS = new Map<String, Integer>{
        'Send Defaulter Notice' => 1,
        'Send notice via Courier' => 0,
        'Mark unit for termination' => 15
    };
    
    public void validateTaskCompletion(List<Task> newTasks, Map<Id, Task> oldMap) {
        Set<Id> callingListIds = new Set<Id>();
        
        for(Task task : newTasks) {
            Task oldTask = oldMap.get(task.Id);
            if(task.WhatId != null && 
               String.valueOf(task.WhatId).startsWith('a0j') && 
               task.Status == 'Completed' && 
               oldTask.Status != 'Completed') {
                callingListIds.add(task.WhatId);
            }
        }
        
        if(callingListIds.isEmpty()) return;
        
        Map<Id, Calling_List__c> callingLists = new Map<Id, Calling_List__c>([
            SELECT Id, Defaulter_Notice_Generated__c, Defaulter_Notice_Sent_Date__c, 
                   AWB_Details__c, Marked_for_Termination__c, RecordType.DeveloperName
            FROM Calling_List__c 
            WHERE Id IN :callingListIds
        ]);
        
        for(Task task : newTasks) {
            if(task.Status != 'Completed' || 
               oldMap.get(task.Id).Status == 'Completed' ||
               !callingLists.containsKey(task.WhatId)) continue;
            
            Calling_List__c cl = callingLists.get(task.WhatId);
            
            if(cl.RecordType.DeveloperName != 'Collection_List') continue;
            
            if(task.Subject.startsWith('Generate Default Notice') && !cl.Defaulter_Notice_Generated__c) {
                task.addError('Cannot complete this task until Defaulter Notice is generated');
            }
            else if(task.Subject.startsWith('Send Defaulter Notice') && cl.Defaulter_Notice_Sent_Date__c == null) {
                task.addError('Cannot complete this task until Defaulter Notice Sent ');
            }
            else if(task.Subject.startsWith('Send notice via Courier') && cl.AWB_Details__c == null) {
                task.addError('Cannot complete this task until AWB Details are populated');
            }
            else if(task.Subject.startsWith('Mark unit for termination') && !cl.Marked_for_Termination__c) {
                task.addError('Cannot complete this task until unit is marked for termination');
            }
        }
    }
    
    public void createNextSequenceTask(List<Task> newTasks, Map<Id, Task> oldMap) {
        Set<Id> callingListIds = new Set<Id>();
        List<Task> tasksToCreate = new List<Task>();
        List<Calling_List__c> callingListToUpdate = new List<Calling_List__c>();
       
        for(Task task : newTasks) {
            Task oldTask = oldMap.get(task.Id);
            if(task.Status == 'Completed' && 
               oldTask.Status != 'Completed' && task.Task_Type__c == 'Collection' &&
               task.WhatId != null && 
               String.valueOf(task.WhatId).startsWith('a0j')) {

                if(task.Subject.startsWith('Callback Required') || task.Subject.startsWith('Follow up on Promise to Pay') 
                || task.Subject.startsWith('Please update contact detais for customer'))  {
                    Calling_List__c objCL = new Calling_List__c();
                    objCL.Id = task.WhatId;
                    objCL.Call_Outcome__c = '';
                    objCL.Sub_Outcome__c = '';
                    objCL.Call_Back_Date__c = null;
                    objCL.Promise_to_pay_date__c = null;
                    callingListToUpdate.add(objCL);
                }

                


                
                String currentTaskType = null;
                for(String taskPrefix : NEXT_TASK_MAP.keySet()) {
                    if(task.Subject.startsWith(taskPrefix)) {
                        currentTaskType = taskPrefix;
                        break;
                    }
                }
                
                if(currentTaskType != null) {
                    callingListIds.add(task.WhatId);
                }
            }
        }

        if(!callingListToUpdate.isEmpty()){
            update callingListToUpdate;
        }
        
        if(callingListIds.isEmpty()) return;
        
        // Query Calling Lists
        Map<Id, Calling_List__c> callingLists = new Map<Id, Calling_List__c>([
            SELECT Id, Name, OwnerId, RecordType.DeveloperName
            FROM Calling_List__c 
            WHERE Id IN :callingListIds
        ]);
        
        // Create next tasks in sequence
        for(Task completedTask : newTasks) {
            if(!callingLists.containsKey(completedTask.WhatId)) continue;
            
            Calling_List__c cl = callingLists.get(completedTask.WhatId);
            if(cl.RecordType.DeveloperName != 'Collection_List') continue;
            
            String currentTaskType = null;
            for(String taskPrefix : NEXT_TASK_MAP.keySet()) {
                if(completedTask.Subject.startsWith(taskPrefix)) {
                    currentTaskType = taskPrefix;
                    break;
                }
            }
            
            if(currentTaskType != null && NEXT_TASK_MAP.containsKey(currentTaskType)) {
                String nextTaskType = NEXT_TASK_MAP.get(currentTaskType);
                Integer daysToAdd = TASK_DUE_DAYS.get(nextTaskType);
                
                Id RecordTypeIdCollection =  Schema.SObjectType.Task.getRecordTypeInfosByName().get('Collection').getRecordTypeId(); 
                Task newTask = new Task(
                    Assigned_Department__c = 'Collection',
                    OwnerId = cl.OwnerId,
                    Status = 'Open',
                    Task_Type__c = 'Collection',
                    Subject = nextTaskType + ' - ' + cl.Name,
                    ActivityDate = System.today().addDays(daysToAdd),
                    WhatId = cl.Id,
                    RecordTypeId = RecordTypeIdCollection
                );
                
                tasksToCreate.add(newTask);
            }
        }
        
        if(!tasksToCreate.isEmpty()) {
            insert tasksToCreate;
        }
    }
}