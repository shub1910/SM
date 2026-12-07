public without sharing class PaymentPlanUtil {

    public static Map<Id, Map<Id, Date>> getContructionMilestones(Set<Id> buildingIds) {
        if (buildingIds == null || buildingIds.isEmpty())
            return new Map<Id, Map<Id, Date>>();

        Map<Id, Map<Id, Date>> result = new Map<Id, Map<Id, Date>>();

        Id completionMilestoneId;
        for (Payment_Milestones__c pm : [SELECT Id FROM Payment_Milestones__c WHERE Milestone_Event__c = 'On Completion' LIMIT 1]) {
            completionMilestoneId = pm.Id;
        }
    
        Map<Id, Date> buildingCompletionDates = new Map<Id, Date>();
        for (Building__c b : [SELECT Id, Project__r.Anticipated_Completion_Date__c FROM Building__c WHERE Id IN :buildingIds]) {
            if (b.Project__r.Anticipated_Completion_Date__c != null)
                buildingCompletionDates.put(b.Id, b.Project__r.Anticipated_Completion_Date__c);
        }

        if (completionMilestoneId != null) {
            for (Id buildingId : buildingCompletionDates.keySet()) {
                if (!result.containsKey(buildingId))
                    result.put(buildingId, new Map<Id, Date>());
    
                result.get(buildingId).put(completionMilestoneId, buildingCompletionDates.get(buildingId));
            }
        }

        for (Const_Milestones__c cm : [
            SELECT Building__c, Forecast_Completion_Date__c, Actual_Completion_Date__c, Payment_Milestone__c
            FROM Const_Milestones__c
            WHERE Building__c IN :buildingIds
        ]) {
            if (cm.Building__c == null || cm.Payment_Milestone__c == null)
                continue;

            Date finalDate = cm.Actual_Completion_Date__c != null ? cm.Actual_Completion_Date__c : cm.Forecast_Completion_Date__c;

            if (finalDate == null)
                continue;

            if (!result.containsKey(cm.Building__c))
                result.put(cm.Building__c, new Map<Id, Date>());

            result.get(cm.Building__c).put(cm.Payment_Milestone__c, finalDate);
        }

        return result;
    }

    public static Map<Id, Date> getContructionMilestones(String buildingId) {
        if (String.isBlank(buildingId))
            return new Map<Id, Date>();
        try {
            Id bId = (Id) buildingId;
            Map<Id, Map<Id, Date>> fullResult = getContructionMilestones(new Set<Id>{ bId });
            return fullResult.containsKey(bId) ? fullResult.get(bId) : new Map<Id, Date>();
        } catch (Exception e) {
            return new Map<Id, Date>();
        }
    }

    private static Boolean isDP(String installment) {
        return installment == 'DP';
    }

    private static Boolean isOnCompletion(String milestoneName) {
        return milestoneName == 'On Completion';
    }

    private static String generateInstallment(Integer num) {
        return 'I' + String.valueOf(num).leftPad(4, '0');
    }

    public static Integer compareByDateAndDP(Date aDate, String aInstallment, Date bDate, String bInstallment) {
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        if (aDate < bDate) return -1;
        if (aDate > bDate) return 1;

        Boolean isADP = isDP(aInstallment);
        Boolean isBDP = isDP(bInstallment);
        if (isADP && !isBDP) return -1;
        if (!isADP && isBDP) return 1;
        return 0;
    }

    public static void sortAndarrange(List<Payment_Line_Item__c> items) {
        items.sort(new PaymentLineItemComparator());
        arrangePaymentLineItems(items);
    }

    public static void sortAndarrange(List<CreateDERController.PaymentPlanModification> items) {
        items.sort(new PaymentPlanModificationComparator());
        arrangePaymentLineItems(items);
    }

    public static void sortAndarrange(List<CrmDERSummaryPageController.PaymentPlanModification> items) {
        items.sort(new PaymentPlanDerModificationComparator());
        arrangePaymentLineItems(items);
    }

    public static void sortAndarrange(
        List<InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper> items,
        Map<Id, String> milestoneMap
    ) {
        items.sort(new PaymentPlanWrapperComparator());
        arrangePaymentLineItems(items, milestoneMap);
    }

    private static void arrangePaymentLineItems(List<Payment_Line_Item__c> items) {
        Integer num = 1;
        for (Payment_Line_Item__c item : items) {
            if (!isDP(item.Installment__c) )
                item.Installment__c = generateInstallment(num++);
        }
    }

    private static void arrangePaymentLineItems(List<CreateDERController.PaymentPlanModification> items) {
        Integer num = 1;
        for (CreateDERController.PaymentPlanModification item : items) {
            if (!isDP(item.installment))
                item.installment = generateInstallment(num++);
        }
    }

    private static void arrangePaymentLineItems(List<CrmDERSummaryPageController.PaymentPlanModification> items) {
        Integer num = 1;
        for (CrmDERSummaryPageController.PaymentPlanModification item : items) {
            if (!isDP(item.installment) )
                item.installment = generateInstallment(num++);
        }
    }

    private static void arrangePaymentLineItems(List<InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper> items, Map<Id, String> milestoneMap) {
        Integer num = 1;
        for (InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper item : items) {
            String milestoneName = milestoneMap != null ? milestoneMap.get(item.SPPayment_Milestone) : null;
            if (!isDP(item.SPName) )
                item.SPName = generateInstallment(num++);
        }
    }

    public class PaymentLineItemComparator implements Comparator<Payment_Line_Item__c> {
        public Integer compare(Payment_Line_Item__c a, Payment_Line_Item__c b) {
            return compareByDateAndDP(a.Payment_Date__c, a.Installment__c, b.Payment_Date__c, b.Installment__c);
        }
    }

    public class PaymentPlanModificationComparator implements Comparator<CreateDERController.PaymentPlanModification> {
        public Integer compare(CreateDERController.PaymentPlanModification a, CreateDERController.PaymentPlanModification b) {
            return compareByDateAndDP(a.dueDate, a.installment, b.dueDate, b.installment);
        }
    }

    public class PaymentPlanDerModificationComparator implements Comparator<CrmDERSummaryPageController.PaymentPlanModification> {
        public Integer compare(CrmDERSummaryPageController.PaymentPlanModification a, CrmDERSummaryPageController.PaymentPlanModification b) {
            return compareByDateAndDP(a.calculateddueDate, a.installment, b.calculateddueDate, b.installment);
        }
    }

    public class PaymentPlanWrapperComparator implements Comparator<InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper> {
        public Integer compare(InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper a, InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper b) {
            return compareByDateAndDP(a.SPDate, a.SPName, b.SPDate, b.SPName);
        }
    }

    public static Date getDateFromMonth(Decimal months) {
        return (months == null || months == 0)
            ? System.today()
            : System.today().addMonths(months.intValue());
    }
}