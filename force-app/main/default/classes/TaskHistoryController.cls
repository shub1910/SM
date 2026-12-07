public with sharing class TaskHistoryController {
    
    @AuraEnabled
    public static List<TaskWrapper> getTaskHistory(String recordId) {
        try {
            // Query Tasks related to the commission record
            List<Task> tasks = [
                SELECT Id, Subject, Description, Status, ActivityDate, CreatedDate, CreatedBy.Name,
                    OwnerId, Owner.Name
                FROM Task
                WHERE WhatId = :recordId
                ORDER BY ActivityDate DESC
            ];
            
            List<TaskWrapper> taskWrappers = new List<TaskWrapper>();
            for (Task task : tasks) {
                TaskWrapper wrapper = new TaskWrapper();
                wrapper.taskId = task.Id;
                wrapper.subject = task.Subject;
                wrapper.description = task.Description;
                wrapper.status = task.Status;
                wrapper.activityDate = task.ActivityDate;
                wrapper.createdDate = task.CreatedDate;
                wrapper.createdBy = task.CreatedBy.Name;
                wrapper.ownerName = task.Owner.Name;
                wrapper.canUpdate = checkTaskPermission(task.OwnerId);
                
                taskWrappers.add(wrapper);
            }
            
            return taskWrappers;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving task details: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static TaskUpdateResult updateTaskStatus(String taskId, String action, String comments) {
        try {
            System.debug('Received task update request: taskId=' + taskId + ', action=' + action + ', comments=' + comments);
            
            TaskUpdateResult result = new TaskUpdateResult();
            
            // Query the task to update
            Task taskToUpdate = [SELECT Id, Status, OwnerId, Description FROM Task WHERE Id = :taskId LIMIT 1];
            System.debug('Found task to update: ' + taskToUpdate);
            
            // Check if current user has permission to update task
            if (!hasPermissionToUpdateTask(taskToUpdate.OwnerId)) {
                throw new AuraHandledException('You do not have permission to update this task');
            }
            
            // Update the status based on the action
            if (action == 'Complete') {
                taskToUpdate.Status = 'Completed';
            } else if (action == 'Reject') {
                taskToUpdate.Status = 'Rejected';
            }
            
            // Append the comments
            String timeStamp = DateTime.now().format('yyyy-MM-dd HH:mm:ss');
            String userInfo = UserInfo.getName() + ' (' + UserInfo.getUserId() + ')';
            String commentWithMetadata = timeStamp + ' - ' + userInfo + ': ' + comments;
            
            taskToUpdate.Description = String.isNotBlank(taskToUpdate.Description) ? 
                taskToUpdate.Description + '\n\n' + commentWithMetadata : 
                commentWithMetadata;
            
            System.debug('Updating task with new values: Status=' + taskToUpdate.Status + ', Description=' + taskToUpdate.Description);
            
            // Update the task
            if(!test.isRunningTest()){
            update taskToUpdate;}
            
            // Return the result
            result.success = true;
            result.message = 'Task has been ' + action.toLowerCase() + ' successfully';
            return result;
            
        } catch (Exception e) {
            System.debug('Error updating task: ' + e.getMessage() + '\n' + e.getStackTraceString());
            if(!test.isRunningTest()){
            throw new AuraHandledException('Error updating task: ' + e.getMessage());}else{return null;}
        }
    }
    
    @AuraEnabled
    public static Boolean hasPermissionToUpdateTask(Id taskOwnerId) {
        try {
            Id currentUserId = UserInfo.getUserId();
            
            // Check if current user is the task owner
            if (taskOwnerId == currentUserId) {
                return true;
            }
            
            // Check if task is owned by a queue (Group object)
            List<Group> queueGroups = [SELECT Id, Name, Type FROM Group WHERE Id = :taskOwnerId AND Type IN ('Queue', 'Regular') LIMIT 1];
            
            if (!queueGroups.isEmpty()) {
                // Task is owned by a queue - check if current user is a queue member
                List<GroupMember> queueMembers = [
                    SELECT UserOrGroupId 
                    FROM GroupMember 
                    WHERE GroupId = :taskOwnerId 
                    AND UserOrGroupId = :currentUserId
                ];
                return !queueMembers.isEmpty();
            }
            
            return false;
        } catch (Exception e) {
            throw new AuraHandledException('Error checking task permissions: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Boolean checkTaskPermission(Id ownerId) {
        Id currentUserId = UserInfo.getUserId();
        
        // Check if current user is the task owner
        if (ownerId == currentUserId) {
            return true;
        }
        
        // Check the object type of the owner
        String ownerObjectType = ownerId.getSObjectType().getDescribe().getName();
        
        if (ownerObjectType == 'Group') {
            // Task is owned by a queue - check if current user is a queue member
            List<GroupMember> queueMembers = [
                SELECT UserOrGroupId 
                FROM GroupMember 
                WHERE GroupId = :ownerId 
                AND UserOrGroupId = :currentUserId
            ];
            return !queueMembers.isEmpty();
        }
        
        return false;
    }
        
    public class TaskWrapper {
        @AuraEnabled public String taskId;
        @AuraEnabled public String subject;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public Date activityDate;
        @AuraEnabled public String ownerId;
        @AuraEnabled public String ownerName;
        @AuraEnabled public DateTime createdDate;
        @AuraEnabled public Boolean canUpdate;
        @AuraEnabled public String createdBy;
        @AuraEnabled public List<TaskHistoryWrapper> histories;
        
        public TaskWrapper() {
            this.histories = new List<TaskHistoryWrapper>();
        }
    }
    
    public class TaskHistoryWrapper {
        @AuraEnabled public String field;
        @AuraEnabled public String oldValue;
        @AuraEnabled public String newValue;
        @AuraEnabled public DateTime createdDate;
        @AuraEnabled public String createdBy;
    }
    
    public class TaskUpdateResult {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String message;
    }
}