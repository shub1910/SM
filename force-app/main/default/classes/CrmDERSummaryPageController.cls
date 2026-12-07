public without sharing class CrmDERSummaryPageController {
    
    static Boolean isFGR = false;
    private static Map<Id, Date> percentageDateMap  = new Map<Id, Date>();
    private static Id completionMilestoneId;


    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getDealExceptionRequestSummary(Id dealExceptionRequestId,Boolean forJSON) {
        Map<String, Object> result = new Map<String, Object>();
        if(forJSON == null){ forJSON = false; }

        try {
            // Validate input parameter
            if (dealExceptionRequestId == null) {
                throw new AuraHandledException('Deal Exception Request ID cannot be null');
            }

            // Get current user info
            Id currentUserId = UserInfo.getUserId();
            
            // Query DER with null-safe relationships and payment plan fields
            List<Deal_Exception_Request__c> dealExceptionRequestList = [
                SELECT 
                    Id, 
                    Name, 
                    Account__r.Name,
                    Eligible_Discount__r.Name,
                    Agent_Commission_Percentage__c,
                    Commission_as_Discount_Percentage__c,Agency__r.Name,
                    Furniture_Package__c,Agency__c,Agency__r.recordType.Name,
                    Status__c,Token_Amount_Number__c,
                    Project__r.Anticipated_Handover_Date__c,
                    Project__r.Anticipated_Completion_Date__c,
                    CEO_Approval_Date__c,
                    COO_approval_Date__c,
                    List_of_Units__c,
                    Proof_of_Payment__c,
                    RM_Remarks__c,
                    createdDate,
                    Modified_Payment_Plan_Json__c, is_FGR__c,DP_Split__c,DP_Split_Percentage__c
                FROM Deal_Exception_Request__c
                WHERE Id = :dealExceptionRequestId
                LIMIT 1
            ];
            isFGR = !dealExceptionRequestList.isEmpty() ? dealExceptionRequestList[0].is_FGR__c : false;

            if (dealExceptionRequestList.isEmpty()) {
                throw new AuraHandledException('Deal Exception Request not found');
            }

            Deal_Exception_Request__c dealExceptionRequest = dealExceptionRequestList[0];

            // Query DER Units with null-safe relationships
            List<DER_Units__c> derUnits = [
                SELECT Id, Name, 
                    Inventory__r.Unit_Code__c,  Inventory__r.Unit_Name__c,
                    Inventory__r.Unit_Type__c,
                    Inventory__r.Unit_Price_Number__c, 
                    Inventory__r.Building__c,
                    Inventory__r.Gross_Area__c,
                    Inventory__r.Building__r.Estimated_Completion_Date__c,
                    Inventory__r.Floor__c, 
                    Furniture_Package__r.Name, 
                    Payment_Plan__c, 
                    Payment_Plan__r.Name,
                    Payment_Plan__r.DP_Percentage__c,
                    Furniture_Package__r.Price__c, 
                    Requested_Price__c,
                    Commission_Amount__c, 
                    Commission_Offered_as_Discount__c, 
                    Commission_Payout_Amount__c,
                    Selling_Price__c,
                    Commission_Amount_DB__c, 
                    Commission_Offered_as_Discount_DB__c,
                    Commission_Payout_Amount_DB__c, 
                    FinalAmount_DB__c, List_Price__c,
                    Selling_Price_DB__c,
                    Furniture_Payment_Plan_JSON__c //adarsh 20-11-2025
                FROM DER_Units__c
                WHERE Deal_Exception_Request__c = :dealExceptionRequestId
                ORDER BY Name ASC
            ];

            for (Payment_Milestones__c pm : [SELECT Id FROM Payment_Milestones__c WHERE Milestone_Event__c = 'On Completion' LIMIT 1]) {
                completionMilestoneId = pm.Id;
            }

            // Get original payment plan - check if derUnits is not empty and has Payment_Plan__c
            String paymentPlanId = null;
            String buildingID = null;

            if (!derUnits.isEmpty() && derUnits[0] != null && derUnits[0].Payment_Plan__c != null) {
                paymentPlanId = derUnits[0].Payment_Plan__c;
                buildingID  = derUnits[0].Inventory__r?.Building__c;
            }

            percentageDateMap = PaymentPlanUtil.getContructionMilestones(buildingID);

            List<PaymentPlanModification> originalPaymentPlan = getOriginalPaymentPlan(paymentPlanId,forJSON ,dealExceptionRequest);

            // Parse modified payment plan if exists
            List<PaymentPlanModification> modifiedPaymentPlan = new List<PaymentPlanModification>();
            if (dealExceptionRequest != null && String.isNotBlank(dealExceptionRequest.Modified_Payment_Plan_Json__c)) {
                try {
                    modifiedPaymentPlan = (List<PaymentPlanModification>)JSON.deserialize(
                        dealExceptionRequest.Modified_Payment_Plan_Json__c, 
                        List<PaymentPlanModification>.class
                    );
                    
                    // Additional null check after deserialization
                    if (modifiedPaymentPlan == null) {
                        modifiedPaymentPlan = new List<PaymentPlanModification>();
                    }
                } catch (Exception jsonException) {
                    System.debug('Error parsing Modified Payment Plan JSON: ' + jsonException.getMessage());
                    modifiedPaymentPlan = new List<PaymentPlanModification>();
                }
            }

            // Process milestone information for modified payment plan
            Set<Id> milestoneIds = new Set<Id>();
            if (modifiedPaymentPlan != null) {
                for (PaymentPlanModification itr : modifiedPaymentPlan) {
                    if (itr != null && String.isNotBlank(itr.paymentMilestone)) {
                        try {
                            milestoneIds.add(Id.valueOf(itr.paymentMilestone));
                        } catch (Exception idException) {
                            System.debug('Invalid milestone ID: ' + itr.paymentMilestone);
                        }
                    }
                }
            }

            Map<Id, Payment_Milestones__c> milestoneMap = new Map<Id, Payment_Milestones__c>();
            if (!milestoneIds.isEmpty()) {
                milestoneMap = new Map<Id, Payment_Milestones__c>([
                    SELECT Id, Name,Event_Type__c,Days__c,Months__c, Type__c,Percentage__c, Milestone_Event__c 
                    FROM Payment_Milestones__c 
                    WHERE Id IN :milestoneIds
                ]);
            }

            // Update milestone names in modified payment plan
            if (modifiedPaymentPlan != null) {
                for (PaymentPlanModification itr : modifiedPaymentPlan) {
                    if (itr != null && String.isNotBlank(itr.paymentMilestone)) {
                        try {
                            Id milestoneId = Id.valueOf(itr.paymentMilestone);
                            if (milestoneMap.containsKey(milestoneId) && milestoneMap.get(milestoneId) != null) {
                                Payment_Milestones__c milestone = milestoneMap.get(milestoneId);
                                itr.paymentMilestoneName = milestone.Milestone_Event__c;
                                itr.compltPercent = milestone.Percentage__c;
                                itr.eventType = milestone.Event_Type__c;
                                itr.dates = milestone.Days__c;
                                itr.months = milestone.Months__c;
                                itr.calculateddueDate = getMilestoneDate(itr.eventType, itr.months, itr.dates, itr.paymentMilestone, dealExceptionRequest.createdDate.date());
                            }
                        } catch (Exception idException) {
                            System.debug('Error processing milestone ID: ' + itr.paymentMilestone);
                        }
                    }
                }
            }

            PaymentPlanUtil.sortAndarrange(modifiedPaymentPlan);
            
            // Calculate payment plan summaries
            Map<String, Object> modifiedPaymentPlanSummary = calculatePaymentPlanSummary(modifiedPaymentPlan, false, dealExceptionRequestList);
            Map<String, Object> originalPaymentPlanSummary = calculatePaymentPlanSummary(originalPaymentPlan, !forJSON,dealExceptionRequestList);
            
            // Calculate summary statistics
            Map<String, Decimal> summaryStats = calculateSummaryStats(derUnits);

            // Check if current user is an approver
            Boolean isCurrentUserApprover = false;
            String approverRole = '';
            Id workItemId = null;
            
            if (currentUserId != null) {
                // Query for pending approval processes where the current user is the assigned approver
                List<ProcessInstanceWorkitem> workItems = [
                    SELECT Id, ProcessInstanceId, ActorId, ProcessInstance.TargetObjectId, 
                           ProcessInstance.Status, ProcessInstance.ProcessDefinitionId
                    FROM ProcessInstanceWorkitem 
                    WHERE ActorId = :currentUserId 
                    AND ProcessInstance.TargetObjectId = :dealExceptionRequestId
                    AND ProcessInstance.Status = 'Pending'
                ];
                
                // Get the approval process details if the user is an approver
                if (!workItems.isEmpty() && workItems[0] != null) {
                    isCurrentUserApprover = true;
                    workItemId = workItems[0].Id;
                    
                    // Get the process definition name to determine role
                    if (workItems[0].ProcessInstance != null && workItems[0].ProcessInstance.ProcessDefinitionId != null) {
                        Id processDefinitionId = workItems[0].ProcessInstance.ProcessDefinitionId;
                        List<ProcessDefinition> processDefinitions = [
                            SELECT Id, Name, TableEnumOrId, State
                            FROM ProcessDefinition 
                            WHERE Id = :processDefinitionId
                        ];
                        
                        if (!processDefinitions.isEmpty() && processDefinitions[0] != null && String.isNotBlank(processDefinitions[0].Name)) {
                            String processName = processDefinitions[0].Name.toLowerCase();
                            if (processName.contains('ceo')) {
                                approverRole = 'CEO';
                            } else if (processName.contains('coo')) {
                                approverRole = 'COO';
                            } else {
                                approverRole = 'Approver'; // Generic fallback
                            }
                        }
                    }
                }
            }
            
            // Build result map with null-safe assignments
            result.put('dealExceptionRequest', dealExceptionRequest);
            result.put('derUnits', derUnits != null ? derUnits : new List<DER_Units__c>());
            result.put('summaryStats', summaryStats != null ? summaryStats : new Map<String, Decimal>());
            result.put('originalPaymentPlan', originalPaymentPlan != null ? originalPaymentPlan : new List<PaymentPlanModification>());
            result.put('modifiedPaymentPlan', modifiedPaymentPlan != null ? modifiedPaymentPlan : new List<PaymentPlanModification>());
            result.put('originalPaymentPlanSummary', originalPaymentPlanSummary != null ? originalPaymentPlanSummary : new Map<String, Object>());
            result.put('modifiedPaymentPlanSummary', modifiedPaymentPlanSummary != null ? modifiedPaymentPlanSummary : new Map<String, Object>());
            result.put('isCurrentUserApprover', isCurrentUserApprover);
            result.put('approverRole', approverRole != null ? approverRole : '');
            result.put('workItemId', workItemId);

            return result;

        } catch (Exception e) {
            System.debug('Error in getDealExceptionRequestSummary: ' + e.getMessage() + ' - ' + e.getStackTraceString());
            throw new AuraHandledException('Error retrieving Deal Exception Request data: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getApprovalHistory(Id recordId) {
        try {
            // Validate input parameter
            if (recordId == null) {
                throw new AuraHandledException('Record ID cannot be null');
            }

            Id currentUserId = UserInfo.getUserId();
            
            // Fetch all process instance steps and work items for the record
            List<ProcessInstanceStep> steps = [
                SELECT Id, Comments, StepStatus, Actor.Name, CreatedDate, ActorId
                FROM ProcessInstanceStep
                WHERE ProcessInstance.TargetObjectId = :recordId
            ];

            List<ProcessInstanceWorkitem> workItems = [
                SELECT Id, Actor.Name, ProcessInstance.Status, CreatedDate, ActorId
                FROM ProcessInstanceWorkitem
                WHERE ProcessInstance.TargetObjectId = :recordId
            ];

            List<Map<String, Object>> history = new List<Map<String, Object>>();

            // Process steps for historical records
            if (steps != null) {
                for (ProcessInstanceStep step : steps) {
                    if (step != null) {
                        Map<String, Object> entry = new Map<String, Object>();
                        entry.put('id', step.Id);
                        entry.put('approver', (step.Actor != null ? step.Actor.Name : 'Unknown'));
                        entry.put('status', step.StepStatus != null ? step.StepStatus : '');
                        entry.put('comment', step.Comments != null ? step.Comments : '');
                        entry.put('createdDate', step.CreatedDate);
                        entry.put('isActionable', false); // Steps are historical, not actionable
                        history.add(entry);
                    }
                }
            }

            // Add pending work items for actionable records
            if (workItems != null) {
                for (ProcessInstanceWorkitem item : workItems) {
                    if (item != null) {
                        Map<String, Object> entry = new Map<String, Object>();
                        entry.put('id', item.Id);
                        entry.put('approver', (item.Actor != null ? item.Actor.Name : 'Unknown'));
                        entry.put('status', (item.ProcessInstance != null ? item.ProcessInstance.Status : ''));
                        entry.put('comment', null); // No comments for pending work items
                        entry.put('createdDate', item.CreatedDate);
                        entry.put('isActionable', (currentUserId != null && item.ActorId != null && item.ActorId == currentUserId));
                        history.add(entry);
                    }
                }
            }

            return history;
        } catch (Exception e) {
            System.debug('Error in getApprovalHistory: ' + e.getMessage() + ' - ' + e.getStackTraceString());
            throw new AuraHandledException('Error fetching Approval History: ' + e.getMessage());
        }
    }

    // MS V1 
    @AuraEnabled(cacheable=true)
    public static Boolean isUserInDERQueue() {
        return [ SELECT COUNT() FROM GroupMember  WHERE Group.Type = 'Queue' AND Group.DeveloperName = 'DER_Team_Approval' AND UserOrGroupId = :UserInfo.getUserId()] > 0;
    }

    @AuraEnabled
    public static String processApproval(Id workItemId, String action, String comments, Id recordId, String nextApprover, Deal_Exception_Request__c derReq) {
        try {
            // Validate required parameters
            if (workItemId == null) {
                throw new AuraHandledException('Work Item ID cannot be null');
            }
            if (String.isBlank(action)) {
                throw new AuraHandledException('Action cannot be blank');
            }

            if (recordId != null){
                // Update next approver if provided
                Deal_Exception_Request__c der = new Deal_Exception_Request__c(
                    Id = recordId
                );

                if (String.isNotBlank(nextApprover)) {
                    der.Next_Approver__c = nextApprover;
                }
                // MS V1 
                der.DP_Split__c = derReq.DP_Split__c;
                der.DP_Split_Percentage__c = derReq.DP_Split_Percentage__c;

                try {
                    update der;
                } catch (Exception updateException) {
                    System.debug('Error updating next approver: ' + updateException.getMessage());
                    // Continue with approval process even if next approver update fails
                }
            }
            // Process the approval
            Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
            req.setWorkitemId(workItemId);
            req.setAction(action); // 'Approve' or 'Reject'
            req.setComments(comments != null ? comments : '');

            // Submit the approval request
            Approval.ProcessResult result = Approval.process(req);
            
            if (result != null && result.isSuccess()) {
                return 'Success: ' + action + ' processed successfully.';
            } else {
                String errorMessage = 'Unknown error occurred';
                if (result != null && result.getErrors() != null && !result.getErrors().isEmpty()) {
                    errorMessage = result.getErrors()[0].getMessage();
                }
                return 'Error: Unable to process ' + action + '. ' + errorMessage;
            }
        } catch (Exception e) {
            System.debug('Error in processApproval: ' + e.getMessage() + ' - ' + e.getStackTraceString());
            throw new AuraHandledException('Error processing approval: ' + e.getMessage());
        }
    }

 private static Map<String, Object> calculatePaymentPlanSummary( List<PaymentPlanModification> paymentPlan, Boolean isOriginal,  List<Deal_Exception_Request__c> dealExceptionRequestList
) {

    Date handoverDate;
    Date earliestDueDate;
    Date antCompletionDate;

    setPaymentPlan(paymentPlan,isOriginal);

    if (dealExceptionRequestList != null && !dealExceptionRequestList.isEmpty()) {
        handoverDate = dealExceptionRequestList[0].Project__r.Anticipated_Handover_Date__c;
        antCompletionDate =  dealExceptionRequestList[0].Project__r.Anticipated_Completion_Date__c;
        earliestDueDate = Date.valueOf(dealExceptionRequestList[0].CreatedDate);
    }

    // Default summary values
    Map<String, Object> defaultSummary = new Map<String, Object>{ 
        'downPayment' => 0, 
        'firstYearPercentage' => 0, 
        'secondYearPercentage' => 0, 
        'thirdYearPercentage' => 0, 
        'fourthYearPercentage' => 0, 
        'fifthYearPercentage' => 0, 
        'sixthYearPercentage' => 0, 
        'seventhYearPercentage' => 0,
        'remainningYearPercentage' => 0, 
        'postHandoverPercentage' => 0,
        'preHandoverPercentage' => 0,
        'totalTerms' => 0,
        'isFGR' => isFGR
    };

    if (paymentPlan == null || paymentPlan.isEmpty()) return defaultSummary;

    Decimal downPayment = 0;
    Decimal firstYearPercentage = 0;
    Decimal secondYearPercentage = 0;
    Decimal thirdYearPercentage = 0;    
    Decimal fourthYearPercentage = 0;
    Decimal fifthYearPercentage = 0;
    Decimal sixthYearPercentage = 0;
    Decimal seventhYearPercentage = 0;
    Decimal postHandoverPercentage = 0;
    Decimal preHandoverPercentage = 0;
    Decimal remainningYearPercentage = 0;
    Integer totalTerms = 0;

    Boolean hasDueDate = false;

    for (PaymentPlanModification plan : paymentPlan) {
        if (plan.installment == 'DP' && plan.startDate != null){
           // earliestDueDate = plan.startDate;
        }
        if (plan.dueDate != null) {
        //    hasDueDate = true;
        }
    }

    if (!hasDueDate) {
        // Month-based logic using eventType/months/dates
        for (PaymentPlanModification mod : paymentPlan) {
            if (mod == null) continue;


            Decimal pct = (mod.percentage != null ? mod.percentage : 0);

            // Down payment
            if (String.isNotBlank(mod.installment) && mod.installment == 'DP') {
                downPayment += pct;
                firstYearPercentage += pct;
                preHandoverPercentage += pct;
                continue;
            }

            Date milestoneDate = getMilestoneDate(mod.eventType, mod.months, mod.dates, mod.paymentMilestone, earliestDueDate);

            Boolean isOnCompletion = String.isNotBlank(mod.paymentMilestoneName) && mod.paymentMilestoneName.contains('On Completion');
            
            if (isOnCompletion) {
                postHandoverPercentage += pct;
            } 
            else if (milestoneDate != null && antCompletionDate != null) {
                if (milestoneDate >= antCompletionDate) {
                    postHandoverPercentage += pct;
                } else {
                    preHandoverPercentage += pct;
                }
            }

            {
                Integer yearsFromStart = getYearsFromStart(earliestDueDate, milestoneDate);

                switch on yearsFromStart {
                    when 0 { firstYearPercentage += pct; }
                    when 1 { secondYearPercentage += pct; }
                    when 2 { thirdYearPercentage += pct; }
                    when 3 { fourthYearPercentage += pct; }
                    when 4 { fifthYearPercentage += pct; }
                    when 5 { sixthYearPercentage += pct; }
                    when 6 { seventhYearPercentage += pct; }
                    when else { remainningYearPercentage += pct; }
                }
            }
        }
    } else {
        // Due date-based logic
     for (PaymentPlanModification mod : paymentPlan) {
        if (mod == null || mod.dueDate == null) continue;
        if (!String.isNotBlank(mod.installment) || mod.installment != 'DP') continue;
        
        if (earliestDueDate == null || mod.dueDate < earliestDueDate) {
            earliestDueDate = mod.dueDate;
        }
    }


        for (PaymentPlanModification mod : paymentPlan) {
            if (mod == null) continue;
            Decimal pct = (mod.percentage != null ? mod.percentage : 0);

            if (String.isNotBlank(mod.installment) && mod.installment == 'DP') {
                downPayment += pct;
                 firstYearPercentage += pct;
                 preHandoverPercentage += pct;
                continue;
            }
            
           if (String.isNotBlank(mod.paymentMilestoneName) && mod.paymentMilestoneName.contains('Completion')) {
                postHandoverPercentage += pct;
                continue;
             }
            if (mod.dueDate == null) continue;

            if (mod.dueDate >= antCompletionDate) {
                postHandoverPercentage += pct;
            }
            
            if(mod.dueDate < antCompletionDate){ // Check if milestone is before antCompletionDate
                preHandoverPercentage += pct;
            }

            {
                 Integer yearsFromStart = getYearsFromStart(earliestDueDate,  mod.dueDate);
                 
                switch on yearsFromStart {
                    when 0 { firstYearPercentage += pct; }
                    when 1 { secondYearPercentage += pct; }
                    when 2 { thirdYearPercentage += pct; }
                    when 3 { fourthYearPercentage += pct; }
                    when 4 { fifthYearPercentage += pct; }
                    when 5 { sixthYearPercentage += pct; }
                    when 6 { seventhYearPercentage += pct; }
                    when else { remainningYearPercentage += pct; }
                }
            }
        }
    }

    Decimal conversionFactor = (isOriginal != null && isOriginal) ? 100 : 1;
    totalTerms = calculateTotalTerms(paymentPlan, earliestDueDate);
    return new Map<String, Object>{
        'downPayment' => downPayment / conversionFactor,
        'firstYearPercentage' => firstYearPercentage / conversionFactor,
        'secondYearPercentage' => secondYearPercentage / conversionFactor,
        'thirdYearPercentage' => thirdYearPercentage / conversionFactor,
        'fourthYearPercentage' => fourthYearPercentage / conversionFactor,
        'fifthYearPercentage' => fifthYearPercentage / conversionFactor,
        'sixthYearPercentage' => sixthYearPercentage / conversionFactor,
        'seventhYearPercentage' => seventhYearPercentage / conversionFactor,
        'remainningYearPercentage' => remainningYearPercentage / conversionFactor,
       
        'postHandoverPercentage' => postHandoverPercentage / conversionFactor,
        'handoverDate' => (postHandoverPercentage / conversionFactor) > 0  ? String.valueOf(handoverDate)  : '',
        'preHandoverPercentage' => preHandoverPercentage / conversionFactor,
        'downPaymentDate' => String.valueOf(earliestDueDate),
        'totalTerms' => totalTerms,
        'isFGR' => isFGR
    };
}

// Utility method
private static Date getMilestoneDate(String eventType, Decimal months, Decimal days, String paymentMilestoneId, Date startDate) {
    if (startDate == null) return null;

    if (String.isBlank(eventType)) return startDate;

    if(paymentMilestoneId != null && paymentMilestoneId == completionMilestoneId){
        return getMilestonePercentDate(paymentMilestoneId);
    }
    
    if (eventType == 'Months') {
        Integer m = months != null ? Integer.valueOf(months) : 0;
        return startDate.addMonths(m - 1);
    } else if (eventType == 'Days') {
        Integer d = days != null ? Integer.valueOf(days) : 0;
        return startDate.addDays(d - 1);
    } else if (eventType == 'Percentage') {
        Date milestoneDate = getMilestonePercentDate(paymentMilestoneId);
        return milestoneDate != null ? milestoneDate : startDate;
    } 
    return startDate;
}

private static Date getMilestonePercentDate(String paymentMilestoneId) {
    if (String.isBlank(paymentMilestoneId) || percentageDateMap == null) return null;
    return percentageDateMap.get((Id)paymentMilestoneId);
}

public static Integer getYearsFromStart(Date startDate, Date milestoneDate) {
    if (startDate == null || milestoneDate == null) return 0;

    Integer yearsDiff = milestoneDate.year() - startDate.year();

    // Subtract 1 if milestone is before the anniversary
    if (milestoneDate.month() < startDate.month() ||
        (milestoneDate.month() == startDate.month() && milestoneDate.day() < startDate.day())) {
        yearsDiff -= 1;
    }

    return yearsDiff;
}


    private static Integer calculateTotalTerms(List<PaymentPlanModification> paymentPlan, Date earliestDueDate) {
        if (paymentPlan == null || paymentPlan.isEmpty() || earliestDueDate == null) return 0;

        Date lastMilestoneDate;

        // Find the latest milestone date in the plan
        for (PaymentPlanModification mod : paymentPlan) {
            if (mod == null) continue;

            Date milestoneDate = getMilestoneDate(mod.eventType, mod.months, mod.dates, mod.paymentMilestone, earliestDueDate);

            if (milestoneDate != null) {
                if (lastMilestoneDate == null || milestoneDate > lastMilestoneDate) {
                    lastMilestoneDate = milestoneDate;
                }
            }
        }

        if (lastMilestoneDate == null) return 0;

        // Calculate total months between earliestDueDate and lastMilestoneDate
        Integer totalMonths = (lastMilestoneDate.year() - earliestDueDate.year()) * 12;
        totalMonths += (lastMilestoneDate.month() - earliestDueDate.month());

        // If milestone day is after or equal to earliest day, count as an additional month
        if (lastMilestoneDate.day() >= earliestDueDate.day()) {
            totalMonths += 1;
        }

        return totalMonths;
    }


    public static void setPaymentPlan(List<PaymentPlanModification> paymentPlan,Boolean isOrginal) {
        if (paymentPlan == null || paymentPlan.isEmpty()) return;

        Set<Id> milestoneIds = new Set<Id>();
        for (PaymentPlanModification mod : paymentPlan) {
            if (mod != null && mod.paymentMilestone != null) {
                milestoneIds.add(mod.paymentMilestone);
            }
        }

        if (!milestoneIds.isEmpty()) {
            // Query once and build a map
            Map<Id, Payment_Milestones__c> milestoneMap = new Map<Id, Payment_Milestones__c>(
                [SELECT Id, Months__c ,Event_Type__c,Days__c, Percentage__c
                FROM Payment_Milestones__c 
                WHERE Id IN :milestoneIds]
            );

            // Assign months directly
            for (PaymentPlanModification mod : paymentPlan) {
                if (mod != null && milestoneMap.containsKey(mod.paymentMilestone)) {
                    mod.months = Integer.valueOf(milestoneMap.get(mod.paymentMilestone).Months__c);
                    mod.eventType = String.valueOf(milestoneMap.get(mod.paymentMilestone).Event_Type__c);
                    mod.dates = Integer.valueOf(milestoneMap.get(mod.paymentMilestone).Days__c);
                    mod.compltPercent = milestoneMap.get(mod.paymentMilestone).Percentage__c;
                }
            }
            

        }
    }
         



    private static Map<String, Decimal> calculateSummaryStats(List<DER_Units__c> derUnits) {
        // Initialize default values
        Decimal totalListPrice = 0;
        Decimal totalRequestedPrice = 0;
        Decimal totalFurniturePrice = 0;
        Decimal totalCommission = 0;
        Decimal totalCommissionDiscount = 0;
        Decimal totalFinalPrice = 0;

        if (derUnits != null) {
            for (DER_Units__c unit : derUnits) {
                if (unit == null) continue;
                
                // Safe access to nested relationship fields
                totalListPrice += (unit.Inventory__r != null && unit.Inventory__r.Unit_Price_Number__c != null) ? 
                    unit.Inventory__r.Unit_Price_Number__c : 0;
                    
                totalRequestedPrice += (unit.Requested_Price__c != null) ? 
                    unit.Requested_Price__c : 0;
                    
                totalFurniturePrice += (unit.Furniture_Package__r != null && unit.Furniture_Package__r.Price__c != null) ? 
                    unit.Furniture_Package__r.Price__c : 0;
                    
                // Use _DB__c fields if they have values, otherwise fall back to non-DB fields
                totalCommission += (unit.Commission_Amount_DB__c != null) ? 
                    unit.Commission_Amount_DB__c : 
                    ((unit.Commission_Amount__c != null) ? unit.Commission_Amount__c : 0);
                    
                totalCommissionDiscount += (unit.Commission_Offered_as_Discount_DB__c != null) ? 
                    unit.Commission_Offered_as_Discount_DB__c : 
                    ((unit.Commission_Offered_as_Discount__c != null) ? unit.Commission_Offered_as_Discount__c : 0);
                    
                // For final price, use Selling_Price_DB__c if available, otherwise fall back to Selling_Price__c
                totalFinalPrice += (unit.Selling_Price_DB__c != null) ? 
                    unit.Selling_Price_DB__c :
                    ((unit.Selling_Price__c != null) ? unit.Selling_Price__c : 0);
            }
        }

        Decimal totalDiscount = totalListPrice - totalRequestedPrice;
        Decimal averageDiscount = (totalListPrice != null && totalListPrice > 0) ? 
            (totalDiscount / totalListPrice * 100) : 0;

        return new Map<String, Decimal>{
            'totalListPrice' => totalListPrice,
            'totalRequestedPrice' => totalRequestedPrice,
            'totalFurniturePrice' => totalFurniturePrice,
            'totalCommission' => totalCommission,
            'totalCommissionDiscount' => totalCommissionDiscount,
            'totalFinalPrice' => totalFinalPrice,
            'totalDiscount' => totalDiscount,
            'averageDiscount' => averageDiscount != null ? averageDiscount : 0
        };
    }

    private static List<PaymentPlanModification> getOriginalPaymentPlan(String paymentPlanId,Boolean forJSON ,Deal_Exception_Request__c dealExceptionRequest) {
        List<PaymentPlanModification> modifications = new List<PaymentPlanModification>();
        
        if (String.isBlank(paymentPlanId)) {
            return modifications;
        }
        
        try {
            List<Payment_Schedule__c> schedules = [
                SELECT Id, Installment__c, Due_Type__c, Date__c, Percent__c,createdDate,
                       Payment_Milestone__c, Payment_Milestone__r.Name,Payment_Milestone__r.Days__c,Payment_Milestone__r.Months__c,Payment_Milestone__r.Event_Type__c,
                       Payment_Milestone__r.Type__c, Payment_Milestone__r.Milestone_Event__c,Payment_Milestone__r.Percentage__c
                FROM Payment_Schedule__c 
                WHERE Payment_Plan__c = :paymentPlanId 
                ORDER BY Installment__c ASC
            ];
            
            for (Payment_Schedule__c schedule : schedules) {
                if (schedule == null) continue;
                
                PaymentPlanModification mod = new PaymentPlanModification();
                mod.installment = schedule.Installment__c != null ? schedule.Installment__c : '';
                mod.dueType = schedule.Due_Type__c != null ? schedule.Due_Type__c : '';
                if(forJSON){
                    mod.percentage = (schedule.Percent__c != null) ? schedule.Percent__c : 0;
                }else{
                mod.percentage = (schedule.Percent__c != null) ? schedule.Percent__c * 100 : 0;
                }
                mod.paymentMilestone = schedule.Payment_Milestone__c;
                mod.paymentMilestoneName = (schedule.Payment_Milestone__r != null) ? 
                    schedule.Payment_Milestone__r.Milestone_Event__c : '';
                mod.milestoneType = (schedule.Payment_Milestone__r != null) ? 
                    schedule.Payment_Milestone__r.Type__c : '';
                     mod.eventType = (schedule.Payment_Milestone__r != null) ?schedule.Payment_Milestone__r.Event_Type__c :'';
                      mod.months = (schedule.Payment_Milestone__r != null) ?schedule.Payment_Milestone__r.Months__c : 0;
                       mod.dates = (schedule.Payment_Milestone__r != null) ?schedule.Payment_Milestone__r.Days__c : 0;
                 mod.startDate = (schedule.Installment__c == 'DP') ? (schedule.Date__c != null ? schedule.Date__c : Date.valueOf(schedule.CreatedDate))  : Date.valueOf(schedule.CreatedDate);
                
                 mod.compltPercent = schedule.Payment_Milestone__r.Percentage__c;
                 mod.calculateddueDate = getMilestoneDate(mod.eventType, mod.months, mod.dates, mod.paymentMilestone, dealExceptionRequest.createdDate.date());

                modifications.add(mod);
            }

            PaymentPlanUtil.sortAndarrange(modifications);
            
        } catch (Exception e) {
            System.debug('Error in getOriginalPaymentPlan: ' + e.getMessage());
            // Return empty list if query fails
        }
        
        return modifications;
    }



      @AuraEnabled(cacheable=true)
    public static Map<String, Object> getUnitInfo(Id derUnitId) {
        Map<String, Object> returnMap = new Map<String, Object>();
        Set<Id> paymentPlanIds = new Set<Id>();

        Deal_Exception_Request__c derUnit = [
            SELECT Id,Token_Amount_Number__c,Agent_Commission_Percentage__c,Commission_as_Discount_Percentage__c,Lead__r.Name,Lead__c,Standard_Discount_Percentage__c,
                CreatedBy.Name,Project__c,Project__r.Name,Project__r.Anticipated_Completion_Date__c,Project__r.Anticipated_Handover_Date__c,DP_Split__c,DP_Split_Percentage__c,
                CreatedBy.Catogory__c, CreatedBy.Manager.name,CreatedBy.Manager.Manager.name,FTHB__c,
                (SELECT Inventory__r.Project_Name__c,Inventory__r.Project__r.Name,Inventory__r.Project__r.Anticipated_Completion_Date__c,Requested_Price__c,Inventory__r.Project__r.Anticipated_Handover_Date__c, Payment_Plan__c,Payment_Plan__r.Name ,Unit_Number__c, Unit_Type__c,List_Price__c,Doscount__c,Payment_Plan__r.Building__c
                 FROM DER_Units__r)
            FROM Deal_Exception_Request__c
            WHERE Id = :derUnitId
            LIMIT 1
        ];

        // Collect payment plan IDs
        for (DER_Units__c unit : derUnit.DER_Units__r) {
            if (unit.Payment_Plan__c != null) {
                paymentPlanIds.add(unit.Payment_Plan__c);
            }
        }

        returnMap.put('derUnit', derUnit);

        List<Payment_Schedule__c> paymentSchedules = [
            SELECT Id, Name, Percent__c
            FROM Payment_Schedule__c
            WHERE Payment_Plan__c IN :paymentPlanIds
                AND Installment__c = 'DP' 
        ];
        returnMap.put('paymentSchedules', paymentSchedules);

        List<Eligible_Discount__c> eligibleDiscount = [
            SELECT Id, Name,Total_Discount_Percent__c
            FROM Eligible_Discount__c
            WHERE Payment_Plan__c IN :paymentPlanIds AND recordType.DeveloperName = 'Standard_Discounts'  AND Status__c = 'Active'
        ];

        returnMap.put('eligibleDiscount', eligibleDiscount);
        return returnMap;
    }


    

    public class PaymentPlanModification {
        @AuraEnabled public String installment { get; set; }
        @AuraEnabled public String dueType { get; set; }
        @AuraEnabled public Date dueDate { get; set; }
        @AuraEnabled public Decimal percentage { get; set; }
        @AuraEnabled public String paymentMilestone { get; set; }
        @AuraEnabled public String milestoneType { get; set; }
        @AuraEnabled public Decimal amount { get; set; }
        @AuraEnabled public String milestoneId { get; set; }
        @AuraEnabled public Date startDate { get; set; }
        @AuraEnabled public String paymentMilestoneName { get; set; }
        @AuraEnabled public String eventType { get; set; }
        @AuraEnabled public Decimal months { get; set; }
        @AuraEnabled public Decimal dates { get; set; }
        @AuraEnabled public Decimal compltPercent { get; set; }
        @AuraEnabled public Date calculateddueDate { get; set; }


        
        public PaymentPlanModification() {
            // Initialize with default values to prevent null pointer exceptions
            this.installment = '';
            this.dueType = '';
            this.percentage = 0;
            this.compltPercent = 0;
            this.paymentMilestone = '';
            this.milestoneType = '';
            this.amount = 0;
            this.milestoneId = '';
            this.eventType = '';
            this.months = 0;
            this.dates = 0;
            this.paymentMilestoneName = '';
        }
    }

}