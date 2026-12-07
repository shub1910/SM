public class CommissionDateHelper {
    
    public static final String FEE_TYPE_DP             = 'DP';
    public static final String FEE_TYPE_REGISTRATION   = 'Registration Fees';
    public static final String FEE_TYPE_ADMINISTRATION = 'Administration Fees';
    public static final String STATUS_PAID             = 'Paid';
    public static final String MILESTONE_IMMEDIATE     = 'Immediate';
    
    public static final String ITEM_TYPE_ADMIN         = 'Admin fee Invoice';
    public static final String ITEM_TYPE_REGISTRATION  = 'Registration Fees';
    public static final String ITEM_TYPE_OQOOD         = 'Oqood Invoice';
    public static final String ITEM_TYPE_PAYMENT_PLAN  = 'Payment plan Invoices';
    static final Integer paidDateThresholdAmount = Integer.valueOf(AppSetting__mdt.getInstance('PaidDateAmountThreshold').TextValue__c);
    public static Map<Id, Date> getDPPaidDates(Set<Id> customerUnitIds) {
        
        Map<Id, Date> result = new Map<Id, Date>();
        if (customerUnitIds == null || customerUnitIds.isEmpty()) {
            return result;
        } 
        
        // 1. Only units whose DP paid date has not been set yet
        Set<Id> eligibleUnitIds = new Set<Id>();
        for (Customer_Unit__c cu : [SELECT Id
                                    FROM Customer_Unit__c
                                    WHERE Id IN :customerUnitIds
                                    AND DP_Paid_Date_Commission__c = null
                                    WITH SYSTEM_MODE]) {
                                        eligibleUnitIds.add(cu.Id);
                                    }
        if (eligibleUnitIds.isEmpty()) {
            return result;
        }
        
        // 2. Latest invoice per fee type for each unit
        List<String> feeItemTypes = new List<String>{ ITEM_TYPE_ADMIN, ITEM_TYPE_REGISTRATION, ITEM_TYPE_OQOOD, ITEM_TYPE_PAYMENT_PLAN };
        Map<Id, Map<String, Invoice__c>> unitInvoices = new Map<Id, Map<String, Invoice__c>>();
        List<Invoice__c> invoices = [SELECT Id, Customer_Unit__c, Invoice_Description__c, Invoice_Item_type__c,
                                     Invoice_Status__c, CreatedDate, Payment_Term__r.Payment_Milestone_Name__c
                                     FROM Invoice__c
                                     WHERE Customer_Unit__c IN :eligibleUnitIds
                                     AND Cancelled__c = false
                                     AND Invoice_Item_type__c IN :feeItemTypes
                                     WITH SYSTEM_MODE
                                     ORDER BY CreatedDate ASC];
        for (Invoice__c inv : invoices) {
                                   
                                   // Returns null for invoices that do not count (including non-Immediate DP)
                                   String feeType = getFeeType(inv);
                                   if (feeType == null) {
                                       continue;
                                   }
                                   
                                   Map<String, Invoice__c> byType = unitInvoices.get(inv.Customer_Unit__c);
                                   if (byType == null) {
                                       byType = new Map<String, Invoice__c>();
                                       unitInvoices.put(inv.Customer_Unit__c, byType);
                                   }
                                   
                                   if (!byType.containsKey(feeType)) {
                                       byType.put(feeType, inv);
                                   }
                               }
        
        Map<Id, Set<Id>> unitToInvoiceIds = new Map<Id, Set<Id>>();
        Set<Id> allInvoiceIds = new Set<Id>();
        
        for (Id unitId : unitInvoices.keySet()) {
            Map<String, Invoice__c> byType = unitInvoices.get(unitId);
            
            Invoice__c dp  = byType.get(FEE_TYPE_DP);
            Invoice__c reg = byType.get(FEE_TYPE_REGISTRATION);
            Invoice__c adm = byType.get(FEE_TYPE_ADMINISTRATION);
            
            if (dp == null || reg == null || adm == null) continue;
            if (dp.Invoice_Status__c != STATUS_PAID || reg.Invoice_Status__c != STATUS_PAID || adm.Invoice_Status__c != STATUS_PAID) continue;
            
            unitToInvoiceIds.put(unitId, new Set<Id>{ dp.Id, reg.Id, adm.Id });
            allInvoiceIds.add(dp.Id);
            allInvoiceIds.add(reg.Id);
            allInvoiceIds.add(adm.Id);
        }
        if (allInvoiceIds.isEmpty()) {
            return result;
        }
        
        Map<Id, Date> invoiceLatestValueDate = new Map<Id, Date>();
        Integer amountThreshold = paidDateThresholdAmount;
        List<AggregateResult> paidDates = [SELECT Invoice_Item__r.Invoice__c invId, MAX(Value_Date__c) maxDate
                                           FROM Transaction__c
                                           WHERE Invoice_Item__r.Invoice__c IN :allInvoiceIds
                                           AND Value_Date__c != null
                                           AND Amount_Number__c >= 0
                                           AND isUnapplied__c = FALSE
                                           AND Amount_Number__c > :amountThreshold
                                           WITH SYSTEM_MODE
                                           GROUP BY Invoice_Item__r.Invoice__c];
        for (AggregateResult ar : paidDates) {
                                       invoiceLatestValueDate.put((Id) ar.get('invId'), (Date) ar.get('maxDate'));
                                   }
        
        for (Id unitId : unitToInvoiceIds.keySet()) {
            Date latest;
            for (Id invId : unitToInvoiceIds.get(unitId)) {
                Date d = invoiceLatestValueDate.get(invId);
                if (d != null && (latest == null || d > latest)) {
                    latest = d;
                }
            }
            if (latest != null) {
                result.put(unitId, latest);
            }
        }
        return result;
    }
    
    private static String getFeeType(Invoice__c inv) {
        if (inv == null) {
            return null;
        }
        
        if (inv.Invoice_Item_type__c == ITEM_TYPE_ADMIN) {
            return FEE_TYPE_ADMINISTRATION;
        }
        
        if (inv.Invoice_Item_type__c == ITEM_TYPE_REGISTRATION
            || inv.Invoice_Item_type__c == ITEM_TYPE_OQOOD) {
                return FEE_TYPE_REGISTRATION;
            }
        
        if (inv.Invoice_Item_type__c == ITEM_TYPE_PAYMENT_PLAN
            && inv.Invoice_Description__c == FEE_TYPE_DP) {
                //return isImmediateMilestone(inv) ? FEE_TYPE_DP : null;
                return FEE_TYPE_DP;
            }
        
        return null;
    }
    
    private static Boolean isImmediateMilestone(Invoice__c inv) {
        return inv.Payment_Term__r != null
            && inv.Payment_Term__r.Payment_Milestone_Name__c == MILESTONE_IMMEDIATE;
    }
    
}