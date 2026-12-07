global class InvoicePenaltyBatch implements Database.Batchable<sObject>, Schedulable {

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new InvoicePenaltyBatch(), 200);
    }
    
    public Date todayDate = Date.Today();
    public Date lpfPolicyDate = Date.valueOf(AppSetting__mdt.getInstance('LPF_Policy_Date').TextValue__c);

    global Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator([
                                            SELECT 
                                                    Id, 
                                                    Name, 
                                                    Invoice_Due_Date__c, 
                                                    BalanceToPay__c, 
                                                    Invoice_Type__c, 
                                                    Invoice_Status__c, 
                                                    Invoice_Category__c,
                                                    Penalty_Amount__c,
                                                    Is_Penalty_Created__c,
                                                    Sales_Booking__r.Project__r.Grace_Period_Count__c,
                                                    Sales_Booking__r.Project__r.Grace_Period_Frequency__c,
                                                    Sales_Booking__r.Project__r.Grace_Period_Count_DP__c,
                                                    Sales_Booking__r.Project__r.Grace_Period_Frequency_DP__c,
                                                    Sales_Booking__r.Project__r.Penalty_Recurrence_Count__c,
                                                    Sales_Booking__r.Project__r.Penalty_Recurrence_Frequency__c,
                                                    Sales_Booking__r.Project__r.Minimum_Balance__c,
                                                    Sales_Booking__r.Project__r.Grace_Period_Penalty__c,
                                                    Sales_Booking__r.Project__r.Recurred_Penalty_After_Grace_Period__c,
                                                    Installment_No__c,
                                                    Next_LPF_Creation_Date__c,
                                                    Customer_Unit__c,
                                                    Sales_Booking__c,
                                                    (SELECT Id, Debit_Memo_Date__c, Penalty_Cycle__c,Debit_Memo_Category__c,Status__c,waived_off__c FROM Debit_Memos__r 
                                                     WHERE Debit_Memo_Type__c like '%Penalty%' 
                                                     AND cancelled__c = false
                                                     ORDER BY Debit_Memo_Date__c DESC)
                                            FROM Invoice__c 
                                            WHERE Invoice_Status__c NOT IN ('Paid', 'Cancelled') 
                                            AND Cancelled__c = FALSE 
                                            AND Reversal_Invoice__c = FALSE
                                            AND Invoice_Category__c = 'Actual' 
                                            AND Sales_Booking__r.Project__r.Is_Eligible_For_Penalty__c = TRUE
                                            AND Sales_Booking__r.Shariah_Compliant_Booking_LPF_Waiver__c != 'Yes'
                                            AND (
                                                (Next_LPF_Creation_Date__c = null AND Invoice_Due_Date__c <= :todayDate)
                                                OR Next_LPF_Creation_Date__c <= :todayDate
                                            )
                                            AND Invoice_Due_Date__c >= :lpfPolicyDate
                                            AND Transaction_Type__r.Oracle_Transaction_Type_Name__c IN ('Payment plan Invoices')
                                            AND Payment_Term__c != NULL
                                            AND Customer_Unit__r.Unit_Active__c = 'Yes'
                                        ]);
    }

    global void execute(Database.BatchableContext BC, List<Invoice__c> invoices) {
        List<Debit_Memo__c> debitMemosToInsert = new List<Debit_Memo__c>();
        List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
 
        
        for (Invoice__c inv : invoices) {
            Map<Date, List<Debit_Memo__c>> debitMemoDateStatusMap = new Map<Date, List<Debit_Memo__c>>();
            if (inv.Sales_Booking__r == null || inv.Sales_Booking__r.Project__r == null) {
                continue;
            }

            Integer outstandingLimit = (Integer) inv.Sales_Booking__r.Project__r.Minimum_Balance__c;
            Decimal gracePenaltyAmount = inv.Sales_Booking__r.Project__r.Grace_Period_Penalty__c;
            Decimal recurringPenaltyAmount = inv.Sales_Booking__r.Project__r.Recurred_Penalty_After_Grace_Period__c;

            // Recurrence frequency: 'Days' or 'Months' (picklist)
            String recurrenceFrequency = inv.Sales_Booking__r.Project__r.Penalty_Recurrence_Frequency__c;
            Boolean recurrenceIsDays = (recurrenceFrequency == 'Days');
            Decimal invoicePenaltyAmt = inv.Penalty_Amount__c != null ? inv.Penalty_Amount__c : 0;

            Integer cycleCount = (Integer) inv.Sales_Booking__r.Project__r.Penalty_Recurrence_Count__c;

            if (outstandingLimit == null || inv.BalanceToPay__c == null || inv.BalanceToPay__c <= outstandingLimit || cycleCount == null) {
                continue;
            }

            if (gracePenaltyAmount == null || recurringPenaltyAmount == null) {
                continue;
            }

            // Get existing debit memos to avoid duplicates
            if (inv.Debit_Memos__r != null && !inv.Debit_Memos__r.isEmpty()) {
                for (Debit_Memo__c dm : inv.Debit_Memos__r) {
                    if (dm.Debit_Memo_Date__c != null) {
                         // Build Map<Date, List<Debit_Memo__c>>
                        if (!debitMemoDateStatusMap.containsKey(dm.Debit_Memo_Date__c)) {
                            debitMemoDateStatusMap.put(dm.Debit_Memo_Date__c, new List<Debit_Memo__c>());
                        }
                        debitMemoDateStatusMap.get(dm.Debit_Memo_Date__c).add(dm);
                    }
                }
            }

            // -------------------------------
            // Grace Period Logic
            // -------------------------------
            Integer graceValue = getGraceValue(inv);
            String graceType = getGraceType(inv);

            if (graceType == null) graceType = 'Days';
            if (graceValue == null || graceValue <= 0) continue;

            Date firstLPFDate = (graceType == 'Months')
                ? inv.Invoice_Due_Date__c.addMonths(graceValue) 
                : inv.Invoice_Due_Date__c.addDays(graceValue);

            // -------------------------------
            // Before Grace Ends
            // -------------------------------
            if (todayDate < firstLPFDate) {
                inv.Next_LPF_Creation_Date__c = firstLPFDate; 
                invoicesToUpdate.add(inv);
                continue;
            }

            // -------------------------------
            // Calculate All Cycles from Grace Period to Today
            // -------------------------------
            Date baseDate = (graceType == 'Months')
                    ? firstLPFDate
                    : (graceValue < 30 ? inv.Invoice_Due_Date__c : firstLPFDate);
            Integer totalCyclesPassed;

            if (recurrenceIsDays) {
                // --- Days-based recurrence ---
                Integer daysBetween = baseDate.daysBetween(todayDate);
                totalCyclesPassed = daysBetween / cycleCount;

                if (todayDate < baseDate.addDays(totalCyclesPassed * cycleCount) && totalCyclesPassed > 0) {
                    totalCyclesPassed--;
                }

            } else {
                // --- Months-based recurrence ---
                Integer monthsBetween = baseDate.monthsBetween(todayDate);
                totalCyclesPassed = monthsBetween / cycleCount;

                if (todayDate < baseDate.addMonths(totalCyclesPassed * cycleCount) && totalCyclesPassed > 0) {
                    totalCyclesPassed--;
                }
            }

            Integer startCycle = 0;
            // Create debit memos for all cycles from startCycle to totalCyclesPassed
            for (Integer cycle = startCycle; cycle <= totalCyclesPassed; cycle++) {
                Date cycleDate;
                Decimal penaltyAmountForCycle;
                String penaltyCycleType;
                system.debug('cycle >>'+cycle );
                if (recurrenceIsDays) {
                    cycleDate = baseDate.addDays(cycle * cycleCount);
                } else {
                    cycleDate = baseDate.addMonths(cycle * cycleCount);
                }
                if (cycle == 0) {
                    penaltyAmountForCycle = gracePenaltyAmount;
                    penaltyCycleType = 'Grace';
                    cycleDate = firstLPFDate;
                } else {
                    penaltyAmountForCycle = recurringPenaltyAmount;
                    penaltyCycleType = 'Recurring';
                }
                system.debug('cycleDate>>'+cycleDate );
                // Check if debit memo already exists for this date
                if (debitMemoDateStatusMap.containsKey(cycleDate)) {
                    List<Debit_Memo__c> debitMemosForDate = debitMemoDateStatusMap.get(cycleDate);
                    system.debug('debitMemoDateStatusMap>>'+debitMemosForDate );
                    // Check if any debit memo in the list should prevent creation
                    Boolean shouldSkip = false;
                    for (Debit_Memo__c existingDM : debitMemosForDate) {
                        // Skip if: (Proforma AND not waived off) OR (Actual)
                        if ((existingDM.Debit_Memo_Category__c == 'Proforma' && existingDM.waived_off__c == false) || 
                            (existingDM.Debit_Memo_Category__c == 'Actual')) {
                            shouldSkip = true;
                            break;
                        }
                    }
                     system.debug('shouldSkip>>'+shouldSkip);
                    if (shouldSkip) {
                        continue;
                    }
                }
                Debit_Memo__c dm = new Debit_Memo__c(
                    Transaction_Type__c = 'Penalty',
                    Invoice__c = inv.Id,
                    Batch_Comment__c = 'Penalty On Late Payment',
                    Debit_Memo_Type__c = 'Penalty On Late Payment',
                    Customer_Unit__c = inv.Customer_Unit__c,
                    Sales_Booking__c = inv.Sales_Booking__c,
                    Debit_Memo_Date__c = cycleDate,
                    Debit_Memo_Category__c = 'Proforma',
                    Penalty_Cycle__c = penaltyCycleType,
                    Debit_Amount_Number__c = penaltyAmountForCycle
                );

                debitMemosToInsert.add(dm);
                invoicePenaltyAmt += penaltyAmountForCycle;
            }

            // Calculate next LPF creation date
            Date nextLPFDate;
            if (recurrenceIsDays) {
                nextLPFDate = baseDate.addDays((totalCyclesPassed + 1) * cycleCount);
            } else {
                nextLPFDate = baseDate.addMonths((totalCyclesPassed + 1) * cycleCount);
            }

            // Update invoice
            inv.Next_LPF_Creation_Date__c = nextLPFDate;
            inv.Penalty_Amount__c = invoicePenaltyAmt;
            if (!inv.Is_Penalty_Created__c) {
                inv.Is_Penalty_Created__c = true;
            }
            invoicesToUpdate.add(inv);
        }

        if (!debitMemosToInsert.isEmpty()) {
            insert debitMemosToInsert;
        }

        if (!invoicesToUpdate.isEmpty()) {
            update invoicesToUpdate;
        }
    }

    global void finish(Database.BatchableContext BC) {
    }

    private static Integer getGraceValue(Invoice__c inv) {
        return (inv.Installment_No__c == 'DP')
            ? (Integer) inv.Sales_Booking__r.Project__r.Grace_Period_Count_DP__c
            : (Integer) inv.Sales_Booking__r.Project__r.Grace_Period_Count__c;
    }

    private static String getGraceType(Invoice__c inv) {
        return (inv.Installment_No__c == 'DP')
            ? inv.Sales_Booking__r.Project__r.Grace_Period_Frequency_DP__c
            : inv.Sales_Booking__r.Project__r.Grace_Period_Frequency__c;
    }
}