/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : EmailCaseAssignmentHandler
 * Author          : pruthviraj
 * Created Date    : Jan 28, 2026
 * Last Modified By: pruthvi
 * Last Modified On: Jan 28, 2026
 * Description     : Handles owner assignment for Email-to-Case based on
 *                   Queue Assignment Custom Metadata.
 *                   Supports CRM and Collections departments.
 *                   For Collections, Calling List owner takes precedence.
 *  Bitrix-23950
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 28, 2026  │ pruthvi │ v1
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */
public class EmailCaseAssignmentHandler {

    public static void handle(List<Case> caseList) {
        if (caseList == null || caseList.isEmpty()) return;


        Map<Id, Case> refreshedCases = new Map<Id, Case>([
            SELECT Id,
                   OwnerId,
                   Origin,
                   Is_Dummy__c,
                   Existing_Customer_Unit__c
            FROM Case
            WHERE Id IN :caseList
        ]);

        Map<Id, List<Case>> casesByQueue = new Map<Id, List<Case>>();
        for (Case cs : refreshedCases.values()) {
            if (
                cs.Origin == 'Email' &&
                cs.OwnerId != null &&
                cs.OwnerId.getSObjectType() == Group.SObjectType &&
                !cs.Is_Dummy__c
            ) {
                if (!casesByQueue.containsKey(cs.OwnerId)) {
                    casesByQueue.put(cs.OwnerId, new List<Case>());
                }
                casesByQueue.get(cs.OwnerId).add(cs);

            }
        }

        if (casesByQueue.isEmpty()) return;

        Map<Id, Queue_Assignment_Config__mdt> configMap = new Map<Id, Queue_Assignment_Config__mdt>();
        for (Queue_Assignment_Config__mdt cfg : [
            SELECT Is_Active__c,
                   Assignment_Type__c,
                   Supports_Load_Balancing__c,
                   Queue_Developer_Name__c,
                   Queue_Name__c
            FROM Queue_Assignment_Config__mdt
            WHERE Queue_Name__c IN :casesByQueue.keySet()
        ]) {
            configMap.put(cfg.Queue_Name__c, cfg);
        }

        Map<Id, Group> groupMap = new Map<Id, Group>([
            SELECT Id, Name
            FROM Group
            WHERE Id IN :casesByQueue.keySet()
        ]);

        Set<Id> customerUnitIds = new Set<Id>();
        for (List<Case> cl : casesByQueue.values()) {
            for (Case cs : cl) {
                if (cs.Existing_Customer_Unit__c != null) {
                    customerUnitIds.add(cs.Existing_Customer_Unit__c);
                }
            }
        }

        Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c>();

        if (!customerUnitIds.isEmpty()) {
            customerUnitMap = new Map<Id, Customer_Unit__c>([
                SELECT Id, Collection_Agent__c
                FROM Customer_Unit__c
                WHERE Id IN :customerUnitIds
            ]);
        }

     
        List<Case> casesToUpdate = new List<Case>();

        for (Id queueId : casesByQueue.keySet()) {

            Queue_Assignment_Config__mdt config = configMap.get(queueId);
            if (config == null || !config.Is_Active__c) continue;

            String assignmentType = config.Assignment_Type__c;
            if (assignmentType == 'Manual') continue;
            Boolean supportsLB    = config.Supports_Load_Balancing__c;
            String queueName      = groupMap.containsKey(queueId)
                                    ? groupMap.get(queueId).Name
                                    : null;

            for (Case cs : casesByQueue.get(queueId)) {
                Id newOwnerId;

                if (queueName == 'CRM Email Queue') {

                    if (assignmentType == 'Round Robin') {
                        newOwnerId = supportsLB
                            ? CaseAssignmentService.assignLoadBalancing(queueId)
                            : CaseAssignmentService.assignRoundRobin(queueId);
                    }

                }else if (queueName == 'Collections Email Queue') {
                        if (cs.Existing_Customer_Unit__c != null) {
                            Customer_Unit__c cu = customerUnitMap.get(cs.Existing_Customer_Unit__c);
                            if (cu != null && cu.Collection_Agent__c != null) {
                                newOwnerId = cu.Collection_Agent__c;
                            }
                        }

                        if (
                            newOwnerId == null &&
                            assignmentType == 'Round Robin' &&
                            supportsLB == true
                        ) {
                            newOwnerId = CaseAssignmentService.assignLoadBalancing(queueId);
                        }
                    }

                if (newOwnerId != null && newOwnerId != cs.OwnerId) {
                    casesToUpdate.add(
                        new Case(Id = cs.Id, OwnerId = newOwnerId)
                    );
                }
            }
        }
        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
    }

    public static void handleAfterManualCustomerUnitAssignment(
    List<Case> newList,
    Map<Id, Case> oldMap
) {
    if (newList == null || newList.isEmpty() || oldMap == null || oldMap.isEmpty()) {
        return;
    }
    List<Case> candidates = new List<Case>();
    Set<Id> customerUnitIds = new Set<Id>();
    Set<Id> queueIds = new Set<Id>();

    for (Case c : newList) {
        Case oldC = oldMap.get(c.Id);
        if (oldC == null) continue;
        Boolean cuChanged = c.Existing_Customer_Unit__c != null && oldC.Existing_Customer_Unit__c != c.Existing_Customer_Unit__c;
        if (!cuChanged) continue;

        if (c.Origin != 'Email') continue;
        if (c.OwnerId == null || c.OwnerId.getSObjectType() != Group.SObjectType) continue;
        candidates.add(c);
        customerUnitIds.add(c.Existing_Customer_Unit__c);
        queueIds.add(c.OwnerId);
    }

    if (candidates.isEmpty() || customerUnitIds.isEmpty() || queueIds.isEmpty()) {
        return;
    }
    Map<Id, Group> queueMap = new Map<Id, Group>([
        SELECT Id, DeveloperName
        FROM Group
        WHERE Id IN :queueIds
    ]);

    List<Case> filteredCandidates = new List<Case>();
    for (Case c : candidates) {
        Group q = queueMap.get(c.OwnerId);
        if (q != null && q.DeveloperName == 'Collections_Email_Queue') {
            filteredCandidates.add(c);
        }
    }

    if (filteredCandidates.isEmpty()) {
        return;
    }
        Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c>([
            SELECT Id, Collection_Agent__c
            FROM Customer_Unit__c
            WHERE Id IN :customerUnitIds
        ]);


    List<Case> updates = new List<Case>();
    for (Case c : filteredCandidates) {
        Customer_Unit__c cu = customerUnitMap.get(c.Existing_Customer_Unit__c);
        if (cu == null || cu.Collection_Agent__c == null) continue;

        if (cu.Collection_Agent__c != c.OwnerId) {
            updates.add(new Case(Id = c.Id, OwnerId = cu.Collection_Agent__c));
        }
    }
    if (!updates.isEmpty()) {
        update updates;
    }
 }
    
    public static void handle(List<Case> caseList, Map<Id, Case> oldMap) {}
 }