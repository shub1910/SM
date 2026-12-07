public without sharing class CRMPaymentExtensionController {

    public class InitValues{
        @auraEnabled
        public String status;
        @auraEnabled
        public String message;
        @auraEnabled
        public Case caseInfo;
        @auraEnabled
        public Id bookingId;
        @auraEnabled
        public Id unitId;
        @auraEnabled
        public Decimal penaltyPercent;
        @auraEnabled
        public Id paymentPlanId;
        @auraEnabled
        public List<Payment_Line_Item__c> paymentTerms;
        @auraEnabled
        public List<Map<String, Object>> paymentTermMaps;
        @auraEnabled
        public List<Map<String, Object>> editablePaymentTermMaps;
        @auraEnabled
        public Decimal totalAmount;
        @auraEnabled
        public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperRevisedList;
        @auraEnabled
        public List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperOriginalList;
        @auraEnabled
        public List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsRevisedInstallments;
    }
    
    @AuraEnabled
    public static InitValues getInitValues(Id accountId, Id unitId){
        List<Customer_Unit__c> cunits = [SELECT Id, Sales_Booking__c, Building__c, Building__r.Penalty__c 	FROM Customer_Unit__c WHERE Account__c =:accountId AND Id = :unitId /* Unit_Active__c = 'Yes' */];
        Customer_Unit__c cunit = cunits[0];
        InitValues result = new InitValues();
        result.bookingId = cunit.Sales_Booking__c;
        Id customerUnitId = cunit.Id;
        result.unitId = customerUnitId;
        result.penaltyPercent = cunit.Building__r.Penalty__c;

        List<Payment_Line_Item__c> paymentTerms = [SELECT Id, Aggregated_Payment_Line_Item__c, Due_Amount__c, Due_Type__c, Installment__c, Invoice_Generated__c, Milestone__c, Payment_Date__c, Payment_Milestone_Arabic__c, Percent__c, Selected_Payment_Plan__c, Total_Amount_Incl_VAT__c, Name, Payment_Milestone_Name__c, Milestone__r.Days__c, Selected_Payment_Plan__r.Total_Amount_Inc_VAT__c, Selected_Payment_Plan__r.Customer_Unit__c FROM Payment_Line_Item__c  WHERE Selected_Payment_Plan__r.Customer_Unit__c =: customerUnitId AND Selected_Payment_Plan__r.Is_Active__c = true Order By Payment_Date__c];
        List<Map<String, Object>> allpaymentTermMaps = new List<Map<String, Object>>();
        List<Map<String, Object>> editablePaymentTermMaps = new List<Map<String, Object>>();


        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperRevisedList = CreateEarlySettlementController.getPaymentLineItemsForSelectedPaymentPlans(paymentTerms);
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> wrapperOriginalList = CreateEarlySettlementController.getPaymentLineItemsForSelectedPaymentPlans(paymentTerms);
        List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments> selectedPaymentPlanAndItsRevisedInstallments = new List<createSRForAOPTController.selectedPaymentPlanAndItsInstallments>();

        Map<Id, List<Payment_Line_Item__c>> ppToPts = new Map<Id, List<Payment_Line_Item__c>>();
        for(Payment_Line_Item__c itr : paymentTerms){
            result.paymentPlanId = itr.Selected_Payment_Plan__c != null ? itr.Selected_Payment_Plan__c : result.paymentPlanId;
            if(ppToPts.containsKey(itr.Selected_Payment_Plan__c))
                ppToPts.get(itr.Selected_Payment_Plan__c).add(itr);
            else
                ppToPts.put(itr.Selected_Payment_Plan__c, new List<Payment_Line_Item__c>{itr});
        }

        for(Id ppId : ppToPts.keySet()){
            List<Payment_Line_Item__c> pts = ppToPts.get(ppId);
            createSRForAOPTController.selectedPaymentPlanAndItsInstallments wrapper2 = new createSRForAOPTController.selectedPaymentPlanAndItsInstallments();
            wrapper2.selectedPaymentPlanId = ppId;
            wrapper2.customerUnitId = pts[0].Selected_Payment_Plan__r.Customer_Unit__c;
            wrapper2.scheduledPPLineItems = CreateEarlySettlementController.getPaymentLineItemsForSelectedPaymentPlans(paymentTerms);
            selectedPaymentPlanAndItsRevisedInstallments.add(wrapper2);
        }


        for (Payment_Line_Item__c  itr : paymentTerms) {
            Map<String, Object> paymentTermMap = new Map<String, Object>{
                'id' => itr.Id,
                'name' => itr.Payment_Milestone_Name__c,
                'percent' => (itr.Percent__c != null ? (itr.Percent__c/100) : 0),
                'percentage' => itr.Percent__c,
                'amount' => itr.Total_Amount_Incl_VAT__c,
                'invoicegenerated' => itr.Invoice_Generated__c,
                'paymentdate' => itr.Payment_Date__c
            };

            allpaymentTermMaps.add(paymentTermMap);
            if(itr.Invoice_Generated__c)    paymentTermMap.put('iseditable', false);
            else    paymentTermMap.put('iseditable', true);
            editablePaymentTermMaps.add(paymentTermMap);
            result.totalAmount = itr.Selected_Payment_Plan__r.Total_Amount_Inc_VAT__c;
        }

        result.status = 'success';
        // result.caseInfo = caseObj;
        result.paymentTerms = paymentTerms;
        // result.paymentTermMaps = allpaymentTermMaps;
        // result.editablePaymentTermMaps = editablePaymentTermMaps;
        result.wrapperRevisedList = wrapperRevisedList;
        result.wrapperOriginalList = wrapperOriginalList;
        result.selectedPaymentPlanAndItsRevisedInstallments = selectedPaymentPlanAndItsRevisedInstallments;
        
        return result;
    }

    @AuraEnabled
    public static Map<String, Object> createPaymentPlanItems(String paymentTermsStr, Id caseId, Id bookingId, Id unitId, Id paymentPlanId){
        Map<String, Object> result = new Map<String, Object>();
        List<CreateEarlySettlementController.CompactPaymentTermWrapper> paymentTerms = (List<CreateEarlySettlementController.CompactPaymentTermWrapper>)JSON.deserialize(paymentTermsStr, List<CreateEarlySettlementController.CompactPaymentTermWrapper>.class);
        List<Payment_Line_Item__c> paymentLIToBeInsert = new List<Payment_Line_Item__c>();
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c();
        Map<Id,Customer_Unit__c> unitIdToUnitMap = new Map<Id,Customer_Unit__c>();

        
        for(Customer_Unit__c unit : [SELECT id,Selling_Price_Number__c from Customer_Unit__c where Id = : unitId]){
            unitIdToUnitMap.put(unit.Id , unit);
        }

        try {
            AggregateResult[] unitPaymentPlanAggregateResult = [
                    SELECT Customer_Unit__c, MAX(Version__c) maxUnitPaymentPlanVersion
                    FROM Selected_Payment_Plan__c
                    WHERE Customer_Unit__c = :unitId
                    GROUP BY Customer_Unit__c
            ];

            system.debug('unitPaymentPlanAggregateResult: ' + JSON.serialize(unitPaymentPlanAggregateResult));
            Selected_Payment_Plan__c selectedpplan = [SELECT Id,Payment_Plan__c FROM Selected_Payment_Plan__c WHERE Id = :paymentPlanId LIMIT 1];
            // Optionally, you can process the results to make them more readable
            Map<Id, Decimal> maxVersionByUnit = new Map<Id, Decimal>();
            for (AggregateResult ar : unitPaymentPlanAggregateResult) {
                Id customerUnitId = (Id) ar.get('Customer_Unit__c');
                Decimal maxVersion2 = (Decimal) ar.get('maxUnitPaymentPlanVersion');
                maxVersionByUnit.put(customerUnitId, maxVersion2);
            }

            paymentPlan.Sales_Booking__c = bookingId;
            paymentPlan.Payment_Plan__c = selectedpplan.Payment_Plan__c;
            paymentPlan.Customer_Unit__c = unitId;
            paymentPlan.Version__c = maxVersionByUnit.get(unitId) + 1;
            insert paymentPlan;

            for(CreateEarlySettlementController.CompactPaymentTermWrapper itr : paymentTerms){
                Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                paymentLineItem.Selected_Payment_Plan__c = paymentPlan.Id;
                paymentLineItem.Payment_Date__c = itr.SPDate;
                paymentLineItem.Installment__c = itr.SPName;
                paymentLineItem.Percent__c = itr.SPPercent;
                paymentLineItem.Due_Amount_Number__c = (unitIdToUnitMap.containsKey(paymentPlan.Customer_Unit__c) && unitIdToUnitMap.get(paymentPlan.Customer_Unit__c).Selling_Price_Number__c != null && unitIdToUnitMap.get(paymentPlan.Customer_Unit__c).Selling_Price_Number__c != 0 ) ? (unitIdToUnitMap.get(paymentPlan.Customer_Unit__c).Selling_Price_Number__c * paymentLineItem.Percent__c)/100 : 0;
                paymentLineItem.Milestone__c  = itr.SPPayment_Milestone;
                paymentLineItem.Due_Type__c = (itr.DueType != '' && itr.DueType != null) ? itr.DueType : 'Date Based';
                paymentLineItem.Invoice_Generated__c = (itr.isInvoiceGenerated != null) ? Boolean.valueOf(itr.isInvoiceGenerated) : false;
                paymentLIToBeInsert.add(paymentLineItem);
            }
            
            if(paymentLIToBeInsert != null && !paymentLIToBeInsert.isEmpty())
                insert paymentLIToBeInsert;
            result.put('status', 'success');
            result.put('payload', paymentPlan);
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload', e.getMessage());
        }
        return result;
    }
}