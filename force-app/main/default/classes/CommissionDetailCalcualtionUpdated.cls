/**
 * @author      Vamsi Krishna
 * @date        08-Jul-2026
 * @version     2.0 - eligibility extracted into evaluateEligibility() so the
 *              Retrigger Commission action (CommissionRetriggerAction) can reuse it;
 *              zero-invoice fallback loophole closed.
 */
public class CommissionDetailCalcualtionUpdated {

    // Per-transaction guard: prevents the same Sales Booking from being processed
    // multiple times when cascading trigger fires occur in a single DML transaction
    // (e.g. SalesBookingAPI updating the booking record more than once).
    @TestVisible private static Set<Id> processedBookingIds = new Set<Id>();

    private static final List<String> OQOOD_STATUSES = new List<String>{'Completed', 'Submitted to DLD'};

    public class EligibilityResult {
        public Boolean eligible = false;
        public Boolean isPDC = false;
        public Boolean dpTestPassed = false;
        public Boolean oqoodPassed = false;
        public String failReason;
    }

    public static void processCommissions(List<Sales_Booking__c> salesBookings) {
        // Skip any bookings already handled earlier in this transaction
        List<Sales_Booking__c> unprocessed = new List<Sales_Booking__c>();
        for (Sales_Booking__c sb : salesBookings) {
            if (!processedBookingIds.contains(sb.Id)) {
                processedBookingIds.add(sb.Id);
                unprocessed.add(sb);
            }
        }
        if (unprocessed.isEmpty()) return;

        Map<Id, Sales_Booking__c> salesbookingsMap = new Map<Id, Sales_Booking__c>();
        for (Sales_Booking__c sb : unprocessed) {
            if (sb.Booking_Type__c != 'Resale') {
                salesbookingsMap.put(sb.Id, sb);
            }
        }
        if (salesbookingsMap.isEmpty()) return;

        Map<Id, EligibilityResult> eligibility = evaluateEligibility(salesbookingsMap.keySet());
        Set<Id> eligibleSBforCommission = new Set<Id>();
        Map<Id, Boolean> mapSBtoPDC = new Map<Id, Boolean>();
        for (Id sbId : eligibility.keySet()) {
            if (eligibility.get(sbId).eligible) {
                eligibleSBforCommission.add(sbId);
                mapSBtoPDC.put(sbId, eligibility.get(sbId).isPDC);
            }
        }
        if (eligibleSBforCommission.isEmpty()) return;

        Map<Id, Sales_Booking__c> sbMap = querySalesBookingRelations(eligibleSBforCommission);

        List<CreateCommissionDeatilUpdated.Requests> requestList = new List<CreateCommissionDeatilUpdated.Requests>();
        for (Customer_Unit__c cu : queryCustomerUnits(eligibleSBforCommission)) {
            CreateCommissionDeatilUpdated.Requests request = new CreateCommissionDeatilUpdated.Requests();
            request.salesBookingRec = salesbookingsMap.get(cu.Sales_Booking__c);
            request.customerUnitRec = cu;
            request.isWithPDC = mapSBtoPDC.get(cu.Sales_Booking__c);
            request.salesBookingMap = sbMap;
            requestList.add(request);
        }

        List<Commission_Detail__c> commDetailListToInsert = new List<Commission_Detail__c>();
        if (!requestList.isEmpty()) {
            commDetailListToInsert = CreateCommissionDeatilUpdated.commissionDetailCreation(requestList);
        }
        if (!commDetailListToInsert.isEmpty()) {
            insert commDetailListToInsert;

            List<Sales_Booking__c> salesBookingToUpdate = new List<Sales_Booking__c>();
            Set<Id> sbIds = new Set<Id>();
            for (Commission_Detail__c comDetail : commDetailListToInsert) {
                if (!sbIds.contains(comDetail.Sales_Booking__c)) {
                    salesBookingToUpdate.add(new Sales_Booking__c(Id = comDetail.Sales_Booking__c, Commission_Created__c = true));
                    sbIds.add(comDetail.Sales_Booking__c);
                }
            }
            if (!salesBookingToUpdate.isEmpty()) {
                update salesBookingToUpdate;
            }
        }
    }

    public static Map<Id, EligibilityResult> evaluateEligibility(Set<Id> salesBookingIds) {
        Map<Id, EligibilityResult> results = new Map<Id, EligibilityResult>();
        if (salesBookingIds == null || salesBookingIds.isEmpty()) return results;

        Map<Id, Sales_Booking__c> withPdc = new Map<Id, Sales_Booking__c>();
        Map<Id, Sales_Booking__c> withoutPdc = new Map<Id, Sales_Booking__c>();
        for (Sales_Booking__c sb : [SELECT Id, Selling_Price__c, Oqood_Status__c, Exceptional_Commission_Pricing__c,
                                        (SELECT Id, Sales_Booking__c FROM Receipts__r
                                         WHERE Receipt_Category__c IN ('Installment', 'Token Payment', 'DP')
                                         AND Mode_of_Payment__c = 'Cheque' AND Cheque_Type__c = 'PDC')
                                    FROM Sales_Booking__c WHERE Id IN :salesBookingIds]) {
            EligibilityResult res = new EligibilityResult();
            results.put(sb.Id, res);
            if (sb.Receipts__r.isEmpty()) {
                withoutPdc.put(sb.Id, sb);
            } else {
                res.isPDC = true;
                withPdc.put(sb.Id, sb);
            }
        }

        Map<Id, List<Invoice__c>> sbInvoiceMap = new Map<Id, List<Invoice__c>>();
        for (Invoice__c inv : [SELECT Id, Sales_Booking__c, Invoice_Status__c, Amount_Paid__c, Due_Amount__c,
                                   Payment_Term__r.Installment__c, Payment_Term__r.Percent__c, Payment_Term__c
                               FROM Invoice__c
                               WHERE Sales_Booking__c IN :salesBookingIds AND Invoice_Status__c IN ('Paid', 'Partially Paid')
                               ORDER BY Payment_Term__r.Installment__c ASC]) {
            if (!sbInvoiceMap.containsKey(inv.Sales_Booking__c)) {
                sbInvoiceMap.put(inv.Sales_Booking__c, new List<Invoice__c>());
            }
            sbInvoiceMap.get(inv.Sales_Booking__c).add(inv);
        }

        // Non-PDC: low tier DP term >= 10% / paid >= 10%, fallback 20%. PDC: >= 5% / 5%, fallback 15%.
        evaluateGroup(withoutPdc, sbInvoiceMap, results, 10, 20);
        evaluateGroup(withPdc, sbInvoiceMap, results, 5, 15);
        return results;
    }

    private static void evaluateGroup(Map<Id, Sales_Booking__c> sbGroup, Map<Id, List<Invoice__c>> sbInvoiceMap,
                                      Map<Id, EligibilityResult> results, Decimal lowTierPercent, Decimal lowTierFallback) {
        for (Id sbId : sbGroup.keySet()) {
            EligibilityResult res = results.get(sbId);
            Sales_Booking__c sb = sbGroup.get(sbId);
            Decimal sbSellingPrice = sb.Selling_Price__c;
            Decimal invoiceTotalAmount = 0;
            Boolean dpTestPassed = false;
            Decimal paidPercentToCheck = 0;

            List<Invoice__c> invList = sbInvoiceMap.get(sbId);
            if (invList != null && !invList.isEmpty()) {
                Boolean dpSplit = false;
                Integer dpCount = 0;
                for (Invoice__c inv : invList) {
                    if (inv.Payment_Term__r != null && inv.Payment_Term__r.Installment__c == 'DP') {
                        dpCount++;
                        if (dpCount > 1) { dpSplit = true; break; }
                    }
                }

                if (!dpSplit) {
                    for (Invoice__c inv : invList) {
                        if (inv.Payment_Term__c != null) {
                            if (inv.Payment_Term__r.Installment__c == 'DP' && inv.Payment_Term__r.Percent__c >= 30 && inv.Invoice_Status__c == 'Paid') {
                                paidPercentToCheck = 30;
                                Decimal paidPercent = (inv.Amount_Paid__c / sbSellingPrice) * 100;
                                if (((Math.ceil(paidPercent * 100)) / 100) >= 30) { dpTestPassed = true; break; }
                            } else if (inv.Payment_Term__r.Installment__c == 'DP' && inv.Payment_Term__r.Percent__c >= lowTierPercent && inv.Invoice_Status__c == 'Paid') {
                                paidPercentToCheck = lowTierFallback;
                                Decimal paidPercent = (inv.Amount_Paid__c / sbSellingPrice) * 100;
                                if (((Math.ceil(paidPercent * 100)) / 100) >= lowTierPercent) { dpTestPassed = true; break; }
                            }
                            invoiceTotalAmount = invoiceTotalAmount + inv.Amount_Paid__c;
                        }
                    }
                } else {
                    Decimal paidDPAmount = 0;
                    Decimal dpPaidPercent = 0;
                    for (Invoice__c inv : invList) {
                        if (inv.Payment_Term__c != null) {
                            if (inv.Payment_Term__r.Installment__c == 'DP' && inv.Invoice_Status__c == 'Paid') {
                                paidDPAmount += inv.Amount_Paid__c;
                                dpPaidPercent += inv.Payment_Term__r.Percent__c;

                                Decimal paidPercent = (paidDPAmount / sbSellingPrice) * 100;
                                paidPercent = (Math.ceil(paidPercent * 100)) / 100;

                                if (dpPaidPercent >= 30) {
                                    dpTestPassed = false;
                                    paidPercentToCheck = 30;
                                }
                                if (dpPaidPercent >= lowTierPercent) {
                                    paidPercentToCheck = lowTierFallback;
                                }
                                if (dpPaidPercent >= 30 && paidPercent >= 30) {
                                    dpTestPassed = true;
                                } else if (dpPaidPercent >= lowTierPercent && paidPercent >= lowTierPercent) {
                                    dpTestPassed = true;
                                }
                            }
                            invoiceTotalAmount += inv.Amount_Paid__c;
                        }
                    }
                }
            }

            // paidPercentToCheck > 0 closes the old loophole where a booking with no
            // qualifying paid DP invoice passed via 0 >= 0.
            if (!dpTestPassed && paidPercentToCheck > 0 && invoiceTotalAmount >= ((sbSellingPrice / 100) * paidPercentToCheck)) {
                dpTestPassed = true;
            }

            res.dpTestPassed = dpTestPassed;
            res.oqoodPassed = OQOOD_STATUSES.contains(sb.Oqood_Status__c);
            res.eligible = res.dpTestPassed && res.oqoodPassed;

            if (!res.dpTestPassed) {
                if (paidPercentToCheck == 0) {
                    res.failReason = 'No qualifying paid down-payment invoice found, so commission collection criteria are not met.';
                } else {
                    Decimal paidPct = (sbSellingPrice != null && sbSellingPrice != 0)
                        ? ((invoiceTotalAmount / sbSellingPrice) * 100).setScale(2) : 0;
                    res.failReason = 'Collection threshold not met: paid ' + paidPct + '% of selling price; '
                        + paidPercentToCheck + '% required under the ' + (res.isPDC ? 'PDC' : 'non-PDC') + ' rule.';
                }
            } else if (!res.oqoodPassed) {
                res.failReason = 'Oqood status is "' + sb.Oqood_Status__c + '". It must be Completed or Submitted to DLD.';
            }
        }
    }

    public static Map<Id, Sales_Booking__c> querySalesBookingRelations(Set<Id> salesBookingIds) {
        return new Map<Id, Sales_Booking__c>([SELECT Id, Agency__r.RecordType.DeveloperName, Agency__r.Have_TRN__c, Agency__r.RecordTypeId,
                                                  Deal_Exception_Request__r.Agent_Commission_Percentage__c, Deal_Exception_Request__r.Commission_as_Discount_Percentage__c,
                                                  Chief_Sales_Officer__r.Profile.Name, Sales_Executive_1__r.Department_Division__c,
                                                  Sales_Executive_2__r.Department_Division__c, Sales_Executive_3__r.Department_Division__c
                                              FROM Sales_Booking__c WHERE Id IN :salesBookingIds]);
    }

    public static List<Customer_Unit__c> queryCustomerUnits(Set<Id> salesBookingIds) {
        return [SELECT Id, Sales_Booking__c, Selling_Price_Number__c, Unit_Type__c,
                    (SELECT Id, Plan_With_ROI__c FROM Selected_Payment_Plans__r
                     WHERE Is_Active__c = TRUE AND Payment_Plan__c != null AND Payment_Plan__r.DP_Plan__c = false)
                FROM Customer_Unit__c WHERE Sales_Booking__c IN :salesBookingIds];
    }
}