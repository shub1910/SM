public class CallingListTriggerHandler {
    @testVisible public static Set<Id> CLids = new Set<Id>();
    @testVisible public static Boolean bypassLoadBalancing = false;
    public static void performLoadBalancedAndRRAssignment(List<Calling_List__c> callingList) {
        System.debug('Batch Scope Records: ' + callingList);
        List<Calling_List__c> welcomeCallList = new List<Calling_List__c>();
        try {
            List<Calling_List__c> clToUpdate = new List<Calling_List__c>();
            Set<Id> cuIds = new Set<Id>();
            RecordType rt = [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Calling_List__c' AND DeveloperName = 'Welcome_Call' LIMIT 1];
            for (Calling_List__c cl : callingList) {
                if(cl.RecordTypeId == rt.Id && cl.Routed__c == false) {
                    welcomeCallList.add(cl);
                    if (cl.Customer_Unit__c != null) {
                        cuIds.add(cl.Customer_Unit__c);
                    }
                }
            }

            Map<Id, set<Id>> bookingBatchMap = new Map<Id, set<Id>>();
            if (!cuIds.isEmpty()) {
                for (Customer_Unit__c cu : [SELECT Id, Sales_Booking__c, Sales_Booking__r.Booking_Batch__c FROM Customer_Unit__c WHERE Id IN :cuIds]) {
                    if(cu.Sales_Booking__c != null && cu.Sales_Booking__r.Booking_Batch__c != null) {
                        if (!bookingBatchMap.containsKey(cu.Sales_Booking__r.Booking_Batch__c)) {
                            bookingBatchMap.put(cu.Sales_Booking__r.Booking_Batch__c, new Set<Id>());
                        }
                        bookingBatchMap.get(cu.Sales_Booking__r.Booking_Batch__c).add(cu.Id);
                    }
                }
            }
            List<Booking_Batch__c> batchList = [SELECT Id, Name, (SELECT Id FROM Sales_Bookings__r) FROM Booking_Batch__c WHERE Id IN :bookingBatchMap.keySet()];
            Set<Id> bulkCUnitIds = new Set<Id>();
            Map<Id,Set<Id>> bulkBookingBatchMap = new Map<Id,Set<Id>>();
            if(!batchList.isEmpty()){
                for(Booking_Batch__c bb : batchList){
                    if(bb.Sales_Bookings__r.size() > 1){
                        bulkCUnitIds.addAll(bookingBatchMap.get(bb.Id));
                    }
                }
            }

            Set<String> queueNames = new Set<String>{'English_Queue_WC', 'Arabic_Queue_WC', 'Bulk_Queue_WC'};
            Map<String,Id> groupIdsMap = new Map<String,Id>();
            List<Calling_List__c> bulkCallingList = new List<Calling_List__c>();
            Map<String, Set<Id>> queueWithMembersMap = new Map<String, Set<Id>>();
            for (GroupMember gm : [SELECT Group.DeveloperName,GroupId, UserOrGroupId FROM GroupMember WHERE Group.DeveloperName IN :queueNames]) {
                if (!queueWithMembersMap.containsKey(gm.Group.DeveloperName)) {
                    queueWithMembersMap.put(gm.Group.DeveloperName, new Set<Id>{gm.UserOrGroupId});
                }
                if(!groupIdsMap.containsKey(gm.Group.DeveloperName)){
                    groupIdsMap.put(gm.Group.DeveloperName, gm.GroupId);
                }
                queueWithMembersMap.get(gm.Group.DeveloperName).add(gm.UserOrGroupId);
            }
            System.debug('queueWithMembersMap ==>' + JSON.serialize(queueWithMembersMap));

            Map<String, Set<Id>> queueToAssignMap = new Map<String, Set<Id>>();
            for (String queueName : queueNames) {
                queueToAssignMap.put(queueName, new Set<Id>());
            }
            System.debug('queueToAssignMap ==>' + JSON.serialize(queueToAssignMap));

            Set<String> queuesToBeAssigned = new Set<String>();
            for (Calling_List__c cl : welcomeCallList) {
                if (bulkCUnitIds.contains(cl.Customer_Unit__c)) {
                    queueToAssignMap.get('Bulk_Queue_WC').add(cl.Id);
                    queuesToBeAssigned.add('Bulk_Queue_WC');
                    Calling_List__c newcallingList = new Calling_List__c();
                    newcallingList.Id = cl.Id;
                    newcallingList.OwnerId = groupIdsMap.get('Bulk_Queue_WC');
                    newcallingList.Routed__c = true;
                    newCallingList.Assigned_Date__c = System.now();
                    bulkCallingList.add(newcallingList);
                } else {
                    String preferredLanguage = cl.Preferred_Language__c;
                    if (preferredLanguage == 'Arabic') {
                        queuesToBeAssigned.add('Arabic_Queue_WC');
                        queueToAssignMap.get('Arabic_Queue_WC').add(cl.Id);
                        
                    } else if (preferredLanguage == 'English') {
                        queuesToBeAssigned.add('English_Queue_WC');
                        queueToAssignMap.get('English_Queue_WC').add(cl.Id);
                    } else {
                        queuesToBeAssigned.add('Default_Queue_WC');
                        queueToAssignMap.get('Default_Queue_WC').add(cl.Id);
                    }
                }
            }
            System.debug('queueToAssignMap ==> ' + JSON.serialize(queueToAssignMap));

            Set<Id> allQueueMembers = new Set<Id>();
            for (Set<Id> members : queueWithMembersMap.values()) {
                allQueueMembers.addAll(members);
            }
            System.debug('allQueueMembers: ' + allQueueMembers);

            Map<Id, Integer> callingListCountMap = new Map<Id, Integer>();
            for (Id userId : allQueueMembers) {
                callingListCountMap.put(userId, 0);
            }
            System.debug('callingListCountMap ==>' + JSON.serialize(callingListCountMap));

            List<AggregateResult> results = [SELECT OwnerId, COUNT(Id) recordCount FROM Calling_List__c WHERE OwnerId IN :allQueueMembers AND Routed__c = true AND RecordType.DeveloperName = 'Welcome_Call' GROUP BY OwnerId];
            System.debug('results ==>' + JSON.serialize(results));

            for (AggregateResult result : results) {
                if (result != null) {
                    callingListCountMap.put((Id) result.get('OwnerId'), (Integer) result.get('recordCount'));
                }
            }
            System.debug('callingListCountMap ==>' + JSON.serialize(callingListCountMap));

            for (String queueName : queueToAssignMap.keySet()) {
                System.debug('Processing queueName: ' + queueName);
                if(queueName != 'Bulk_Queue_WC'){
                	if (!queueToAssignMap.get(queueName).isEmpty() && !queueWithMembersMap.get(queueName).isEmpty() && queueWithMembersMap.get(queueName).size() > 1) {
                    List<Id> callingListIdList = new List<Id>(queueToAssignMap.get(queueName));
                    List<Id> callingListOwnerIdList = new List<Id>(queueWithMembersMap.get(queueName));
                    System.debug('callingListIdList ==>'+ JSON.serialize(callingListIdList));
                    System.debug('callingListOwnerIdList ==>'+ JSON.serialize(callingListOwnerIdList));
                    Map<Id, Integer> filteredCallingListCountMap = new Map<Id, Integer>();
                    for (Id ownerId : callingListOwnerIdList) {
                        if(!filteredCallingListCountMap.containsKey(ownerId)) {
                            filteredCallingListCountMap.put(ownerId, 0);
                        }
                        filteredCallingListCountMap.put(ownerId, callingListCountMap.get(ownerId));
                        // if (callingListCountMap.containsKey(ownerId)) {
                            //     filteredCallingListCountMap.put(ownerId, callingListCountMap.get(ownerId));
                        // } else {
                            //     filteredCallingListCountMap.put(ownerId, 0);
                        // }
                    }
                    System.debug('filteredCallingListCountMap for queue => ' + queueName + ' : ' + JSON.serialize(filteredCallingListCountMap));

                    List<Calling_List__c> callingListToUpdate = new List<Calling_List__c>();
                    if (bypassLoadBalancing) {
                        CallingListAssignmentController.byPassLoadBalanceByCode = true;
                    }

                    System.debug('Assigning calling lists for queue: ' + queueName);
                    if (!CLids.containsAll(callingListIdList)) {
                        callingListToUpdate = CallingListAssignmentController.assignCallingLists(callingListIdList, callingListOwnerIdList, filteredCallingListCountMap, queueName);
                        CLids.addAll(callingListIdList);
                    }

                    if (!callingListToUpdate.isEmpty()) {
                        clToUpdate.addAll(callingListToUpdate);
                    }
                }
                }
            }
            if(!bulkCallingList.isEmpty()){
                clToUpdate.addAll(bulkCallingList);
            }
            System.debug('clToUpdate ==>' + JSON.serialize(clToUpdate));
            if (!clToUpdate.isEmpty()) {
                Database.SaveResult[] updateResults = Database.update(clToUpdate, false);
                for (Database.SaveResult sr : updateResults) {
                    if (sr.isSuccess()) {
                        System.debug('Successfully updated record with ID: ' + sr.getId());
                    } else {
                        for (Database.Error err : sr.getErrors()) {
                            System.debug('Failed to update record with ID: ' + sr.getId() + ' because: ' + err.getMessage());
                        }
                    }
                }
            }
        } finally {
            CallingListAssignmentController.byPassLoadBalanceByCode = false;
            bypassLoadBalancing = false;
        }
    }
    
}