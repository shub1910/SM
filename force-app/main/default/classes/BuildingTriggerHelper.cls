public with sharing class BuildingTriggerHelper {


    public static void createTasks(List<Building__c> buildings, Map<Id, Building__c> oldMap){
        List<Building__c> buildingsWithIssueDate = new List<Building__c>();
        List<Id> buildingsWithIssueDateIds = new List<Id>();

        for (Building__c building : buildings) {
            if (building.BCC_Issue_Date__c != null && (oldMap?.get(building.Id) == null || oldMap.get(building.Id).BCC_Issue_Date__c != building.BCC_Issue_Date__c)) {
                buildingsWithIssueDate.add(building);
                buildingsWithIssueDateIds.add(building.Id);
            }
        }

        if (!buildingsWithIssueDate.isEmpty()) {
            createHandoverFinanceQueueTask(buildingsWithIssueDate);
           // generateNoticesForRelatedCustomerUnits(buildingsWithIssueDateIds);
        }
    }
    
    public static void createHandoverFinanceQueueTask(List<Building__c> buildings){
         Group handoverQueue = [Select id, name, DeveloperName, Type from Group where Type = 'Queue' AND Name = 'Handover Queue' LIMIT 1];
       // Group financeQueue = [Select id, name, DeveloperName, Type from Group where Type = 'Queue' AND Name = 'CRM Finance Queue' LIMIT 1];
        RecordType handoverRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Task' AND DeveloperName = 'Handover' LIMIT 1];
        List<Task> tasks = new List<Task>();

        for (Building__c building : buildings) {
            Task newTask = new Task();
            newTask.Task_Type__c = 'Handover';
            newTask.RecordTypeId = handoverRecordType.Id;
            //newTask.Subject = 'Create Final Invoices - ' + building.Name;
            newTask.Subject = 'Serve Handover Notice - ' + building.Name;
            //newTask.OwnerId = financeQueue.Id;
             newTask.OwnerId = handoverQueue.Id;
            newTask.WhatId = building.Id;
             newTask.Assigned_Department__c = 'Handover';
            newTask.ActivityDate = building.BCC_Issue_Date__c.addMonths(6);
            tasks.add(newTask); // add depatment as Finance for above task and due date today+1  on closer need to one more for handover queue and handover tearm proceed with handover 
               // subject : Serve Handover Notice   assign to handover Queue  new field checkobx on Buiding "Finance confirmed for Handover"
            //    Implemented in Update Case on Task Closure - Handover
        }

        if (!tasks.isEmpty()) {
            //TaskTriggerHandler.taskBypassed = true;
            insert tasks;
        }
    }

   
    
    public static void createFile(List<Building__c> buildings, Map<Id, Building__c> oldMap){
        List<String> buIds = new List<String> ();
        
        for (Building__c bd : buildings) {
            if (bd.BCC_Issue_Date__c != null && (oldMap?.get(bd.Id) == null || oldMap.get(bd.Id).BCC_Issue_Date__c != bd.BCC_Issue_Date__c)) 
                buIds.add(bd.Id);
        }
        
        if(!buIds.isEmpty()) 
            Database.executeBatch(new GenerateHandoverChargesDocBatch(buIds, null), 10);
    }
    
   
   /**
 * Handover case creation.
 * Original method by Suresh — refactored to:
 *   - run the heavy work in a Queueable
 *   - insert Case FIRST, then Calling_List__c with Case__c already populated
 *   - collapse the two trailing updates into one Case DML
 */
    /* =========================================================
       TRIGGER ENTRY POINT
       Change detection MUST stay synchronous — oldMap does not
       exist in async context. Only Ids cross the boundary.
       ========================================================= */
    public static void createHandoverCase(List<Building__c> buildings, Map<Id, Building__c> oldMap) {
        if (buildings == null || oldMap == null) return;

        Set<Id> buildingIds = new Set<Id>();
        for (Building__c b : buildings) {
            Building__c oldB = oldMap.get(b.Id);
            if (oldB != null
                && b.BCC_Issue_Date__c != null
                && oldB.BCC_Issue_Date__c != b.BCC_Issue_Date__c) {
                buildingIds.add(b.Id);
            }
        }
        if (buildingIds.isEmpty()) return;

        // enqueueJob is illegal from @future and from an existing Queueable's
        // chain depth in some contexts — fall back to inline execution.
        if (System.isFuture() || System.isQueueable()
            || Limits.getQueueableJobs() >= Limits.getLimitQueueableJobs()) {
            process(buildingIds);
        } else {
            System.enqueueJob(new HandoverCaseJob(buildingIds));
        }
    }

    /* =========================================================
       QUEUEABLE WRAPPER
       ========================================================= */
    public class HandoverCaseJob implements Queueable {
        private Set<Id> buildingIds;

        public HandoverCaseJob(Set<Id> buildingIds) {
            this.buildingIds = buildingIds;
        }

        public void execute(QueueableContext ctx) {
            try {
                BuildingTriggerHelper.process(buildingIds);
            } catch (Exception e) {
                // Async failures are invisible to the saving user.
                // Replace with your org's error-log framework.
                System.debug(LoggingLevel.ERROR,
                    'Handover job failed: ' + e.getMessage() + '\n' + e.getStackTraceString());
                throw e; // keep it visible in Apex Jobs
            }
        }
    }

    /* =========================================================
       CORE LOGIC
       ========================================================= */
    public static void process(Set<Id> buildingIds) {
        if (buildingIds == null || buildingIds.isEmpty()) return;

        /* -- 1. Customer Units in scope (dead Cases__r subquery removed) -- */
        Map<Id, Customer_Unit__c> cuMap = new Map<Id, Customer_Unit__c>([
            SELECT Id, Sales_Booking__c, Account__c, Paid_Percentage__c
            FROM Customer_Unit__c
            WHERE Building__c IN :buildingIds
              AND Unit_Active__c = 'Yes'
        ]);
        if (cuMap.isEmpty()) return;
        Map<Id, Decimal> customerUnitVsPaidPercentMap = updatePaidPercentOnHandoverCase(cuMap.keyset());
        /* -- 2. Metadata (DeveloperName everywhere — labels are not stable) -- */
        Id caseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByDeveloperName().get('Handover').getRecordTypeId();

        Id callingListRT = Schema.SObjectType.Calling_List__c
            .getRecordTypeInfosByDeveloperName().get('Handover_List').getRecordTypeId();

        List<Group> queues = [
            SELECT Id FROM Group
            WHERE Type = 'Queue' AND DeveloperName = 'Handover_Queue'
            LIMIT 1
        ];
        if (queues.isEmpty()) {
            //throw new HandoverException('Handover Queue not found.');
        }
        Id handoverQueueId = queues[0].Id;

        /* -- 3. Duplicate guard: existing Handover cases, keyed by Customer Unit --
           NOTE: async, so this read is no longer in the same transaction as the
           insert below. Enforce uniqueness at the DB level if duplicates matter. */
        Map<Id, Case> caseByCu = new Map<Id, Case>();
        for (Case c : [
            SELECT Id, Existing_Customer_Unit__c, Calling_List__c
            FROM Case
            WHERE Existing_Customer_Unit__c IN :cuMap.keySet()
              AND RecordTypeId = :caseRT
        ]) {
            caseByCu.put(c.Existing_Customer_Unit__c, c);
        }
        
        /* -- 4. CASES FIRST -- */
        List<Case> newCases = new List<Case>();
        for (Customer_Unit__c cu : cuMap.values()) {
            if (caseByCu.containsKey(cu.Id)) continue;

            newCases.add(new Case(
                OwnerId                   = handoverQueueId,
                RecordTypeId              = caseRT,
                Status                    = 'Pending with Finance',
                Subject                   = 'SR - Handover',
                Origin                    = 'Handover',
                Existing_Customer_Unit__c = cu.Id,
                Sales_Booking__c          = cu.Sales_Booking__c,
                AccountId                 = cu.Account__c,
                Paid_Percent_On_Customer_Unit__c = customerUnitVsPaidPercentMap.containsKey(cu.Id) ?
                                                   customerUnitVsPaidPercentMap.get(cu.Id) : null
            ));
        }
        if (!newCases.isEmpty()) insert newCases;

        /* -- 5. Re-query for CaseNumber.
              Auto-number fields are NOT populated on the in-memory list after
              insert, so this query is unavoidable — we make it earn its keep. */
        Set<Id> freshlyInserted = new Set<Id>();
        if (!newCases.isEmpty()) {
            for (Case c : [
                SELECT Id, Subject, CaseNumber, Existing_Customer_Unit__c, Calling_List__c
                FROM Case
                WHERE Id IN :newCases
            ]) {
                freshlyInserted.add(c.Id);
                caseByCu.put(c.Existing_Customer_Unit__c, c);
            }
        }

        /* -- 6. Calling Lists, tagged to the Case at insert time.
              Also repairs pre-existing Cases that have no Calling List
              (the original code created these but never linked them). */
        List<Calling_List__c> clToInsert = new List<Calling_List__c>();
        Map<Id, Calling_List__c> clByCaseId = new Map<Id, Calling_List__c>();

        for (Customer_Unit__c cu : cuMap.values()) {
            Case c = caseByCu.get(cu.Id);
            if (c == null || c.Calling_List__c != null) continue;

            Calling_List__c cl = new Calling_List__c(
                Customer_Unit__c     = cu.Id,
                Sales_Booking__c     = cu.Sales_Booking__c,
                Account__c           = cu.Account__c,
                Case__c              = c.Id,          // <-- tagged on insert
                OwnerId              = handoverQueueId,
                RecordTypeId         = callingListRT,
                Collection_Bucket__c = bucketFor(cu.Paid_Percentage__c)
            );
            clToInsert.add(cl);
            clByCaseId.put(c.Id, cl);
        }
        if (!clToInsert.isEmpty()) insert clToInsert;

        /* -- 7. ONE Case update: subject suffix + Calling List back-link.
              Drop the Calling_List__c line entirely if downstream logic can
              traverse Calling_List__c.Case__c instead — then this update only
              fires for newly created cases. */
        List<Case> casesToUpdate = new List<Case>();
        for (Case c : caseByCu.values()) {
            Case upd = new Case(Id = c.Id);
            Boolean dirty = false;

            Calling_List__c cl = clByCaseId.get(c.Id);
            if (cl != null) {
                upd.Calling_List__c = cl.Id;
                dirty = true;
            }
            if (freshlyInserted.contains(c.Id)) {
                upd.Subject = c.Subject + ' : ' + c.CaseNumber; // "SR - Handover : 00035414"
                dirty = true;
            }
            if (dirty) casesToUpdate.add(upd);
        }
        if (!casesToUpdate.isEmpty()) update casesToUpdate;
    }

    /* =========================================================
       HELPERS
       ========================================================= */
    private static String bucketFor(Decimal paidPct) {
        if (paidPct == null || paidPct < 75) return 'Generic';
        if (paidPct >= 100)                  return '100%';
        return '75%';
    }
    
    public static Map<Id, Decimal> updatePaidPercentOnHandoverCase(Set<Id> customerUnitIds) {                        
        Map<Id, Decimal> customerUnitVsPaidPercentMap = new Map<Id, Decimal>();
        if (customerUnitIds.isEmpty()) {
            return null;
        }
        for(Payment_Line_Item__c pli : [
            SELECT Id, Percent__c, Selected_Payment_Plan__r.Customer_Unit__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :customerUnitIds
            AND Invoice_Generated__c = true
            AND Selected_Payment_Plan__r.FGR_Payment_Plan__c = false
            AND Selected_Payment_Plan__r.Is_Furniture_Package__c = false
            AND Selected_Payment_Plan__r.Payment_Plan__r.Name != 'DLD Payment Plan'
        ]) {
            Id customerUnitId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            Decimal total = customerUnitVsPaidPercentMap.containsKey(customerUnitId) ? customerUnitVsPaidPercentMap.get(customerUnitId) : 0;
            
            customerUnitVsPaidPercentMap.put(customerUnitId, total + (pli.Percent__c == null ? 0 : pli.Percent__c));
        }
        return customerUnitVsPaidPercentMap;
    }

   
}