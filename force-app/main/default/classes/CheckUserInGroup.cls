public class CheckUserInGroup {

    @InvocableMethod(label='Check User in Group' description='Checks if the provided User ID exists in the provided Group.')
    public static List<Boolean> checkUserInGroup(List<Inputs> inputList) {
        List<Boolean> results = new List<Boolean>();
        
        // Collect all Group IDs and User IDs from the inputs
        Set<Id> groupIds = new Set<Id>();
        Set<Id> userIds = new Set<Id>();
        
        for (Inputs input : inputList) {
            groupIds.add(input.groupId);
            userIds.add(input.userId);
        }
        
        // Query GroupMembers for the provided Group IDs
        Map<Id, Set<Id>> groupMembersMap = new Map<Id, Set<Id>>();
        for (GroupMember gm : [
            SELECT GroupId, UserOrGroupId 
            FROM GroupMember 
            WHERE GroupId IN :groupIds
        ]) {
            if (!groupMembersMap.containsKey(gm.GroupId)) {
                groupMembersMap.put(gm.GroupId, new Set<Id>());
            }
            groupMembersMap.get(gm.GroupId).add(gm.UserOrGroupId);
        }
        
        // Check if the user exists in the group's members
        for (Inputs input : inputList) {
            if (groupMembersMap.containsKey(input.groupId) && groupMembersMap.get(input.groupId).contains(input.userId)) {
                results.add(true);
            } else {
                results.add(false);
            }
        }
        
        return results;
    }

    // Invocable method input structure
    public class Inputs {
        @InvocableVariable(label='Group Id' required=true)
        public Id groupId;

        @InvocableVariable(label='User Id' required=true)
        public Id userId;
    }
}