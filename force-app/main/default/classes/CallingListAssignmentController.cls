public class CallingListAssignmentController {
    
    
    private static Integer currentIndex = 0;
    private static Integer ttlCntForLoadBal = 0;
    private static final Boolean byPassLoadBalance = System.Label.Bypass_WelcomeCall_LoadBalancing == 'true';
    public static Boolean byPassLoadBalanceByCode = false;
    
    public static List<Calling_List__c> assignCallingLists(List<Id> callingListIdsList, List<Id> ownerIdsList, Map<Id, Integer> ownerWithCallingListCountMap, String queueName) {
        List<Calling_List__c> assignedCallingList = new List<Calling_List__c>();
        Map<Id, Integer> loadDiffMap = calculateLoadDifference(ownerWithCallingListCountMap);
        System.debug('loadDiffMap ==>' + JSON.serialize(loadDiffMap));
        
        if (ttlCntForLoadBal > 0 && (!byPassLoadBalance || !byPassLoadBalanceByCode)) {
            assignedCallingList = executeProgressiveLoadBalancing(callingListIdsList, loadDiffMap, ownerWithCallingListCountMap);
        }
        System.debug('assignedCallingList LB==>' + JSON.serialize(assignedCallingList));
        
        Integer incomingCallingListSize = callingListIdsList.size();
        Integer assignedCallingListSize = assignedCallingList.size();
        
        if (incomingCallingListSize > assignedCallingListSize) {
            System.debug('Inside Final Round Robin Assignment');
            Integer startIndxCallingListList = assignedCallingListSize > 0 ? assignedCallingListSize : 0;
            assignedCallingList.addAll(executeRoundRobinCallingListAssignment(callingListIdsList, ownerIdsList, startIndxCallingListList));
        }
        return assignedCallingList;
    }
    
    public static Map<Id, Integer> calculateLoadDifference(Map<Id, Integer> ownerWithCallingListCountMap) {
        Integer maxLoadValue = 0; //39
        for (Integer count : ownerWithCallingListCountMap.values()) {
            if (count > maxLoadValue) maxLoadValue = count;
        }
        
        Map<Id, Integer> loadDifferenceMap = new Map<Id, Integer>();
        for (Id CallingListOwnerId : ownerWithCallingListCountMap.keySet()) {
            Integer diff = maxLoadValue - ownerWithCallingListCountMap.get(CallingListOwnerId);
            ttlCntForLoadBal = diff + ttlCntForLoadBal; //16+27+0+16=59
            loadDifferenceMap.put(CallingListOwnerId, diff);
        }
        System.debug('Load Difference Map ==>'+ JSON.serialize(loadDifferenceMap));
        return loadDifferenceMap;
    }
    
    public static List<Calling_List__c> executeProgressiveLoadBalancing(List<Id> callingListIdsList, Map<Id, Integer> LoadDiffMap, Map<Id, Integer> ownerWithCallingListCountMap) {
        List<Calling_List__c> assignedCallingLists = new List<Calling_List__c>();
        Integer assignedCallingListsCount = 0;
        Integer incomingCallingListSize = callingListIdsList.size(); //5
        System.debug('incomingCallingListSize ==>'+ incomingCallingListSize);
        
        Map<Integer, List<Id>> loadToUsersMap = new Map<Integer, List<Id>>();
        Set<Integer> uniqueLoadValues = new Set<Integer>();
        
        for (Id userId : LoadDiffMap.keySet()) {
            Integer loadDiff = LoadDiffMap.get(userId); //16
            if (loadDiff > 0) {
                if (!loadToUsersMap.containsKey(loadDiff)) {
                    loadToUsersMap.put(loadDiff, new List<Id>());
                }
                loadToUsersMap.get(loadDiff).add(userId);
                uniqueLoadValues.add(loadDiff);
            }
        }
        System.debug('loadToUsersMap ==>'+ JSON.serialize(loadToUsersMap));
        System.debug('uniqueLoadValues ==>'+ JSON.serialize(uniqueLoadValues));
        
        List<Integer> sortedLoadValues = new List<Integer>(uniqueLoadValues);
        sortedLoadValues.sort();
        
        List<Id> activeRoundRobinUsers = new List<Id>();
        
        for (Integer i = sortedLoadValues.size() - 1; i >= 0; i--) {
            Integer currentLoadDiff = sortedLoadValues[i]; //27
            
            activeRoundRobinUsers.addAll(loadToUsersMap.get(currentLoadDiff)); //2 users
            System.debug('Current Load Diff ==>' + currentLoadDiff + ' Active Users ==>' + activeRoundRobinUsers);
            
            Integer callingListsToAssignAtLevel;
            if (i > 0) { //I=1
                // Assign callingLists until reaching the next load difference level
                Integer nextLoadDiff = sortedLoadValues[i - 1]; //16
                Integer levelDifference = currentLoadDiff - nextLoadDiff; //27-16 -> 11
                callingListsToAssignAtLevel = Math.min( levelDifference * activeRoundRobinUsers.size(), incomingCallingListSize - assignedCallingListsCount); //5
                System.debug('callingListsToAssignAtLevel 135==>'+ callingListsToAssignAtLevel);
            } else {
                callingListsToAssignAtLevel = incomingCallingListSize - assignedCallingListsCount;
                System.debug('callingListsToAssignAtLevel 138==>'+ callingListsToAssignAtLevel);
            }
            System.debug('callingListsToAssignAtLevel 140==>'+ callingListsToAssignAtLevel);
            
            if (callingListsToAssignAtLevel > 0) { //5
                List<Id> levelCallingListsList = new List<Id>();
                for (Integer idx = assignedCallingListsCount; idx < Math.min(assignedCallingListsCount + callingListsToAssignAtLevel, callingListIdsList.size()); idx++) {
                    levelCallingListsList.add(callingListIdsList[idx]);
                }
                System.debug('levelCallingListsList before==>'+ JSON.serialize(levelCallingListsList));
                List<Calling_List__c> levelAssignments = executeRoundRobinCallingListAssignment(levelCallingListsList, activeRoundRobinUsers, 0);
                System.debug('levelAssignments after==>'+ JSON.serialize(levelAssignments));
                for (Calling_List__c callingList : levelAssignments) {
                    Id ownerId = callingList.OwnerId;
                    ownerWithCallingListCountMap.put(ownerId, ownerWithCallingListCountMap.get(ownerId) + 1);
                    LoadDiffMap.put(ownerId, LoadDiffMap.get(ownerId) - 1);
                }
                System.debug('ownerWithCallingListCountMap ==>'+ JSON.serialize(ownerWithCallingListCountMap));
                System.debug('LoadDiffMap ==>'+ JSON.serialize(LoadDiffMap));
                assignedCallingLists.addAll(levelAssignments);
                assignedCallingListsCount += levelAssignments.size();
            }
            System.debug('assignedCallingListsCount 161 ==>'+ assignedCallingListsCount);
            System.debug('incomingCallingListSize 162==>'+ incomingCallingListSize);
            if (assignedCallingListsCount >= incomingCallingListSize) {
                break;
            }
        }
        return assignedCallingLists;
    }
    
    public static List<Calling_List__c> executeRoundRobinCallingListAssignment(List<Id> callingListIdsList, List<Id> userIds, Integer startIndxCallingListList) {
        Integer userCount = userIds.size(); //2
        Integer userIndex = 0;
        Integer callingListsListSize = callingListIdsList.size(); //5
        List<Calling_List__c> newCallingListList = new List<Calling_List__c>();
        
        for (Integer i = startIndxCallingListList; i < callingListsListSize; i++) {
            Calling_List__c newcallingList = new Calling_List__c();
            newcallingList.Id = callingListIdsList[i];
            newcallingList.OwnerId = userIds[userIndex];
            newcallingList.Routed__c = true;
            newCallingList.Assigned_Date__c = System.now();
            newCallingListList.add(newcallingList);
            userIndex++;
            if (userIndex >= userCount) {
                userIndex = 0;
            }
        }
        System.debug('newCallingListList ===>'+newCallingListList);
        return newCallingListList;
    }
    
    public class DescendingValueComparator implements Comparator<Id> {
        Map<Id, Integer> mapDummy;
        
        public DescendingValueComparator(Map<Id, Integer> paramMap) {
            this.mapDummy = paramMap;
        }
        
        public Integer compare(Id id1, Id id2) {
            Integer value1 = mapDummy.get(id1);
            Integer value2 = mapDummy.get(id2);
            if (value1 > value2) {
                return -1;
            } else if (value1 < value2) {
                return 1;
            } else {
                return 0;
            }
        }
    }
}