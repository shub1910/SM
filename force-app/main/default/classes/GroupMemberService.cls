/*
public with sharing class GroupMemberService {
    
    @InvocableMethod(label='Get Group Member Emails' description='Returns email addresses of members for a given group ID')
    public static List<List<String>> getGroupMemberEmails(List<String> queueNames) {
        List<Group> groupList=[select id from Group where DeveloperName IN:queueNames AND Type='Queue'];
        Set<Id> groupIds = new Set<Id>();
        for(Group grp:groupList){
            groupIds.add(grp.id);
            System.debug('group id'+grp.id);
        }
        
        // List to hold UserOrGroupIds from GroupMembers
        List<Id> userIds = new List<Id>();
        
        // Query GroupMember records and collect User IDs
        for (GroupMember gm : [
            SELECT UserOrGroupId 
            FROM GroupMember 
            WHERE GroupId IN :groupIds
        ]) {
            userIds.add(gm.UserOrGroupId);
        }
        
        // List to hold emails
        List<String> emails = new List<String>();

        // Query Users for emails based on collected IDs
        for (User user : [
            SELECT Email 
            FROM User 
            WHERE Id IN :userIds AND Email != null
        ]) {
            emails.add(user.Email);
        }
        
        // Return as a list of lists to work with Flow requirements
        return new List<List<String>>{emails};
    }
}*/

public with sharing class GroupMemberService {
    
    @InvocableMethod(label='Get Group Member Emails' description='Returns email addresses of members for a given group ID')
    public static List<List<String>> getGroupMemberEmails(List<Id> groupIds) {
        
        // List to hold UserOrGroupIds from GroupMembers
        List<Id> userIds = new List<Id>();
        
        // Query GroupMember records and collect User IDs
        for (GroupMember gm : [
            SELECT UserOrGroupId 
            FROM GroupMember 
            WHERE GroupId IN :groupIds
        ]) {
            userIds.add(gm.UserOrGroupId);
        }
        
        // List to hold emails
        List<String> emails = new List<String>();

        // Query Users for emails based on collected IDs
        for (User user : [
            SELECT Email 
            FROM User 
            WHERE Id IN :userIds AND Email != null
        ]) {
            emails.add(user.Email);
        }
        
        // Return as a list of lists to work with Flow requirements
        return new List<List<String>>{emails};
    }
}