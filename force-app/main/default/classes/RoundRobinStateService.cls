/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : RoundRobinStateService
 * Author          : Pruthvi
 * Created Date    : Jan 25, 2026
 * Last Modified By: Pruthviraj
 * Last Modified On: Jan 25, 2026
 * Description     : This class implements for......
 *  
 * Change History  :change set is not working for this class
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 25, 2026  │ pruthvi │ pruthvi--Email-to-case--Bitrix-23950
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public class RoundRobinStateService {

    public static Id getNextUser(
        Id queueId,
        Boolean supportsLoadBalancing
    ) {
        if (queueId == null) return null;

         Set<Id> queueMemberIds = new Set<Id>();
        for (GroupMember gm : [
            SELECT UserOrGroupId
            FROM GroupMember
            WHERE GroupId = :queueId
        ]) {
            queueMemberIds.add(gm.UserOrGroupId);
        }

        if (queueMemberIds.isEmpty()) return null;
        Set<Id> userIdsSet = new Set<Id>();
        for (User u : [
            SELECT Id
            FROM User
            WHERE Id IN :queueMemberIds
            AND IsActive = true
        ]) {
            userIdsSet.add(u.Id);
                    }
                    for (User u : [
                SELECT Id
                FROM User
                WHERE IsActive = true
                AND Id IN (
                    SELECT UserOrGroupId
                    FROM GroupMember
                    WHERE GroupId IN :queueMemberIds
                )
            ]) {
                userIdsSet.add(u.Id);
            }

        if (userIdsSet.isEmpty()) return null;

        List<Id> userIds = new List<Id>(userIdsSet);
        userIds.sort();

        if (!supportsLoadBalancing) {

    Map<Id, Datetime> lastAssignedMap = new Map<Id, Datetime>();

    for (AggregateResult ar : [
        SELECT OwnerId ownerId, MAX(CreatedDate) lastAssigned
        FROM Case
        WHERE OwnerId IN :userIds
        AND RecordType.DeveloperName IN ('CRM_Email','Collections_Email')
        AND CreatedDate = TODAY
        GROUP BY OwnerId
    ]) {
        lastAssignedMap.put(
            (Id) ar.get('ownerId'),
            (Datetime) ar.get('lastAssigned')
        );
    }

    Id selectedUser = userIds[0];
    Datetime oldestTime;

    for (Id uid : userIds) {

        if (!lastAssignedMap.containsKey(uid)) {
            return uid;
        }

        Datetime lastAssigned = lastAssignedMap.get(uid);

        if (oldestTime == null || lastAssigned < oldestTime) {
            oldestTime = lastAssigned;
            selectedUser = uid;
        }
    }

    return selectedUser;
}

        Map<Id, Integer> openCaseCounts = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT OwnerId, COUNT(Id) cnt
            FROM Case
            WHERE OwnerId IN :userIds
            AND IsClosed = false
            AND RecordType.DeveloperName IN ('CRM_Email','Collections_Email')
            GROUP BY OwnerId
        ]) {
            openCaseCounts.put(
                (Id) ar.get('OwnerId'),
                (Integer) ar.get('cnt')
            );
        }

        Id selectedUser;
        Integer minLoad;

        for (Id uid : userIds) {
            Integer load = openCaseCounts.containsKey(uid)
                ? openCaseCounts.get(uid)
                : 0;

            if (minLoad == null || load < minLoad) {
                minLoad = load;
                selectedUser = uid;
            }
        }

        return selectedUser;
    }
}