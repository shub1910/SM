global class CallingListAssignmentBatch implements Database.Batchable<SObject>, Schedulable, Database.Stateful {
    
    @testVisible public Set<Id> CLids = new Set<Id>();
    @testVisible public Boolean bypassLoadBalancing = false;

    global Database.QueryLocator start(Database.BatchableContext bc) {
        String recType = 'Welcome_Call';
        String query = 'SELECT Id, Account__c, Preferred_Language__c, Routed__c ' +
                       'FROM Calling_List__c ' +
                       'WHERE Routed__c = false ' +
                       'AND RecordType.DeveloperName = \'' + String.escapeSingleQuotes(recType) + '\'';
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<Calling_List__c> scope) {
        System.debug('Batch Scope Records: ' + scope);
        try {
            List<Calling_List__c> clToUpdate = new List<Calling_List__c>();
            Set<Id> accIds = new Set<Id>();
            for (Calling_List__c cl : scope) {
                if (cl.Account__c != null) {
                    accIds.add(cl.Account__c);
                }
            }

            Map<Id, Integer> accCustomerUnitsMap = new Map<Id, Integer>();
            if (!accIds.isEmpty()) {
                for (Account acc : [SELECT Id, (SELECT Id FROM Customer_Units__r) FROM Account WHERE Id IN :accIds]) {
                    accCustomerUnitsMap.put(acc.Id, acc.Customer_Units__r.size());
                }
            }
            System.debug('accCustomerUnitsMap: ' + JSON.serialize(accCustomerUnitsMap));

            Set<String> queueNames = new Set<String>{'English_Queue', 'Arabic_Queue', 'Bulk_Queue'};
            Map<String, Set<Id>> queueWithMembersMap = new Map<String, Set<Id>>();
            for (GroupMember gm : [SELECT Group.DeveloperName, UserOrGroupId FROM GroupMember WHERE Group.DeveloperName IN :queueNames]) {
                if (!queueWithMembersMap.containsKey(gm.Group.DeveloperName)) {
                    queueWithMembersMap.put(gm.Group.DeveloperName, new Set<Id>{gm.UserOrGroupId});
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
            for (Calling_List__c cl : scope) {
                Integer customerUnitCount = accCustomerUnitsMap.get(cl.Account__c);
                if (customerUnitCount != null && customerUnitCount > 1) {
                    queueToAssignMap.get('Bulk_Queue').add(cl.Id);
                    queuesToBeAssigned.add('Bulk_Queue');
                } else {
                    String preferredLanguage = cl.Preferred_Language__c;
                    if (preferredLanguage == 'Arabic') {
                        queuesToBeAssigned.add('Arabic_Queue');
                        queueToAssignMap.get('Arabic_Queue').add(cl.Id);
                    } else {
                        queuesToBeAssigned.add('English_Queue');
                        queueToAssignMap.get('English_Queue').add(cl.Id);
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

    global void finish(Database.BatchableContext bc) {
        System.debug('Batch Job finished successfully.');
    }

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new CallingListAssignmentBatch(), 200);
    }
}