public class GenerateEligibleInvoices {	

    @InvocableMethod(label='Generate Eligible Invoices' description='Generates eligible invoices for the provided Customer Unit')
    public static void generateEligibleInvoices(List<Request> requests) {
		Map<Id, Case> customerUnitToCaseMap = new Map<Id, Case>();
        for (Request req: requests) {
            if (req.cse.Existing_Customer_Unit__c != null) {
                customerUnitToCaseMap.put(req.cse.Existing_Customer_Unit__c, req.cse);
            }
        }
        
        generateServiceAndHandoverInvoices(customerUnitToCaseMap);
		generateFutureInstallments(customerUnitToCaseMap);
    }
    
    private static void generateServiceAndHandoverInvoices(Map<Id, Case> customerUnitToCaseMap) {
        if (customerUnitToCaseMap.keySet().isEmpty()) {
            return;
        }
        
        Set<Id> customerUnitIds = customerUnitToCaseMap.keySet();        
        List<Customer_Unit_Other_Charges__c> otherCharges = [SELECT Id, Customer_Unit__c, Charges_Name__c FROM Customer_Unit_Other_Charges__c WHERE Customer_Unit__c IN :customerUnitIds AND Charges_Name__c IN ('Service Charges', 'Hand Over Invoice')];
        
        Set<Id> otherChargeIds = new Set<Id>();
        for (Customer_Unit_Other_Charges__c ocu : otherCharges) {
            otherChargeIds.add(ocu.Id);
        }
        
        /*Set<Id> invoicedOtherChargeIds = new Set<Id>();
        if (!otherChargeIds.isEmpty()) {
            for (Invoice__c inv : [SELECT Additional_Charges__c FROM Invoice__c WHERE Additional_Charges__c IN :otherChargeIds]) {
                if(inv.Additional_Charges__c != null) {
                    invoicedOtherChargeIds.add(inv.Additional_Charges__c);
                }
            }
        }*/
        List<CreateInvoiceController.OtherChargeWrapper> owList = new List<CreateInvoiceController.OtherChargeWrapper>();
        for (Customer_Unit_Other_Charges__c ocu : otherCharges) {
            /*if (invoicedOtherChargeIds.contains(ocu.Id)) {
                continue;
            }*/
            
            CreateInvoiceController.OtherChargeWrapper ow = new CreateInvoiceController.OtherChargeWrapper();
            ow.customerUnitId = ocu.Customer_Unit__c;
            ow.chargeType = ocu.Charges_Name__c;
            ow.category = 'Actual';
            ow.description = ocu.Charges_Name__c;
            ow.caseId = customerUnitToCaseMap.get(ocu.Customer_Unit__c).Id;
            owList.add(ow);
        }
        
        if (!owList.isEmpty()) {
            System.debug('Hi');
            CreateInvoiceController.Result res = CreateInvoiceController.invoiceCreationForOtherCharges(owList);
            /*
            List<Invoice__c> invoiceToUpdate = new List<Invoice__c>();
            for (Invoice__c inv : [SELECT Id, Customer_Unit__c FROM Invoice__c WHERE Id IN :res.insertedInvoiceIdsSet]) {
                Case c = customerUnitToCaseMap.get(inv.Customer_Unit__c);
        
                if (c != null) {
                    invoiceToUpdate.add(new Invoice__c(Id = inv.Id, Case__c = c.Id));
                }
            }
            
            if(!invoiceToUpdate.isEmpty()) {
                update invoiceToUpdate;
            }*/
        }
    }

    private static void generateFutureInstallments(Map<Id, Case> customerUnitToCaseMap) {
        if (customerUnitToCaseMap.keySet().isEmpty()) {
            return;
        }
        
        Set<Id> customerUnitIds = customerUnitToCaseMap.keySet();
        Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c>([SELECT Id, Paid_Amount_Installment__c, Selling_Price_Inclusive_VAT__c, Project__c, Project__r.Handover_Eligibility_Percent__c
            																			FROM Customer_Unit__c WHERE Id IN :customerUnitIds]);
    
        Map<Id, Decimal> customerUnitVsPaidAmountMap = getCustomerUnitVsPaidAmount(customerUnitMap.keySet());
        Map<Id, Decimal> cuIdVsLeftAmountMap = new Map<Id, Decimal>();
    
        for (Customer_Unit__c customerUnit : customerUnitMap.values()) {
            Decimal paidAmount = customerUnitVsPaidAmountMap.get(customerUnit.Id) != null ? customerUnitVsPaidAmountMap.get(customerUnit.Id) : 0;
            Decimal sellingPrice = customerUnit.Selling_Price_Inclusive_VAT__c != null ? customerUnit.Selling_Price_Inclusive_VAT__c : 0;
            Decimal thresholdPercent = (customerUnit.Project__r != null && customerUnit.Project__r.Handover_Eligibility_Percent__c != null) ? customerUnit.Project__r.Handover_Eligibility_Percent__c : 0;
            
            Decimal thresholdAmount = (sellingPrice * thresholdPercent) / 100;
    
            if (paidAmount < thresholdAmount) {
                cuIdVsLeftAmountMap.put(customerUnit.Id, thresholdAmount - paidAmount);
            }
        }
    
        generateFutureInstallmentInvoices(cuIdVsLeftAmountMap, customerUnitToCaseMap);
    }
    
    public static void generateFutureInstallmentInvoices(Map<Id, Decimal> cuIdVsLeftAmountMap, Map<Id, Case> customerUnitToCaseMap) {
        if(cuIdVsLeftAmountMap.isEmpty()) {
            return ;
        }
        List<String> paymentLineItemIds = new List<String>();
		Map<Id, List<Payment_Line_Item__c>> cuToPLIs = new Map<Id, List<Payment_Line_Item__c>>();
        Map<Id, String> pliIdVsCaseIdMap = new Map<Id, String>();
        
        for(Payment_Line_Item__c pli : [
            SELECT Id, Due_Amount_Number__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Customer_Unit__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :cuIdVsLeftAmountMap.keySet()
            AND Invoice_Generated__c = false
            AND Selected_Payment_Plan__r.FGR_Payment_Plan__c = false
            AND Selected_Payment_Plan__r.Is_Furniture_Package__c = false
            AND Selected_Payment_Plan__r.Payment_Plan__r.Name != 'DLD Payment Plan'
        ]) {
            Id cuId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            if (!cuToPLIs.containsKey(cuId)) {
                cuToPLIs.put(cuId, new List<Payment_Line_Item__c>());
            }
        
            cuToPLIs.get(cuId).add(pli);

        }
        
        for (Id cuId : cuIdVsLeftAmountMap.keySet()) {
            List<Payment_Line_Item__c> plis = cuToPLIs.get(cuId);
            if (plis == null) {
                continue;
            }
        
            List<String> requiredPliIds = FinanceUtility.getRequiredPaymentLineItemIds(cuIdVsLeftAmountMap.get(cuId), plis);
            paymentLineItemIds.addAll(requiredPliIds);
        
            Case c = customerUnitToCaseMap.get(cuId);
            if (c != null) {
                for (String pliId : requiredPliIds) {
                    pliIdVsCaseIdMap.put((Id)pliId, c.Id);
                }
            }
        }
    
        if(!paymentLineItemIds.isEmpty()) { 
            CreateInvoiceController.byPassQuery = true;
            System.debug('Hi');
            Map<id,id> result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(paymentLineItemIds, true, null, pliIdVsCaseIdMap);
            System.debug('Hey '+result);
            
            /*Map<Id, Id> paymentLineItemToCaseMap = new Map<Id, Id>();
            List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
            for (Payment_Line_Item__c pli : [SELECT Id, Selected_Payment_Plan__r.Customer_Unit__c FROM Payment_Line_Item__c WHERE Id IN :result.keySet()
            ]) {
                Case c = customerUnitToCaseMap.get(pli.Selected_Payment_Plan__r.Customer_Unit__c);
                if (c != null) {
                    Invoice__c inv = new Invoice__c(Id = result.get(pli.Id), Case__c = c.Id);
                    invoicesToUpdate.add(inv);
                }
            }
            
            if(!invoicesToUpdate.isEmpty()) {
                update invoicesToUpdate;
            }
            
            System.debug(paymentLineItemToCaseMap);*/

        }
    }
    
    public static Map<Id, Decimal> getCustomerUnitVsPaidAmount(Set<Id> customerUnitIdSet) {
        if(customerUnitIdSet == null || customerUnitIdSet.isEmpty()) {
            return null;
        }
        
        Map<Id, Decimal> customerUnitVsPaidAmountMap = new Map<Id, Decimal>();
        for(Payment_Line_Item__c pli : [
            SELECT Id, Final_Amount__c, Selected_Payment_Plan__r.Customer_Unit__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :customerUnitIdSet
            AND Invoice_Generated__c = true
            AND Selected_Payment_Plan__r.FGR_Payment_Plan__c = false
            AND Selected_Payment_Plan__r.Is_Furniture_Package__c = false
            AND Selected_Payment_Plan__r.Payment_Plan__r.Name != 'DLD Payment Plan'
        ]) {
            Id customerUnitId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            Decimal total = customerUnitVsPaidAmountMap.containsKey(customerUnitId) ? customerUnitVsPaidAmountMap.get(customerUnitId) : 0;
            
            customerUnitVsPaidAmountMap.put(customerUnitId, total + (pli.Final_Amount__c == null ? 0 : pli.Final_Amount__c));
        }
        return customerUnitVsPaidAmountMap;
    }
    
	 public class Request {
        @InvocableVariable(required=true) public Case cse;
    }
}