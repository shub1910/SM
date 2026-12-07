public with sharing class FinanceUtility {
    public static List<String> getRequiredPaymentLineItemIds(Decimal caseAmount, List<Payment_Line_Item__c> paymentLineItems){
        List<String> paymentLineItemIds = new List<String>();
        if(caseAmount == null || caseAmount <= 0 || paymentLineItems == null || paymentLineItems.isEmpty()){
            return paymentLineItemIds;
        }

        Decimal total = 0;

        for(Payment_Line_Item__c pli : paymentLineItems){
            Decimal amt = pli.Due_Amount_Number__c == null ? 0 : pli.Due_Amount_Number__c;
            if(amt <= 0) continue;

            paymentLineItemIds.add((String) pli.Id);
            total += amt;

            if(total >= caseAmount) break;
        }

        return paymentLineItemIds;
    }
}