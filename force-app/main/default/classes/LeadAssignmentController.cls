/******************************************************************************************************************************
 * Classname        : LeadAssignmentController
 * TestClasses      : LeadAssignmentController_Test
 * Author           : deepak.patil@dxfuturetech.com
 * ==================================================================================================================
 * ver      Date            Author              Description
 * 1.6      29-Aug-2024     Deepak Patil        Fixed Apex sorting, robust Load Balancing + Round Robin
 * 1.1      27-Sep-2025     Muhammed Shafeen    Refactored to fix Load Balancing & Round Robin order issues And handling edge cases 
 *******************************************************************************************************************************/
public class LeadAssignmentController {

    private static final Boolean byPassLoadBalance = System.Label.BypassLoadBalancing == 'true';
    public static Boolean byPassLoadBalanceByCode = false;

    /**
     * Assign leads using Load Balancing and Round Robin
     */
    public static List<Lead> assignLeads( List<Id> leadIdsList, List<Id> ownerIdsList,Map<Id, Integer> ownerWithLeadCountMap, Map<Id, Lead> leadMapFromTrigger) {
        List<Lead> assignedLead = new List<Lead>();
        if (leadIdsList.isEmpty() || ownerIdsList.isEmpty()) return assignedLead;

        // Initialize owners with zero leads if missing
        for (Id ownerId : ownerIdsList) {
            if (!ownerWithLeadCountMap.containsKey(ownerId)) ownerWithLeadCountMap.put(ownerId, 0);
        }

        // Load Balancing
        if (!byPassLoadBalance && !byPassLoadBalanceByCode) {
            assignedLead.addAll(executeLoadBalancing(leadIdsList, ownerWithLeadCountMap,leadMapFromTrigger));
        }

        // Round Robin for remaining leads
        Integer remainingLeads = leadIdsList.size() - assignedLead.size();
        if (remainingLeads > 0) {
            List<Id> sortedOwners = new List<Id>(ownerIdsList);
            // Sort owners by current load ascending (least-loaded first)
            sortedOwners.sort(new AscendingLoadComparator(ownerWithLeadCountMap));
            assignedLead.addAll(executeRoundRobinLeadAssignment(leadIdsList, sortedOwners, assignedLead.size()));
        }

        return assignedLead;
    }

    /**
     * Load Balancing: assign leads based on load difference
     */
    public static List<Lead> executeLoadBalancing(List<Id> leadIdsList, Map<Id, Integer> ownerWithLeadCountMap,Map<Id, Lead> leadMap) {
        List<Lead> assignedLeads = new List<Lead>();
        if (leadIdsList.isEmpty() || ownerWithLeadCountMap.isEmpty()) return assignedLeads;
    
        List<Id> owners = new List<Id>(ownerWithLeadCountMap.keySet());
    
        Integer leadIndex = 0;
        while (leadIndex < leadIdsList.size()) {
            owners.sort(new AscendingLoadComparator(ownerWithLeadCountMap));
    
            Id selectedOwnerId;
            Id currentOwnerId;
            Decimal reassignmentCounter;
            
            SObject leadRecord = (leadMap != null && leadMap.containsKey(leadIdsList[leadIndex])) ? leadMap.get(leadIdsList[leadIndex]) : null;
            Map<String, Object> populatedFields = new Map<String, Object>();

            if(leadRecord != null){
                populatedFields = leadRecord.getPopulatedFieldsAsMap();
                currentOwnerId = populatedFields.containsKey('OwnerId')? (Id) populatedFields.get('OwnerId'): null;
                reassignmentCounter = populatedFields.containsKey('Reassignment_Counter__c') ? (Decimal) populatedFields.get('Reassignment_Counter__c'): null;
            }

            for (Id ownerId : owners) {
                if (currentOwnerId == null || ownerId != currentOwnerId) { 
                    selectedOwnerId = ownerId;
                    break;
                }
            }

            Lead l = new Lead();
            l.Id = leadIdsList[leadIndex];
            l.OwnerId = selectedOwnerId;
            l.RR_Assigned__c = true;
            l.Assigned_Date__c = System.now();
            l.Last_Activity_Date_Time__c = System.now();
            if(reassignmentCounter != null){
                l.Reassignment_Counter__c = reassignmentCounter + 1;
            }
            assignedLeads.add(l);
            ownerWithLeadCountMap.put(selectedOwnerId, ownerWithLeadCountMap.get(selectedOwnerId) + 1);
            leadIndex++;
        }
    
        return assignedLeads;
    }


    /**
     * Round Robin: assign leftover leads
     */
    public static List<Lead> executeRoundRobinLeadAssignment( List<Id> leadIdsList, List<Id> ownerIdsList,Integer startIndex) {
        
        List<Lead> rrLeads = new List<Lead>();
        Integer ownerCount = ownerIdsList.size();
        Integer ownerIndex = 0;

        for (Integer i = startIndex; i < leadIdsList.size(); i++) {
            Lead l = new Lead();
            l.Id = leadIdsList[i];
            l.OwnerId = ownerIdsList[ownerIndex];
            l.RR_Assigned__c = true;
            l.Assigned_Date__c = System.now();
            l.Last_Activity_Date_Time__c = System.now();
            rrLeads.add(l);

            ownerIndex++;
            if (ownerIndex >= ownerCount) ownerIndex = 0;
        }

        return rrLeads;
    }

    /**
     * Comparator for descending order of load difference, tie-breaker with Id string
     */
    public class DescendingValueComparator implements Comparator<Id> {
        Map<Id,Integer> mapVal;
        public DescendingValueComparator(Map<Id,Integer> mapVal) { this.mapVal = mapVal; }

        public Integer compare(Id id1, Id id2) {
            Integer v1 = mapVal.get(id1);
            Integer v2 = mapVal.get(id2);
            if (v1 > v2) return -1;
            else if (v1 < v2) return 1;
            else return String.valueOf(id1).compareTo(String.valueOf(id2));
        }
    }

    /**
     * Comparator for ascending order of current load (used in Round Robin), tie-breaker with Id string
     */
    public class AscendingLoadComparator implements Comparator<Id> {
        Map<Id,Integer> mapVal;
        public AscendingLoadComparator(Map<Id,Integer> mapVal) { this.mapVal = mapVal; }

        public Integer compare(Id id1, Id id2) {
            Integer v1 = mapVal.get(id1);
            Integer v2 = mapVal.get(id2);
            if (v1 < v2) return -1;
            else if (v1 > v2) return 1;
            else return String.valueOf(id1).compareTo(String.valueOf(id2));
        }
    }

}