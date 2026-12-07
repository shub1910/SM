global class Collection_CallingListCreationBatch implements Database.Batchable<SObject>, Schedulable {
    
    private Map<String, List<Id>> queueToUsersMap;
    private Id collectionRecordTypeId;
    private Map<Id, Integer> agentWorkloadMap;
    private Id singleRecordId; // New variable to store the single record ID
    private List<Id> recordIds; // New variable to store multiple record IDs
    
    
    //private String invoiceStatusCondition = 'AND ( Invoice_Status__c = \'Open\' OR  Invoice_Status__c = \'Partially Paid\')';
    
    @TestVisible
    private static Boolean isTestMode = false;
    
    // Default constructor
    global Collection_CallingListCreationBatch() {
        System.debug('Initializing default constructor...');
        initialize();
    }
    
    // New constructor to accept a single record ID
    /*global Collection_CallingListCreationBatch(Id recordId) {
System.debug('Initializing constructor with recordId: ' + recordId);
this.singleRecordId = recordId;
initialize();
}*/
    
    //  constructor to accept multiple record IDs
    global Collection_CallingListCreationBatch(List<Id> recordIds) {
        System.debug('Initializing constructor with recordIds: ' + recordIds);
        this.recordIds = recordIds;
        initialize();
    }
    
    private void initialize() {
        System.debug('Initializing batch variables...');
        isTestMode = Test.isRunningTest();
        this.queueToUsersMap = new Map<String, List<Id>>();
        this.agentWorkloadMap = new Map<Id, Integer>();
        
        this.collectionRecordTypeId = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByName()
            .get('Collection_List')?.getRecordTypeId();
        System.debug('Collection Record Type ID: ' + collectionRecordTypeId);
        
        // Step 2: Get all active users and store in a Map<Id, String>
        Map<Id, String> activeUsersMap = new Map<Id, String>();
        
        for (User u : [SELECT Id, Name FROM User WHERE IsActive = TRUE]) {
            activeUsersMap.put(u.Id, u.Name);
        }
        
        for (String queueName : new List<String>{'Collection_DP_Queue', 'Collection_Non_DP'}) {
            queueToUsersMap.put(queueName, new List<Id>());
        }
        
        System.debug('Fetching queue members...');
        for (GroupMember member : [SELECT UserOrGroupId, Group.DeveloperName 
                                   FROM GroupMember 
                                   WHERE Group.DeveloperName IN :queueToUsersMap.keySet()
                                   AND Group.Type = 'Queue']) {
                                       if (String.valueOf(member.UserOrGroupId).startsWith('005')) {
                                           
                                           if(activeUsersMap.containsKey(member.UserOrGroupId)) {
                                               queueToUsersMap.get(member.Group.DeveloperName).add(member.UserOrGroupId);
                                               agentWorkloadMap.put(member.UserOrGroupId, 0); 
                                           }
                                           
                                       }
                                   }
        System.debug('Queue to Users Map: ' + queueToUsersMap);
        System.debug('Agent Workload Map: ' + agentWorkloadMap);
        
        loadAgentWorkloads();
    }
    
    private void loadAgentWorkloads() {
        System.debug('Loading agent workloads...');
        for (AggregateResult ar : [
            SELECT OwnerId, COUNT(Id) workloadCount
            FROM Calling_List__c 
            WHERE Call_Outcome__c != 'Paid'
            AND RecordTypeId = :collectionRecordTypeId
            AND OwnerId IN :agentWorkloadMap.keySet()
            GROUP BY OwnerId
        ]) {
            Id ownerId = (Id)ar.get('OwnerId');
            Integer count = (Integer)ar.get('workloadCount');
            agentWorkloadMap.put(ownerId, count);
        }
        System.debug('Updated Agent Workload Map: ' + agentWorkloadMap);
    }
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        System.debug('Starting batch execution...');
        String query = 'SELECT Id, Account__c, Sales_Booking__c, Collection_Agent__c,DP_Paid__c, ' +
            '(SELECT Id, Invoice_Due_Date__c,Invoice_Category__c, BalanceToPay__c, Invoice_Description__c ' +
            'FROM Invoices__r ' +
            'WHERE Invoice_Status__c != \'Canceled\' ';
        
        if (!isTestMode) {
            //query += invoiceStatusCondition;
        }
        
        query += '), ' +
            '(SELECT Id, Call_Outcome__c, OwnerId, CreatedDate, ' +
            'Last_Invoice_Total__c ' +
            'FROM Calling_Lists__r WHERE RecordType.Name = \'Collection_List\' AND Call_Outcome__c != \'Paid\' AND Call_Outcome__c != \'Deactivated – historical Calling List\' ' +
            'ORDER BY CreatedDate DESC) ' +
            'FROM Customer_Unit__c ' +
            'WHERE Unit_Active__c = \'Yes\' ';
        
        if (!isTestMode) {
            query += 'AND Handover_Date__c = null ' +
                'AND Early_Handover_Date__c = null ' +
                'AND Is_Investor_Unit__c = false ' +
                'AND Is_Management_Unit__c = false ' +
                'AND Excluded_From_CallingList__c = false ' +
                'AND Is_Owner_Unit__c = false ' +
                'AND Is_JV_Unit__c = false ' +
                'AND Is_FGR__c = false ' +
                'AND Marked_for_Termination__c = false ';
        }
        
        if (singleRecordId != null) {
            query += 'AND Id = :singleRecordId ';
        } else if (recordIds != null && !recordIds.isEmpty()) {
            query += 'AND Id IN :recordIds ';
        }
        
        System.debug('Generated Query: ' + query);
        return Database.getQueryLocator(query);
        
    }
    
    global void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        System.debug('Executing batch for scope size: ' + scope.size());
        try {
            Map<Id,Calling_List__c> callingListsToUpsert = new Map<Id,Calling_List__c>();
            List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
            
            for (Customer_Unit__c unit : scope) {
                System.debug('Processing Customer Unit: ' + unit.Id);
                /* if (unit.Invoices__r.isEmpty() && !isTestMode) {
System.debug('Skipping unit with no invoices: ' + unit.Id);
continue;
}*/
                string callingListDay = Label.Collection_Calling_List_Creation_Day;
                Integer callingListDayInt = Integer.valueOf(callingListDay);
                Date oldestDueDate = Date.today();
                Boolean isFirstOfMonth = (Date.today().day() == callingListDayInt);
                Decimal invoiceDueMonthAmount = 0;
                Decimal overdueAmount = 0;
                Boolean isDPPaid = false;
                
                
                Date firstDayOfMonth = Date.newInstance(Date.today().year(), Date.today().month(), 1);
                Date lastDayOfMonth = firstDayOfMonth.addMonths(1).addDays(-1);
                
                system.debug('isFirstOfMonth ' + isFirstOfMonth + ' firstDayOfMonth ' + firstDayOfMonth + ' '+
                             'lastDayOfMonth ' + lastDayOfMonth);
                
                if (!unit.Invoices__r.isEmpty()) {
                    for (Invoice__c inv : unit.Invoices__r) {
                        if (inv.Invoice_Due_Date__c < oldestDueDate) {
                            oldestDueDate = inv.Invoice_Due_Date__c;
                        }
                        /*if (inv.Invoice_Description__c == 'DP') {
isDP = true;
}*/
                        
                        Decimal balanceToPay = inv.BalanceToPay__c != null ? inv.BalanceToPay__c : 0;
                        if (inv.Invoice_Due_Date__c < Date.today() && inv.Invoice_Category__c != 'Proforma') {
                            overdueAmount += balanceToPay;
                        }
                        
                        //Invoice Due Month amount → include all invoices (Proforma + Actual)
                        if (inv.Invoice_Due_Date__c >= firstDayOfMonth && inv.Invoice_Due_Date__c <= lastDayOfMonth) {
                            invoiceDueMonthAmount += balanceToPay;
                        }
                        
                        
                    }
                }
                
                if(unit.DP_Paid__c) {
                    System.debug('Is DP:');
                    isDPPaid = true;
                }
                
                System.debug('Oldest Due Date: ' + oldestDueDate);
                System.debug('Overdue Amount: ' + overdueAmount);
                System.debug('Is DP: ' + isDPPaid);
                
                Integer daysOverdue = oldestDueDate.daysBetween(Date.today());
                String bucket = getBucket(daysOverdue);
                //String queueName = (isDP && daysOverdue <= 14) ? 'Collection_DP_Queue' : 'Collection_Non_DP';
                String queueName = isDPPaid ? 'Collection_Non_DP' : 'Collection_DP_Queue';
                System.debug('Days Overdue: ' + daysOverdue + ', Bucket: ' + bucket + ', Queue Name: ' + queueName);
                
                Boolean needNewCallingList = true;
                Calling_List__c callingListToLink;
                
                if (!unit.Calling_Lists__r.isEmpty() && !isFirstOfMonth ) {
                    Calling_List__c latestList = unit.Calling_Lists__r[0];
                    System.debug('Latest Calling List: ' + latestList.Id);
                    
                    if (latestList.Call_Outcome__c != 'Paid' && latestList.Call_Outcome__c != 'Deactivated – historical Calling List') {
                        latestList.Days_Overdue__c = daysOverdue;
                        latestList.Collection_Bucket__c = bucket;
                        latestList.Overdue_Amount__c = overdueAmount;
                        latestList.Last_Invoice_Total__c = overdueAmount;
                        latestList.Type__c = isDPPaid ? 'Installment' : 'DP';
                        latestList.Invoice_Due_Month__c = invoiceDueMonthAmount;
                        callingListsToUpsert.put(unit.id,latestList);
                        //callingListToLink = latestList;
                        needNewCallingList = false;
                    } else if (latestList.Last_Invoice_Total__c >= overdueAmount) {
                        needNewCallingList = false;
                    }
                }
                
                if (isFirstOfMonth) {
                    List<Id> availableAgents = queueToUsersMap.get(queueName);
                    if (availableAgents.isEmpty()) {
                        System.debug('No available agents for queue: ' + queueName);
                        continue;
                    }
                    
                    Id selectedAgentId;
                    Integer lowestWorkload = null;
                    system.debug('calling list creation ' +queueName );
                    if(unit.Collection_Agent__c != null) {
                        selectedAgentId =  unit.Collection_Agent__c;
                    }
                    else {
                        for (Id agentId : availableAgents) {
                            Integer currentWorkload = agentWorkloadMap.get(agentId);
                            if (lowestWorkload == null || currentWorkload < lowestWorkload) {
                                lowestWorkload = currentWorkload;
                                selectedAgentId = agentId;
                            }
                        }
                        agentWorkloadMap.put(selectedAgentId, agentWorkloadMap.get(selectedAgentId) + 1);
                        
                    } 
                    
                    
                    
                    
                    
                    System.debug('Selected Agent ID: ' + selectedAgentId);
                    
                    Calling_List__c newList = new Calling_List__c(
                        Customer_Unit__c = unit.Id,
                        Sales_Booking__c = unit.Sales_Booking__c,
                        Account__c = unit.Account__c,
                        Collection_Bucket__c = bucket,
                        RecordTypeId = collectionRecordTypeId,
                        OwnerId = selectedAgentId,
                        Days_Overdue__c = daysOverdue,
                        Type__c = isDPPaid ? 'Installment' : 'DP',
                        Overdue_Amount__c = overdueAmount,
                        Last_Invoice_Total__c = overdueAmount,
                        Invoice_Due_Month__c = invoiceDueMonthAmount
                    );
                    callingListsToUpsert.put(unit.id,newList);
                    //callingListToLink = newList;
                    
                    
                    
                    
                }
                
                /*if (callingListToLink != null && !unit.Invoices__r.isEmpty()) {
for (Invoice__c inv : unit.Invoices__r) {
if (inv.Invoice_Due_Date__c < Date.today()) {
Invoice__c invUpdate = new Invoice__c(
Id = inv.Id,
Calling_List__c = callingListToLink.Id
);
invoicesToUpdate.add(invUpdate);
}
}
*/
            }
            
            System.debug('Calling Lists to Upsert: ' + callingListsToUpsert);
            System.debug('Invoices to Update: ' + invoicesToUpdate);
            
            if (!callingListsToUpsert.isEmpty()) {
                upsert callingListsToUpsert.values();
                for(Customer_unit__c unit:scope){
                    for (Invoice__c inv : unit.Invoices__r) {
                        if (inv.Invoice_Due_Date__c < Date.today() && callingListsToUpsert.containsKey(unit.id)) {
                            Invoice__c invUpdate = new Invoice__c(
                                Id = inv.Id,
                                Calling_List__c = callingListsToUpsert.get(unit.Id).Id
                            );
                            invoicesToUpdate.add(invUpdate);
                        }
                    }
                }
            }
            if (!invoicesToUpdate.isEmpty()) {
                update invoicesToUpdate;
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString());
        }
    }
    
    private String getBucket(Integer daysPastDue) {
        if (daysPastDue <= 15) return '0-15';
        if (daysPastDue <= 30) return '15-30';
        if (daysPastDue <= 60) return '30-60';
        if (daysPastDue <= 90) return '60-90';
        if (daysPastDue <= 120) return '90-120';
        return '120+';
    }
    
    global void finish(Database.BatchableContext BC) {
        System.debug('Batch execution finished.');
    }
    
    global void execute(SchedulableContext sc) {
        Collection_CallingListCreationBatch batchJob = new Collection_CallingListCreationBatch();
        Database.executeBatch(batchJob, 10);
        System.debug(LoggingLevel.INFO, 'Collection_CallingListCreationBatch scheduled job started at: ' + DateTime.now());
    }
}